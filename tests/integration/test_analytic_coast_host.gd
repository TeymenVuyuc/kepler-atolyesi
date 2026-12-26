extends GutTest

const EARTH_MASS := 5.9722e24
const EARTH_RADIUS := 6_371_000.0
const MU_EARTH := PhysicalConstants.G * EARTH_MASS
const COAST_SCENARIO_PATH := "res://data/scenarios/kepler_coast_lab.json"


func _earth() -> CelestialBodyState:
	return CelestialBodyState.new("earth", "Dünya", EARTH_MASS, EARTH_RADIUS, Vec2d.zero(), Vec2d.zero(), true)


func _single_eccentric_scenario(
	semi_major_m: float, eccentricity: float, default_warp: float = 1000.0
) -> ScenarioData:
	var scenario := ScenarioData.new()
	scenario.id = "host_eccentric_test"
	scenario.title = "Test"
	scenario.summary = "Test"
	scenario.default_frame = "earth"
	scenario.fixed_dt_s = 1.0
	scenario.default_warp = default_warp
	scenario.trail_sample_interval_s = 30.0
	scenario.fit_radius_m = semi_major_m * (1.0 + eccentricity) * 1.08
	var bodies: Array[CelestialBodyState] = [_earth()]
	scenario.bodies = bodies
	var orbit := VesselOrbitDefinition.new(
		"probe", "Kıyı Sondası", "earth",
		semi_major_m * (1.0 - eccentricity) - EARTH_RADIUS, 0.0
	)
	orbit.mode = VesselOrbitDefinition.MODE_ELLIPTIC
	orbit.eccentricity = eccentricity
	var vessel_orbits: Array[VesselOrbitDefinition] = [orbit]
	scenario.vessel_orbits = vessel_orbits
	return scenario


func _circular_scenario(vessel_count: int, default_warp: float = 1_000_000.0) -> ScenarioData:
	var scenario := ScenarioData.new()
	scenario.id = "host_many_vessels_test"
	scenario.title = "Test"
	scenario.summary = "Test"
	scenario.default_frame = "earth"
	scenario.fixed_dt_s = 1.0
	scenario.default_warp = default_warp
	scenario.trail_sample_interval_s = 30.0
	scenario.fit_radius_m = 30_000_000.0
	var bodies: Array[CelestialBodyState] = [_earth()]
	scenario.bodies = bodies
	var vessel_orbits: Array[VesselOrbitDefinition] = []
	for index in range(vessel_count):
		vessel_orbits.append(VesselOrbitDefinition.new(
			"v%d" % index, "Gemi %d" % index, "earth",
			5_000_000.0 + float(index) * 750_000.0, TAU * float(index) / float(vessel_count)
		))
	scenario.vessel_orbits = vessel_orbits
	return scenario


func _period(semi_major_m: float) -> float:
	return TAU * sqrt(pow(semi_major_m, 3.0) / MU_EARTH)


func _run_until_first_event(scenario: ScenarioData, warp_index: int, max_frames: int = 1000) -> Dictionary:
	var host: SimulationHost = autofree(SimulationHost.new())
	host.auto_step_enabled = false
	host.setup_scenario(scenario)
	host.set_warp_index(warp_index)
	var frames := 0
	while host.last_event() == null and frames < max_frames:
		host.advance_real_time(1.0 / 60.0)
		frames += 1
	return {
		"host": host,
		"event": host.last_event(),
		"event_time": host.last_event().time_s if host.last_event() != null else NAN,
		"sim_time": host.simulation.time_s,
		"position": host.simulation.vessels[0].position,
		"frames": frames,
	}


func test_high_warp_indices_select_analytic_coast_while_low_indices_stay_live() -> void:
	var scenario := ScenarioLoader.load_file(COAST_SCENARIO_PATH).scenario
	var host: SimulationHost = autofree(SimulationHost.new())
	host.auto_step_enabled = false
	host.setup_scenario(scenario)

	assert_eq(SimulationHost.WARP_LEVELS.size(), 7)
	assert_eq(SimulationHost.WARP_LEVELS[4], 10_000.0)
	assert_eq(SimulationHost.WARP_LEVELS[5], 100_000.0)
	assert_eq(SimulationHost.WARP_LEVELS[6], 1_000_000.0)
	assert_false(host.is_analytic_coasting())
	assert_eq(host.effective_warp_multiplier(), 1000.0)

	host.set_warp_index(5)
	assert_true(host.is_analytic_coasting())
	assert_eq(host.warp_multiplier, 100_000.0)
	assert_false(host.is_auto_slowing(), "the next event is well beyond the lead window at t = 0")
	assert_eq(host.effective_warp_multiplier(), 100_000.0)

	host.set_warp_index(6)
	assert_true(host.is_analytic_coasting())
	assert_eq(host.warp_multiplier, 1_000_000.0)
	assert_eq(host.effective_warp_multiplier(), 1_000_000.0)

	host.set_warp_index(4)
	assert_false(host.is_analytic_coasting())
	assert_eq(host.warp_multiplier, 10_000.0)
	assert_eq(host.effective_warp_multiplier(), 10_000.0)

	host.set_warp_index(99)
	assert_eq(host.warp_multiplier, 1_000_000.0)


func test_analytic_advance_moves_vessel_by_kepler_without_fixed_steps() -> void:
	var scenario := ScenarioLoader.load_file(COAST_SCENARIO_PATH).scenario
	var host: SimulationHost = autofree(SimulationHost.new())
	host.auto_step_enabled = false
	host.setup_scenario(scenario)
	watch_signals(host)
	host.set_warp_index(6)
	var initial_vessel := host.simulation.vessels[0]
	var initial_position := initial_vessel.position
	var initial_velocity := initial_vessel.velocity
	var initial_time := host.simulation.time_s

	host.advance_real_time(0.0001)  # 100 simulated seconds at 1,000,000x

	var expected := KeplerPropagator.propagate(
		initial_position, initial_velocity, MU_EARTH, 100.0
	)
	assert_true(expected.is_ok(), expected.message)
	assert_almost_eq(host.simulation.time_s, initial_time + 100.0, 1e-6)
	assert_eq(host.simulation.step_count, 0)
	assert_lt(host.simulation.vessels[0].position.distance_to(expected.state.position) / initial_position.length(), 1e-9)
	assert_lt(host.simulation.vessels[0].velocity.distance_to(expected.state.velocity) / initial_velocity.length(), 1e-9)
	assert_eq(host.coast_time_last_advance_s, 100.0)
	assert_signal_emitted_with_parameters(host, "coast_advanced", [100.0])
	assert_false(host.is_auto_slowing())


func test_auto_slow_engages_before_event_and_event_is_reached_exactly() -> void:
	var scenario := ScenarioLoader.load_file(COAST_SCENARIO_PATH).scenario
	var host: SimulationHost = autofree(SimulationHost.new())
	host.auto_step_enabled = false
	host.setup_scenario(scenario)
	host.set_warp_index(6)
	watch_signals(host)
	var expected_time := host.next_event().time_s
	assert_almost_eq(expected_time, 0.5 * _period(120_000_000.0), 1e-6)

	var saw_auto_slow_before_event := false
	var frames := 0
	while host.last_event() == null and frames < 400:
		host.advance_real_time(1.0 / 60.0)
		frames += 1
		if host.is_auto_slowing() and host.simulation.time_s < expected_time - 1e-9:
			saw_auto_slow_before_event = true
			assert_eq(host.effective_warp_multiplier(), SimulationHost.AUTO_SLOW_WARP_MULTIPLIER)

	assert_not_null(host.last_event())
	assert_lt(frames, 400)
	assert_true(saw_auto_slow_before_event, "effective warp must drop before reaching the event")
	assert_eq(host.last_event().event_id, "apsis:probe:apoapsis")
	assert_eq(host.last_event().kind, CoastEvent.Kind.APOAPSIS)
	assert_lt(absf(host.last_event().time_s - expected_time) / expected_time, 1e-9)
	assert_almost_eq(host.simulation.time_s, expected_time, 1e-6)
	assert_gt(host.pending_coast_time_s(), 0.0, "overshoot beyond the event must wait for the next frame")
	assert_signal_emit_count(host, "event_triggered", 1)


func test_event_overshoot_is_compensated_on_the_next_frame_and_hold_then_expires() -> void:
	var scenario := ScenarioLoader.load_file(COAST_SCENARIO_PATH).scenario
	var host: SimulationHost = autofree(SimulationHost.new())
	host.auto_step_enabled = false
	host.setup_scenario(scenario)
	host.set_warp_index(6)
	watch_signals(host)
	var event_time := host.next_event().time_s
	var slow_start_time := event_time - SimulationHost.EVENT_SLOW_LEAD_SIM_S

	# A very long frame at 1,000,000x is clamped at the slowdown boundary.
	host.advance_real_time(1.0)
	assert_almost_eq(host.simulation.time_s, slow_start_time, 1e-6)
	assert_null(host.last_event())
	assert_true(host.is_auto_slowing())
	assert_eq(host.effective_warp_multiplier(), SimulationHost.AUTO_SLOW_WARP_MULTIPLIER)

	# One long slowed frame reaches the event exactly and carries the overshoot.
	host.advance_real_time(1.0)
	var expected_pending := SimulationHost.AUTO_SLOW_WARP_MULTIPLIER - SimulationHost.EVENT_SLOW_LEAD_SIM_S
	assert_not_null(host.last_event())
	assert_eq(host.last_event().event_id, "apsis:probe:apoapsis")
	assert_almost_eq(host.simulation.time_s, event_time, 1e-6)
	assert_almost_eq(host.pending_coast_time_s(), expected_pending, 1e-6)
	assert_signal_emit_count(host, "event_triggered", 1)
	var hold_until := event_time + SimulationHost.EVENT_SLOW_HOLD_SIM_S

	# Zero real time on the next call still consumes the carried simulation time.
	host.advance_real_time(0.0)
	assert_almost_eq(host.simulation.time_s, hold_until + expected_pending - SimulationHost.EVENT_SLOW_HOLD_SIM_S, 1e-6)
	assert_almost_eq(host.simulation.time_s, event_time + expected_pending, 1e-6)
	assert_almost_eq(host.pending_coast_time_s(), 0.0, 1e-12)
	assert_gt(host.simulation.time_s, hold_until)
	assert_false(host.is_auto_slowing(), "after the hold window the next event is far away again")
	assert_eq(host.effective_warp_multiplier(), 1_000_000.0)
	assert_signal_emit_count(host, "event_triggered", 1)


func test_same_event_time_and_state_across_coast_warp_rates() -> void:
	var scenario := ScenarioLoader.load_file(COAST_SCENARIO_PATH).scenario
	var slow_run := _run_until_first_event(scenario, 5)
	var fast_run := _run_until_first_event(scenario, 6)

	assert_not_null(slow_run["event"])
	assert_not_null(fast_run["event"])
	assert_eq(slow_run["event"].event_id, fast_run["event"].event_id)
	assert_lt(
		absf(slow_run["event_time"] - fast_run["event_time"]) / slow_run["event_time"],
		1e-6
	)
	assert_lt(
		absf(slow_run["sim_time"] - fast_run["sim_time"]) / slow_run["sim_time"],
		1e-6
	)
	assert_lt(
		slow_run["position"].distance_to(fast_run["position"]) / slow_run["position"].length(),
		1e-6
	)
	assert_lt(slow_run["frames"], 400)
	assert_lt(fast_run["frames"], 400)
	assert_gt(slow_run["frames"], fast_run["frames"], "slower warp needs more frames to reach the same event")


func test_live_mode_auto_slows_near_event_and_still_fires_it() -> void:
	var semi_major := 20_000_000.0
	var scenario := _single_eccentric_scenario(semi_major, 0.5)
	var host: SimulationHost = autofree(SimulationHost.new())
	host.auto_step_enabled = false
	host.setup_scenario(scenario)
	host.set_warp_index(4)  # 10,000x live fixed-step mode
	watch_signals(host)
	var expected_event_time := host.next_event().time_s
	assert_almost_eq(expected_event_time, 0.5 * _period(semi_major), 1e-6)

	var saw_auto_slow_before_event := false
	var frames := 0
	while host.last_event() == null and frames < 300:
		host.advance_real_time(1.0 / 60.0)
		frames += 1
		if host.is_auto_slowing() and host.simulation.time_s < expected_event_time - 1e-6:
			saw_auto_slow_before_event = true
			assert_eq(host.effective_warp_multiplier(), SimulationHost.AUTO_SLOW_WARP_MULTIPLIER)

	assert_not_null(host.last_event())
	assert_lt(frames, 300)
	assert_false(host.is_analytic_coasting())
	assert_true(saw_auto_slow_before_event)
	assert_eq(host.last_event().event_id, "apsis:probe:apoapsis")
	assert_lt(absf(host.last_event().time_s - expected_event_time) / expected_event_time, 1e-5)
	assert_gte(host.simulation.time_s, host.last_event().time_s - 1e-6)
	assert_gt(host.simulation.step_count, 0)
	assert_signal_emit_count(host, "event_triggered", 1)


func test_twenty_vessels_at_one_million_times_meet_16ms_frame_budget() -> void:
	var scenario := _circular_scenario(20, 1_000_000.0)
	var host: SimulationHost = autofree(SimulationHost.new())
	host.auto_step_enabled = false
	host.setup_scenario(scenario)

	assert_true(host.is_analytic_coasting())
	assert_null(host.next_event())
	var initial_relative := ReferenceFrames.to_body_centered(
		FrameState.new(host.simulation.vessels[0].position, host.simulation.vessels[0].velocity),
		host.simulation.bodies[0]
	)
	var initial_time := host.simulation.time_s
	for _warmup in range(5):
		host.advance_real_time(1.0 / 60.0)
	var measured_frames := 120
	var start_time_before := host.simulation.time_s
	var total_usec := 0
	var max_frame_usec := 0
	for _frame in range(measured_frames):
		var frame_start := Time.get_ticks_usec()
		host.advance_real_time(1.0 / 60.0)
		var frame_usec := Time.get_ticks_usec() - frame_start
		total_usec += frame_usec
		max_frame_usec = maxi(max_frame_usec, frame_usec)

	var average_usec := float(total_usec) / float(measured_frames)
	var advanced_sim_s := host.simulation.time_s - start_time_before
	var expected_sim_s := float(measured_frames) * (1.0 / 60.0) * 1_000_000.0
	print("[perf] 20 vessels at 1,000,000x: avg=%.3f ms, max=%.3f ms" % [
		average_usec / 1000.0, float(max_frame_usec) / 1000.0
	])
	assert_lt(average_usec, 16_000.0, "average frame time must stay under 16 ms")
	assert_lt(float(max_frame_usec), 16_000.0, "worst measured frame must stay under 16 ms")
	assert_eq(host.simulation.step_count, 0)
	assert_lt(absf(advanced_sim_s - expected_sim_s) / expected_sim_s, 1e-9)

	var total_sim_time := host.simulation.time_s - initial_time
	var earth := host.simulation.bodies[0]
	var expected_final := KeplerPropagator.propagate(
		initial_relative.position, initial_relative.velocity, earth.standard_gravitational_parameter(), total_sim_time
	)
	assert_true(expected_final.is_ok(), expected_final.message)
	var actual_final := ReferenceFrames.to_body_centered(
		FrameState.new(host.simulation.vessels[0].position, host.simulation.vessels[0].velocity), earth
	)
	assert_lt(
		actual_final.position.distance_to(expected_final.state.position) / expected_final.state.position.length(),
		1e-6
	)
