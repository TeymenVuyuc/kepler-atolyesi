extends GutTest

const EARTH_MOON_PATH := "res://data/scenarios/earth_moon_lab.json"
const COMMAND_COUNT := 10_000


func _load_scenario() -> ScenarioData:
	var result := ScenarioLoader.load_file(EARTH_MOON_PATH)
	assert_true(result.is_ok(), result.error)
	return result.scenario


func _build_mixed_log() -> CommandLog:
	var log := CommandLog.new()
	for index in range(COMMAND_COUNT):
		if index % 2 == 0:
			log.record_steps(1 + (index % 3))
		else:
			log.record_coast(0.5 + float(index % 7))
	return log


func _apply_continuous(scenario: ScenarioData, log: CommandLog) -> Simulation:
	var simulation := scenario.build_simulation()
	var coast := KeplerCoastPropagator.new()
	assert_true(log.apply_range(simulation, coast, 0, log.size()))
	return simulation


func _snapshot_of(simulation: Simulation) -> SimulationSnapshot:
	return SimulationSnapshot.capture(simulation, "earth_moon_lab")


func test_initial_snapshot_plus_10000_commands_matches_continuous_run_bit_for_bit() -> void:
	var scenario := _load_scenario()
	var log := _build_mixed_log()
	assert_eq(log.size(), COMMAND_COUNT)

	var continuous := _apply_continuous(scenario, log)
	var continuous_snapshot := _snapshot_of(continuous)

	var start_snapshot := SimulationSnapshot.capture(scenario.build_simulation(), "earth_moon_lab")
	var replayed := start_snapshot.restore()
	var coast := KeplerCoastPropagator.new()
	assert_true(log.apply_range(replayed, coast, 0, COMMAND_COUNT))
	var replayed_snapshot := _snapshot_of(replayed)

	assert_true(continuous_snapshot.equals(replayed_snapshot),
		"10,000-command replay must reproduce the continuous run exactly")
	assert_eq(continuous.time_s, replayed.time_s)
	assert_eq(continuous.step_count, replayed.step_count)
	assert_eq(continuous.step_count, 10_000)


func test_midway_snapshot_plus_remaining_commands_matches_uninterrupted_run() -> void:
	var scenario := _load_scenario()
	var log := _build_mixed_log()
	var coast := KeplerCoastPropagator.new()
	var continuous := scenario.build_simulation()

	assert_true(log.apply_range(continuous, coast, 0, 5_000))
	var midway_snapshot := SimulationSnapshot.capture(continuous, "earth_moon_lab")
	assert_true(log.apply_range(continuous, coast, 5_000, 5_000))

	var resumed := midway_snapshot.restore()
	assert_true(log.apply_range(resumed, coast, 5_000, 5_000))

	assert_true(
		SimulationSnapshot.capture(continuous, "earth_moon_lab").equals(
			SimulationSnapshot.capture(resumed, "earth_moon_lab")
		),
		"resuming from a saved midpoint must be indistinguishable from the uninterrupted run"
	)


func test_command_log_round_trips_through_json_and_replays_identically() -> void:
	var scenario := _load_scenario()
	var log := _build_mixed_log()
	var text := log.to_json_text()
	var decoded := CommandLog.from_json_text(text)
	assert_true(decoded.is_ok(), decoded.error)
	assert_eq(decoded.log.size(), COMMAND_COUNT)
	for index in [0, 1, 2, 17, 4_999, 5_000, 9_998, 9_999]:
		assert_true(log.commands[index].equals(decoded.log.commands[index]))

	var continuous := _apply_continuous(scenario, log)
	var replayed := SimulationSnapshot.capture(scenario.build_simulation(), "earth_moon_lab").restore()
	assert_true(decoded.log.apply_range(replayed, KeplerCoastPropagator.new(), 0, COMMAND_COUNT))
	assert_true(_snapshot_of(continuous).equals(_snapshot_of(replayed)))


func test_invalid_command_logs_and_commands_are_rejected_explicitly() -> void:
	var invalid_json := CommandLog.from_json_text("{ broken json")
	assert_false(invalid_json.is_ok())
	assert_eq(invalid_json.error_code, "invalid_json")

	var future := CommandLog.from_dict({"format_version": 99, "commands": []})
	assert_false(future.is_ok())
	assert_eq(future.error_code, "unsupported_version")

	var missing_commands := CommandLog.from_dict({"format_version": 1})
	assert_false(missing_commands.is_ok())
	assert_eq(missing_commands.error_code, "invalid_format")

	var bad_kind := CommandLog.from_dict({
		"format_version": 1,
		"commands": [{"kind": "teleport", "steps": 1}],
	})
	assert_false(bad_kind.is_ok())
	assert_eq(bad_kind.error_code, "invalid_command")

	var bad_steps := CommandLog.from_dict({
		"format_version": 1,
		"commands": [{"kind": "advance_steps", "steps": 0}],
	})
	assert_false(bad_steps.is_ok())
	assert_eq(bad_steps.error_code, "invalid_command")

	var bad_coast := CommandLog.from_dict({
		"format_version": 1,
		"commands": [{"kind": "advance_coast", "delta_time_hex": "not-hex"}],
	})
	assert_false(bad_coast.is_ok())
	assert_eq(bad_coast.error_code, "invalid_command")

	var scenario := _load_scenario()
	var simulation := scenario.build_simulation()
	assert_false(SimulationCommand.advance_steps(0).apply(simulation))
	assert_false(SimulationCommand.advance_coast(-1.0).apply(simulation))
	assert_false(SimulationCommand.advance_coast(NAN).apply(simulation))
	var log := CommandLog.new()
	log.record_steps(0)
	log.record_coast(-2.0)
	assert_eq(log.size(), 0, "record_* must ignore invalid commands")
	assert_false(log.apply_range(simulation, KeplerCoastPropagator.new(), 0, 1))
