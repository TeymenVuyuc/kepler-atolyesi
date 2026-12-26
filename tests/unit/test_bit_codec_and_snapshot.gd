extends GutTest

const EARTH_MOON_PATH := "res://data/scenarios/earth_moon_lab.json"


func _simulation_after_mixed_advance() -> Simulation:
	var scenario := ScenarioLoader.load_file(EARTH_MOON_PATH).scenario
	var simulation := scenario.build_simulation()
	simulation.advance_steps(250)
	assert_true(KeplerCoastPropagator.new().advance(simulation, 123.456))
	return simulation


func test_float_and_int64_codecs_round_trip_exact_bits() -> void:
	# GDScript arithmetic/constant folding can normalize the sign of zero, so
	# obtain -0.0 from an explicit bit pattern and verify it survives round-trip.
	var negative_zero_bits := "0000000000000080"  # little-endian IEEE-754 -0.0
	var negative_zero := BitCodec.decode_float(negative_zero_bits)
	var float_values := [
		0.0, negative_zero, 1.0, -1.0, PI, 0.1, 123456.78901234567,
		1e-300, 1.7976931348623157e308, INF, -INF, NAN,
	]
	for value in float_values:
		var encoded := BitCodec.encode_float(value)
		assert_eq(encoded.length(), 16)
		assert_true(BitCodec.is_valid_float_text(encoded))
		var decoded := BitCodec.decode_float(encoded)
		assert_eq(BitCodec.encode_float(decoded), encoded, "float bits must survive encoding")
	assert_eq(BitCodec.encode_float(negative_zero), negative_zero_bits)
	assert_ne(BitCodec.encode_float(0.0), negative_zero_bits)
	assert_false(BitCodec.is_valid_float_text("xyz"))
	assert_false(BitCodec.is_valid_float_text("00"))
	assert_false(BitCodec.is_valid_float_text(123))

	var int_values := [0, 1, -1, 42, -42, 9007199254740993, 9223372036854775807, -9223372036854775808]
	for value in int_values:
		var encoded := BitCodec.encode_int64(value)
		assert_true(BitCodec.is_valid_int64_text(encoded))
		assert_eq(BitCodec.decode_int64(encoded), value)
	assert_false(BitCodec.is_valid_int64_text("not-hex-at-all!"))


func test_snapshot_capture_and_restore_are_bit_exact_in_every_field() -> void:
	var simulation := _simulation_after_mixed_advance()
	var scenario_id := "earth_moon_lab"
	var before_snapshot := JSON.stringify(SimulationSnapshot.capture(simulation, scenario_id).to_payload())

	var snapshot := SimulationSnapshot.capture(simulation, scenario_id)
	var restored := snapshot.restore()
	var restored_snapshot := SimulationSnapshot.capture(restored, scenario_id)

	assert_true(snapshot.equals(restored_snapshot), "re-capturing a restored simulation must match exactly")
	assert_eq(before_snapshot, JSON.stringify(restored_snapshot.to_payload()),
		"capturing must not mutate the live simulation")
	assert_eq(restored.time_s, simulation.time_s)
	assert_eq(BitCodec.encode_float(restored.time_s), BitCodec.encode_float(simulation.time_s))
	assert_eq(restored.step_count, simulation.step_count)
	assert_eq(restored.fixed_dt_s, simulation.fixed_dt_s)
	assert_eq(BitCodec.encode_float(restored.fixed_dt_s), BitCodec.encode_float(simulation.fixed_dt_s))
	assert_eq(restored.bodies.size(), simulation.bodies.size())
	assert_eq(restored.vessels.size(), simulation.vessels.size())
	for index in range(simulation.bodies.size()):
		_assert_body_bits_equal(restored.bodies[index], simulation.bodies[index])
	for index in range(simulation.vessels.size()):
		_assert_vessel_bits_equal(restored.vessels[index], simulation.vessels[index])
	assert_eq(BitCodec.encode_float(restored.initial_total_energy_j), BitCodec.encode_float(simulation.initial_total_energy_j))
	assert_eq(BitCodec.encode_float(restored.initial_momentum_scale_ns), BitCodec.encode_float(simulation.initial_momentum_scale_ns))
	assert_eq(restored.initial_center_of_mass_m.equals(simulation.initial_center_of_mass_m), true)
	assert_eq(restored.initial_total_momentum_ns.equals(simulation.initial_total_momentum_ns), true)


func _assert_body_bits_equal(restored: CelestialBodyState, original: CelestialBodyState) -> void:
	assert_eq(restored.id, original.id)
	assert_eq(restored.display_name, original.display_name)
	assert_eq(restored.is_fixed, original.is_fixed)
	assert_eq(BitCodec.encode_float(restored.mass_kg), BitCodec.encode_float(original.mass_kg))
	assert_eq(BitCodec.encode_float(restored.radius_m), BitCodec.encode_float(original.radius_m))
	assert_eq(BitCodec.encode_float(restored.position.x), BitCodec.encode_float(original.position.x))
	assert_eq(BitCodec.encode_float(restored.position.y), BitCodec.encode_float(original.position.y))
	assert_eq(BitCodec.encode_float(restored.velocity.x), BitCodec.encode_float(original.velocity.x))
	assert_eq(BitCodec.encode_float(restored.velocity.y), BitCodec.encode_float(original.velocity.y))
	assert_eq(BitCodec.encode_float(restored.acceleration.x), BitCodec.encode_float(original.acceleration.x))
	assert_eq(BitCodec.encode_float(restored.acceleration.y), BitCodec.encode_float(original.acceleration.y))


func _assert_vessel_bits_equal(restored: VesselState, original: VesselState) -> void:
	assert_eq(restored.id, original.id)
	assert_eq(restored.display_name, original.display_name)
	assert_eq(restored.primary_body_id, original.primary_body_id)
	assert_eq(BitCodec.encode_float(restored.position.x), BitCodec.encode_float(original.position.x))
	assert_eq(BitCodec.encode_float(restored.position.y), BitCodec.encode_float(original.position.y))
	assert_eq(BitCodec.encode_float(restored.velocity.x), BitCodec.encode_float(original.velocity.x))
	assert_eq(BitCodec.encode_float(restored.velocity.y), BitCodec.encode_float(original.velocity.y))
	assert_eq(BitCodec.encode_float(restored.acceleration.x), BitCodec.encode_float(original.acceleration.x))
	assert_eq(BitCodec.encode_float(restored.acceleration.y), BitCodec.encode_float(original.acceleration.y))


func test_restored_simulation_replays_future_steps_bit_exactly() -> void:
	var simulation := _simulation_after_mixed_advance()
	var snapshot := SimulationSnapshot.capture(simulation, "earth_moon_lab")
	var restored := snapshot.restore()

	simulation.advance_steps(500)
	restored.advance_steps(500)

	var expected := SimulationSnapshot.capture(simulation, "earth_moon_lab")
	var replayed := SimulationSnapshot.capture(restored, "earth_moon_lab")
	assert_true(expected.equals(replayed), "restored state must evolve identically to the original")


func test_envelope_text_round_trip_and_file_round_trip() -> void:
	var simulation := _simulation_after_mixed_advance()
	var snapshot := SimulationSnapshot.capture(simulation, "earth_moon_lab")
	var text := SimulationStore.encode(snapshot)

	var decoded := SimulationStore.decode(text)
	assert_true(decoded.is_ok(), decoded.error)
	assert_not_null(decoded.snapshot)
	assert_not_null(decoded.simulation)
	assert_true(snapshot.equals(decoded.snapshot))
	assert_eq(
		JSON.stringify(SimulationSnapshot.capture(decoded.simulation, "earth_moon_lab").to_payload()),
		JSON.stringify(snapshot.to_payload())
	)

	var path := "user://kepler_snapshot_roundtrip_test.json"
	assert_true(SimulationStore.save_file(path, snapshot))
	assert_true(FileAccess.file_exists(path))
	var from_file := SimulationStore.load_file(path)
	assert_true(from_file.is_ok(), from_file.error)
	assert_true(snapshot.equals(from_file.snapshot))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert_false(FileAccess.file_exists(path))


func test_store_rejects_corrupted_or_incompatible_saves_with_explicit_codes() -> void:
	var simulation := _simulation_after_mixed_advance()
	var snapshot := SimulationSnapshot.capture(simulation, "earth_moon_lab")
	var valid_text := SimulationStore.encode(snapshot)

	var invalid_json := SimulationStore.decode("{ this is not json")
	assert_false(invalid_json.is_ok())
	assert_eq(invalid_json.error_code, "invalid_json")

	var envelope: Dictionary = JSON.parse_string(valid_text)
	var tampered_payload: String = envelope["payload_json"]
	var changed_index := tampered_payload.find("time_s")
	var hex_start := tampered_payload.find(":", changed_index) + 2
	var old_character := tampered_payload.substr(hex_start, 1)
	var replacement := "0" if old_character != "0" else "1"
	tampered_payload = (
		tampered_payload.substr(0, hex_start)
		+ replacement
		+ tampered_payload.substr(hex_start + 1)
	)
	var tampered: Dictionary = envelope.duplicate(true)
	tampered["payload_json"] = tampered_payload
	var checksum_result := SimulationStore.decode(JSON.stringify(tampered))
	assert_false(checksum_result.is_ok())
	assert_eq(checksum_result.error_code, "checksum_mismatch")

	var future_version: Dictionary = envelope.duplicate(true)
	future_version["schema_version"] = 99
	var version_result := SimulationStore.decode(JSON.stringify(future_version))
	assert_false(version_result.is_ok())
	assert_eq(version_result.error_code, "unsupported_version")

	var bad_format: Dictionary = envelope.duplicate(true)
	bad_format["format"] = "another_format"
	assert_eq(SimulationStore.decode(JSON.stringify(bad_format)).error_code, "invalid_envelope")

	var bad_payload_json := "{\"schema_version\":1,\"bodies\":\"oops\"}"
	var bad_payload_envelope := {
		"format": SimulationStore.FORMAT_NAME,
		"schema_version": 1,
		"checksum_sha256": BitCodec.sha256_hex(bad_payload_json),
		"payload_json": bad_payload_json,
	}
	var payload_result := SimulationStore.decode(JSON.stringify(bad_payload_envelope))
	assert_false(payload_result.is_ok())
	assert_eq(payload_result.error_code, "invalid_payload")

	var payload_with_future_version: String = JSON.stringify({
		"schema_version": 2, "scenario_id": "x", "bodies": [],
	})
	var future_payload_envelope := {
		"format": SimulationStore.FORMAT_NAME,
		"schema_version": 1,
		"checksum_sha256": BitCodec.sha256_hex(payload_with_future_version),
		"payload_json": payload_with_future_version,
	}
	var future_payload_result := SimulationStore.decode(JSON.stringify(future_payload_envelope))
	assert_false(future_payload_result.is_ok())
	assert_eq(future_payload_result.error_code, "unsupported_version")

	var missing := SimulationStore.load_file("user://kepler_no_such_snapshot_file.json")
	assert_false(missing.is_ok())
	assert_eq(missing.error_code, "file_not_found")
