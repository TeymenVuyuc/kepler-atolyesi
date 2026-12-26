extends GutTest

const SCENARIO_PATH := "res://data/scenarios/gravity_lab.json"

var scenario: ScenarioData
var host: SimulationHost


func before_each() -> void:
	scenario = ScenarioLoader.load_file(SCENARIO_PATH).scenario
	host = autofree(SimulationHost.new())


func _setup_host() -> void:
	host.setup_scenario(scenario)
	host.auto_step_enabled = false


func test_setup_builds_simulation_and_applies_scenario_warp() -> void:
	watch_signals(host)

	host.setup_scenario(scenario)

	assert_not_null(host.simulation)
	assert_eq(host.warp_multiplier, 1000.0)
	assert_false(host.paused)
	assert_almost_eq(host.accumulator.fixed_dt_s, 1.0, 1e-12)
	assert_signal_emitted_with_parameters(host, "simulation_reset", [host.simulation])
	assert_signal_emitted_with_parameters(host, "warp_changed", [1000.0])


func test_advance_real_time_runs_warped_number_of_fixed_steps() -> void:
	_setup_host()
	watch_signals(host)

	var steps := host.advance_real_time(0.25)

	assert_eq(steps, 250)
	assert_eq(host.simulation.step_count, 250)
	assert_almost_eq(host.simulation.time_s, 250.0, 1e-9)
	assert_eq(host.total_steps_run, 250)
	assert_eq(host.steps_last_advance, 250)
	assert_signal_emitted_with_parameters(host, "steps_executed", [250])


func test_selecting_warp_level_changes_multiplier_and_emits_once_changed() -> void:
	_setup_host()
	watch_signals(host)

	host.set_warp_index(0)
	host.set_warp_index(0)
	host.set_warp_index(4)

	assert_eq(host.warp_multiplier, 10000.0, "last call must win")
	assert_eq(host.warp_level_index(), 4)
	assert_signal_emit_count(host, "warp_changed", 2)


func test_warp_index_is_clamped_to_supported_levels() -> void:
	_setup_host()

	host.set_warp_index(-3)
	assert_eq(host.warp_multiplier, 1.0)

	host.set_warp_index(99)
	assert_eq(host.warp_multiplier, 1000000.0)
	assert_eq(host.warp_level_index(), 6)


func test_pausing_stops_time_and_emits_only_on_state_change() -> void:
	_setup_host()
	host.set_warp_index(0)
	watch_signals(host)

	host.set_paused(true)
	host.set_paused(true)
	var steps_while_paused := host.advance_real_time(5.0)

	assert_eq(steps_while_paused, 0)
	assert_eq(host.simulation.step_count, 0)
	assert_signal_emit_count(host, "pause_changed", 1)
	assert_eq(host.toggle_pause(), false)
	assert_eq(host.advance_real_time(2.0), 2)
	assert_signal_emit_count(host, "pause_changed", 2)


func test_accumulator_remainder_carries_across_calls() -> void:
	_setup_host()
	host.set_warp_index(2)  # 100x

	assert_eq(host.advance_real_time(0.0104), 1)
	assert_eq(host.advance_real_time(0.0106), 1)
	assert_eq(host.advance_real_time(0.01), 1)
	assert_eq(host.simulation.step_count, 3)


func test_step_cap_drops_backlog_instead_of_spiraling() -> void:
	_setup_host()
	host.set_warp_index(4)  # 10000x
	host.accumulator.max_steps_per_advance = 10

	var steps := host.advance_real_time(1.0)

	assert_eq(steps, 10)
	assert_eq(host.simulation.step_count, 10)
	assert_almost_eq(host.accumulator.pending_time_s(), 0.0, 1e-12)


func test_reset_restores_initial_state_warp_and_clears_accumulator() -> void:
	_setup_host()
	host.set_warp_index(3)
	host.advance_real_time(0.2)  # 200 steps at 1000x
	host.accumulator.max_steps_per_advance = 5000
	host.set_paused(true)
	host.set_warp_index(1)
	var initial_radius := scenario.bodies[0].radius_m + 12_000_000.0
	watch_signals(host)

	host.reset_scenario()

	assert_eq(host.simulation.step_count, 0)
	assert_almost_eq(host.simulation.time_s, 0.0, 1e-12)
	assert_almost_eq(host.simulation.vessels[0].position.x, initial_radius, 1e-6)
	assert_eq(host.warp_multiplier, 1000.0)
	assert_false(host.paused)
	assert_eq(host.total_steps_run, 0)
	assert_almost_eq(host.accumulator.pending_time_s(), 0.0, 1e-12)
	assert_signal_emitted(host, "simulation_reset")


func test_process_steps_automatically_while_enabled_and_not_paused() -> void:
	_setup_host()
	host.auto_step_enabled = true
	host.set_warp_index(0)

	host._process(0.5)
	assert_eq(host.simulation.step_count, 0)

	host._process(0.6)
	assert_eq(host.simulation.step_count, 1)

	host.set_paused(true)
	host._process(5.0)
	assert_eq(host.simulation.step_count, 1)

	host.auto_step_enabled = false
	host.set_paused(false)
	host._process(5.0)
	assert_eq(host.simulation.step_count, 1)
