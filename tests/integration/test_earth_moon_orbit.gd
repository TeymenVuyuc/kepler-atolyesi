extends GutTest
## Earth-Moon scenario dynamics check. The lab runs at dt = 1 s for the nearby
## satellite, which would need millions of steps for a lunar orbit. Here the
## same scenario state is integrated with dt = 3600 s so three complete lunar
## orbits stay cheap while still validating the dynamic bodies and diagnostics.

const EARTH_MOON_PATH := "res://data/scenarios/earth_moon_lab.json"
const STEP_DT_S := 3600.0
const ORBIT_COUNT := 3


func _relative_angle(simulation: Simulation) -> float:
	var delta := simulation.bodies[1].position.sub(simulation.bodies[0].position)
	return atan2(delta.y, delta.x)


func test_earth_moon_scenario_completes_three_orbits_near_analytic_kepler_period() -> void:
	var result := ScenarioLoader.load_file(EARTH_MOON_PATH)
	assert_true(result.is_ok(), result.error)
	var simulation := result.scenario.build_simulation()
	simulation.fixed_dt_s = STEP_DT_S
	var earth := simulation.bodies[0]
	var moon := simulation.bodies[1]
	var initial_distance := earth.position.distance_to(moon.position)
	var analytic_period_s := TAU * sqrt(
		initial_distance * initial_distance * initial_distance
		/ (PhysicalConstants.G * (earth.mass_kg + moon.mass_kg))
	)
	var target_angle := ORBIT_COUNT * TAU
	var safety_limit := int(ceil(ORBIT_COUNT * analytic_period_s / STEP_DT_S * 1.2))

	var previous_angle := _relative_angle(simulation)
	var unwrapped_angle := 0.0
	var previous_time := 0.0
	var crossing_time := -1.0
	var max_relative_energy_drift := 0.0
	for _step_index in range(safety_limit):
		simulation.step()
		var current_angle := _relative_angle(simulation)
		var angle_delta := current_angle - previous_angle
		while angle_delta <= -PI:
			angle_delta += TAU
		while angle_delta > PI:
			angle_delta -= TAU
		if unwrapped_angle + angle_delta >= target_angle and angle_delta > 0.0:
			var fraction := (target_angle - unwrapped_angle) / angle_delta
			crossing_time = previous_time + fraction * STEP_DT_S
			break
		unwrapped_angle += angle_delta
		previous_angle = current_angle
		previous_time = simulation.time_s
		max_relative_energy_drift = maxf(
			max_relative_energy_drift, absf(simulation.relative_energy_drift())
		)

	assert_gt(crossing_time, 0.0, "the Earth-Moon pair must complete three turns")
	var measured_period_s := crossing_time / float(ORBIT_COUNT)
	var relative_period_error := absf(measured_period_s - analytic_period_s) / analytic_period_s
	assert_lt(relative_period_error, 1e-4,
		"measured %.3f s vs analytic %.3f s" % [measured_period_s, analytic_period_s])
	assert_lt(max_relative_energy_drift, 5e-4)
	assert_lt(simulation.linear_momentum_relative_error(), 1e-10)
	assert_lt(simulation.center_of_mass_drift_m(), 1.0)
