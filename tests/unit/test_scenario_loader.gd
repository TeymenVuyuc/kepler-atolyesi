extends GutTest

const SCENARIO_PATH := "res://data/scenarios/gravity_lab.json"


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


func test_non_fixed_bodies_are_rejected_in_phase_one() -> void:
	var result := _parse_modified(func(data: Dictionary) -> void:
		data["bodies"][0]["is_fixed"] = false
	)

	assert_false(result.is_ok())
	assert_true(result.error.contains("is_fixed"), result.error)


func test_fit_radius_covers_the_orbit_with_margin() -> void:
	var result := ScenarioLoader.load_file(SCENARIO_PATH)

	assert_true(result.is_ok(), result.error)
	assert_gt(result.scenario.fit_radius_m, 6_371_000.0 + 12_000_000.0)
