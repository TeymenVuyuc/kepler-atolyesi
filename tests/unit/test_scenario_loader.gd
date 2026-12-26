extends GutTest

const SCENARIO_PATH := "res://data/scenarios/gravity_lab.json"
const EARTH_MOON_PATH := "res://data/scenarios/earth_moon_lab.json"
const KEPLER_COAST_PATH := "res://data/scenarios/kepler_coast_lab.json"
const EARTH_MOON_DISTANCE_M := 384_400_000.0
const EARTH_MASS_KG := 5.9722e24
const MOON_MASS_KG := 7.342e22


func _valid_dictionary() -> Dictionary:
	return {
		"schema_version": 1,
		"id": "test_scenario",
		"title": "Test Senaryosu",
		"summary": "Test özeti",
		"simulation": {
			"fixed_dt_s": 1.0,
			"default_warp": 1000.0,
			"trail_sample_interval_s": 30.0,
		},
		"bodies": [{
			"id": "earth",
			"display_name": "Dünya",
			"mass_kg": 5.9722e24,
			"radius_m": 6371000.0,
			"position_m": [0.0, 0.0],
			"velocity_mps": [0.0, 0.0],
			"is_fixed": true,
		}],
		"vessels": [{
			"id": "satellite",
			"display_name": "Deney Uydusu",
			"orbit": {
				"body": "earth",
				"altitude_m": 12000000.0,
				"phase_rad": 0.0,
			},
		}],
	}


func _parse_modified(mutator: Callable) -> ScenarioLoadResult:
	var data := _valid_dictionary()
	mutator.call(data)
	return ScenarioLoader.parse_text(JSON.stringify(data), "test")


func test_real_gravity_lab_scenario_loads_successfully() -> void:
	var result := ScenarioLoader.load_file(SCENARIO_PATH)

	assert_true(result.is_ok(), result.error)
	assert_eq(result.scenario.id, "gravity_lab_earth")
	assert_eq(result.scenario.title, "Yerçekimi Laboratuvarı")
	assert_eq(result.scenario.bodies.size(), 1)
	assert_eq(result.scenario.vessel_orbits.size(), 1)
	assert_almost_eq(result.scenario.fixed_dt_s, 1.0, 1e-12)
	assert_almost_eq(result.scenario.default_warp, 1000.0, 1e-12)


func test_built_simulation_starts_on_a_circular_prograde_orbit() -> void:
	var result := ScenarioLoader.load_file(SCENARIO_PATH)
	var simulation := result.scenario.build_simulation()
	var body := simulation.bodies[0]
	var vessel := simulation.vessels[0]
	var expected_radius := body.radius_m + 12_000_000.0
	var expected_speed := sqrt(PhysicalConstants.G * body.mass_kg / expected_radius)

	assert_almost_eq(vessel.position.x, expected_radius, 1e-6)
	assert_almost_eq(vessel.position.y, 0.0, 1e-6)
	assert_almost_eq(vessel.velocity.x, 0.0, 1e-9)
	assert_almost_eq(vessel.velocity.y, expected_speed, 1e-9)
	assert_almost_eq(simulation.specific_energy_of(vessel), -0.5 * expected_speed * expected_speed, 1e-3)


func test_building_twice_returns_independent_state_objects() -> void:
	var result := ScenarioLoader.load_file(SCENARIO_PATH)
	var first := result.scenario.build_simulation()
	var second := result.scenario.build_simulation()

	first.advance_steps(500)

	assert_ne(first.vessels[0], second.vessels[0])
	assert_ne(first.bodies[0], second.bodies[0])
	assert_eq(second.step_count, 0)
	assert_almost_eq(second.time_s, 0.0, 1e-12)
	assert_almost_eq(second.vessels[0].position.x, second.bodies[0].radius_m + 12_000_000.0, 1e-6)


func test_scenario_phase_angle_rotates_position_and_velocity() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		data["vessels"][0]["orbit"]["phase_rad"] = PI / 2.0
	)
	var simulation := result.scenario.build_simulation()
	var vessel := simulation.vessels[0]

	assert_true(result.is_ok(), result.error)
	assert_almost_eq(vessel.position.x, 0.0, 1e-6)
	assert_gt(vessel.position.y, 0.0)
	assert_lt(vessel.velocity.x, 0.0, "prograde tangent rotates counter-clockwise")


func test_missing_file_returns_a_clear_error() -> void:
	var result := ScenarioLoader.load_file("res://data/scenarios/does_not_exist.json")

	assert_false(result.is_ok())
	assert_true(result.error.contains("not found"), result.error)


func test_malformed_json_returns_a_clear_error() -> void:
	var result := ScenarioLoader.parse_text("{ this is not json", "broken.json")

	assert_false(result.is_ok())
	assert_true(result.error.contains("Invalid JSON"), result.error)


func test_missing_mass_is_rejected_and_field_is_named() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		data["bodies"][0].erase("mass_kg")
	)

	assert_false(result.is_ok())
	assert_true(result.error.contains("mass_kg"), result.error)


func test_unknown_orbit_body_is_rejected() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		data["vessels"][0]["orbit"]["body"] = "mars"
	)

	assert_false(result.is_ok())
	assert_true(result.error.contains("mars"), result.error)


func test_negative_orbit_altitude_is_rejected() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		data["vessels"][0]["orbit"]["altitude_m"] = -100.0
	)

	assert_false(result.is_ok())
	assert_true(result.error.contains("altitude_m"), result.error)


func test_duplicate_body_ids_are_rejected() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		var duplicate: Dictionary = data["bodies"][0].duplicate(true)
		data["bodies"].append(duplicate)
	)

	assert_false(result.is_ok())
	assert_true(result.error.contains("duplicate"), result.error)


func test_unsupported_schema_version_is_rejected() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		data["schema_version"] = 99
	)

	assert_false(result.is_ok())
	assert_true(result.error.contains("schema_version"), result.error)


func test_default_warp_must_be_one_of_the_supported_warp_levels() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		data["simulation"]["default_warp"] = 3.0
	)

	assert_false(result.is_ok())
	assert_true(result.error.contains("default_warp"), result.error)


func test_dynamic_bodies_are_accepted_after_phase_two() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		data["bodies"][0]["is_fixed"] = false
	)

	assert_true(result.is_ok(), result.error)
	assert_false(result.scenario.build_simulation().bodies[0].is_fixed)


func test_non_boolean_is_fixed_is_rejected() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		data["bodies"][0]["is_fixed"] = "no"
	)

	assert_false(result.is_ok())
	assert_true(result.error.contains("is_fixed"), result.error)


func test_fit_radius_covers_the_orbit_with_margin() -> void:
	var result := ScenarioLoader.load_file(SCENARIO_PATH)

	assert_true(result.is_ok(), result.error)
	assert_gt(result.scenario.fit_radius_m, 6_371_000.0 + 12_000_000.0)
	assert_eq(result.scenario.default_frame, "earth")
	assert_eq(result.scenario.visual_style_for_body("earth"), "earth")


func test_visual_style_defaults_to_generic_and_is_validated() -> void:
	var default_result := ScenarioLoader.parse_text(JSON.stringify(_valid_dictionary()), "test")
	assert_true(default_result.is_ok(), default_result.error)
	assert_eq(default_result.scenario.visual_style_for_body("earth"), "generic")

	var moon_result := _parse_modified(func(data: Dictionary) -> void:
		data["bodies"][0]["visual_style"] = "moon"
	)
	assert_true(moon_result.is_ok(), moon_result.error)
	assert_eq(moon_result.scenario.visual_style_for_body("earth"), "moon")

	var invalid_result := _parse_modified(func(data: Dictionary) -> void:
		data["bodies"][0]["visual_style"] = "lava"
	)
	assert_false(invalid_result.is_ok())
	assert_true(invalid_result.error.contains("visual_style"), invalid_result.error)


func test_default_frame_defaults_to_barycenter_and_accepts_body_ids() -> void:
	var default_result := ScenarioLoader.parse_text(JSON.stringify(_valid_dictionary()), "test")
	assert_true(default_result.is_ok(), default_result.error)
	assert_eq(default_result.scenario.default_frame, "barycenter")

	var body_frame_result := _parse_modified(func(data: Dictionary) -> void:
		data["default_frame"] = "earth"
	)
	assert_true(body_frame_result.is_ok(), body_frame_result.error)
	assert_eq(body_frame_result.scenario.default_frame, "earth")

	var unknown_result := _parse_modified(func(data: Dictionary) -> void:
		data["default_frame"] = "mars"
	)
	assert_false(unknown_result.is_ok())
	assert_true(unknown_result.error.contains("default_frame"), unknown_result.error)


func test_earth_moon_lab_scenario_loads_with_two_dynamic_bodies() -> void:
	var result := ScenarioLoader.load_file(EARTH_MOON_PATH)

	assert_true(result.is_ok(), result.error)
	var scenario := result.scenario
	assert_eq(scenario.id, "earth_moon_lab")
	assert_eq(scenario.title, "Dünya–Ay N-Cisim Laboratuvarı")
	assert_eq(scenario.bodies.size(), 2)
	assert_eq(scenario.bodies[0].id, "earth")
	assert_eq(scenario.bodies[1].id, "moon")
	assert_false(scenario.bodies[0].is_fixed)
	assert_false(scenario.bodies[1].is_fixed)
	assert_eq(scenario.visual_style_for_body("earth"), "earth")
	assert_eq(scenario.visual_style_for_body("moon"), "moon")
	assert_eq(scenario.default_frame, "barycenter")
	assert_eq(scenario.frame_options(), ["barycenter", "earth", "moon"])
	assert_eq(scenario.default_warp, 1000.0)
	assert_gt(scenario.fit_radius_m, 400_000_000.0)


func test_high_warp_supports_up_to_one_million_times() -> void:
	for warp in [100000.0, 1000000.0]:
		var result := _parse_modified(func(data: Dictionary) -> void:
			data["simulation"]["default_warp"] = warp
		)
		assert_true(result.is_ok(), result.error)
		assert_eq(result.scenario.default_warp, warp)


func test_elliptic_orbit_spec_starts_at_periapsis_with_correct_apoapsis() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		data["vessels"][0]["orbit"] = {
			"body": "earth",
			"periapsis_altitude_m": 41_629_000.0,
			"eccentricity": 0.6,
			"periapsis_argument_rad": 0.0,
		}
	)

	assert_true(result.is_ok(), result.error)
	var orbit := result.scenario.vessel_orbits[0]
	assert_eq(orbit.mode, VesselOrbitDefinition.MODE_ELLIPTIC)
	assert_almost_eq(orbit.eccentricity, 0.6, 1e-15)
	assert_almost_eq(orbit.characteristic_orbit_radius_m(6_371_000.0), 192_000_000.0, 1e-6)

	var simulation := result.scenario.build_simulation()
	var vessel := simulation.vessels[0]
	var earth := simulation.bodies[0]
	var periapsis_radius := 6_371_000.0 + 41_629_000.0
	var expected_speed := sqrt(
		earth.standard_gravitational_parameter() * 1.6 / periapsis_radius
	)
	assert_almost_eq(vessel.position.length(), periapsis_radius, 1e-6)
	assert_almost_eq(vessel.velocity.x, 0.0, 1e-9)
	assert_almost_eq(vessel.velocity.y, expected_speed, 1e-9)
	var elements := OrbitalMechanics.elements_from_state(
		reference_relative_position(vessel, earth),
		reference_relative_velocity(vessel, earth),
		earth.standard_gravitational_parameter()
	).elements
	assert_eq(elements.classification, OrbitalElements.Classification.ELLIPTIC)
	assert_almost_eq(elements.eccentricity, 0.6, 1e-12)
	assert_almost_eq(elements.semi_major_axis_m, 120_000_000.0, 1e3)
	assert_almost_eq(elements.apoapsis_radius_m, 192_000_000.0, 1e3)


func reference_relative_position(vessel: VesselState, body: CelestialBodyState) -> Vec2d:
	return vessel.position.sub(body.position)


func reference_relative_velocity(vessel: VesselState, body: CelestialBodyState) -> Vec2d:
	return vessel.velocity.sub(body.velocity)


func test_elliptic_orbit_validation_rejects_bad_fields() -> void:
	var mixed_fields := _parse_modified(func(data: Dictionary) -> void:
		data["vessels"][0]["orbit"]["eccentricity"] = 0.6
	)
	assert_false(mixed_fields.is_ok())
	assert_true(mixed_fields.error.contains("periapsis_altitude_m"), mixed_fields.error)

	var unbound := _parse_modified(func(data: Dictionary) -> void:
		data["vessels"][0]["orbit"] = {
			"body": "earth", "periapsis_altitude_m": 1_000_000.0, "eccentricity": 1.0,
		}
	)
	assert_false(unbound.is_ok())
	assert_true(unbound.error.contains("eccentricity"), unbound.error)

	var negative_altitude := _parse_modified(func(data: Dictionary) -> void:
		data["vessels"][0]["orbit"] = {
			"body": "earth", "periapsis_altitude_m": -5.0, "eccentricity": 0.2,
		}
	)
	assert_false(negative_altitude.is_ok())
	assert_true(negative_altitude.error.contains("periapsis_altitude_m"), negative_altitude.error)

	var bad_retrograde := _parse_modified(func(data: Dictionary) -> void:
		data["vessels"][0]["orbit"] = {
			"body": "earth", "periapsis_altitude_m": 1_000_000.0,
			"eccentricity": 0.2, "retrograde": "yes",
		}
	)
	assert_false(bad_retrograde.is_ok())
	assert_true(bad_retrograde.error.contains("retrograde"), bad_retrograde.error)


func test_watch_events_are_loaded_and_validated() -> void:
	var valid_event := {
		"id": "atmosphere_boundary", "kind": "radius_crossing", "vessel": "satellite",
		"body": "earth", "radius_m": 6_500_000.0, "direction": "inbound", "label": "Atmosfer",
	}
	var valid := _parse_modified(func(data: Dictionary) -> void:
		data["watch_events"] = [valid_event.duplicate(true)]
	)
	assert_true(valid.is_ok(), valid.error)
	assert_eq(valid.scenario.watch_events.size(), 1)
	var event := valid.scenario.watch_events[0]
	assert_eq(event.event_id, "atmosphere_boundary")
	assert_eq(event.label, "Atmosfer")
	assert_eq(event.radius_m, 6_500_000.0)
	assert_eq(event.direction, CoastEvent.DIRECTION_INBOUND)

	var unknown_vessel := _parse_modified(func(data: Dictionary) -> void:
		var bad: Dictionary = valid_event.duplicate(true)
		bad["vessel"] = "ghost"
		data["watch_events"] = [bad]
	)
	assert_false(unknown_vessel.is_ok())
	assert_true(unknown_vessel.error.contains("ghost"), unknown_vessel.error)

	var bad_kind := _parse_modified(func(data: Dictionary) -> void:
		var bad: Dictionary = valid_event.duplicate(true)
		bad["kind"] = "docking"
		data["watch_events"] = [bad]
	)
	assert_false(bad_kind.is_ok())
	assert_true(bad_kind.error.contains("kind"), bad_kind.error)

	var bad_direction := _parse_modified(func(data: Dictionary) -> void:
		var bad: Dictionary = valid_event.duplicate(true)
		bad["direction"] = "sideways"
		data["watch_events"] = [bad]
	)
	assert_false(bad_direction.is_ok())
	assert_true(bad_direction.error.contains("direction"), bad_direction.error)

	var duplicate_id := _parse_modified(func(data: Dictionary) -> void:
		var copy: Dictionary = valid_event.duplicate(true)
		data["watch_events"] = [copy, copy.duplicate(true)]
	)
	assert_false(duplicate_id.is_ok())
	assert_true(duplicate_id.error.contains("duplicate"), duplicate_id.error)


func test_kepler_coast_lab_loads_eccentric_orbit_and_watch_event() -> void:
	var result := ScenarioLoader.load_file(KEPLER_COAST_PATH)

	assert_true(result.is_ok(), result.error)
	var scenario := result.scenario
	assert_eq(scenario.id, "kepler_coast_lab")
	assert_eq(scenario.title, "Kepler Kıyı Laboratuvarı")
	assert_eq(scenario.default_frame, "earth")
	assert_eq(scenario.bodies.size(), 1)
	assert_true(scenario.bodies[0].is_fixed)
	assert_eq(scenario.vessel_orbits[0].mode, VesselOrbitDefinition.MODE_ELLIPTIC)
	assert_almost_eq(scenario.vessel_orbits[0].eccentricity, 0.6, 1e-15)
	assert_almost_eq(scenario.vessel_orbits[0].altitude_m, 41_629_000.0, 1e-6)
	assert_eq(scenario.watch_events.size(), 1)
	assert_eq(scenario.watch_events[0].event_id, "atmosphere_boundary")
	assert_eq(scenario.watch_events[0].direction, CoastEvent.DIRECTION_INBOUND)
	assert_gt(scenario.fit_radius_m, 190_000_000.0)

	var simulation := scenario.build_simulation()
	var next_event := CoastEventScheduler.new().next_event(simulation, scenario.watch_events)
	assert_not_null(next_event)
	assert_eq(next_event.kind, CoastEvent.Kind.APOAPSIS)
	assert_lt(next_event.time_s, 210_000.0)


func test_earth_moon_simulation_starts_in_a_zero_momentum_circular_binary() -> void:
	var result := ScenarioLoader.load_file(EARTH_MOON_PATH)
	assert_true(result.is_ok(), result.error)
	var simulation := result.scenario.build_simulation()
	var earth := simulation.bodies[0]
	var moon := simulation.bodies[1]
	var satellite := simulation.vessels[0]
	var total_mass := EARTH_MASS_KG + MOON_MASS_KG
	var expected_relative_speed := sqrt(PhysicalConstants.G * total_mass / EARTH_MOON_DISTANCE_M)
	var moon_from_earth := ReferenceFrames.to_body_centered(
		FrameState.new(moon.position, moon.velocity), earth
	)

	assert_lt(simulation.center_of_mass().length(), 1e-3)
	assert_lt(simulation.center_of_mass_velocity().length(), 1e-9)
	assert_lt(
		simulation.total_momentum().length(),
		simulation.initial_momentum_scale_ns * 1e-12,
		"residual momentum is limited to double-precision round-off of the JSON data"
	)
	assert_lt(simulation.total_energy_j(), 0.0)
	assert_almost_eq(moon_from_earth.position.length(), EARTH_MOON_DISTANCE_M, 1e-3)
	assert_almost_eq(
		moon_from_earth.velocity.length(),
		expected_relative_speed,
		expected_relative_speed * 1e-9
	)

	var satellite_radius := 6_371_000.0 + 12_000_000.0
	var expected_satellite_speed := sqrt(PhysicalConstants.G * EARTH_MASS_KG / satellite_radius)
	var satellite_from_earth := ReferenceFrames.to_body_centered(
		FrameState.new(satellite.position, satellite.velocity), earth
	)
	assert_almost_eq(satellite_from_earth.position.length(), satellite_radius, 1e-6)
	assert_almost_eq(satellite_from_earth.velocity.length(), expected_satellite_speed, 1e-9)
	assert_almost_eq(satellite_from_earth.position.x, satellite_radius, 1e-6)
	assert_almost_eq(satellite_from_earth.velocity.y, expected_satellite_speed, 1e-9)
