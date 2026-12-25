class_name SimulationHost
extends Node
## Application-layer bridge between real frames and the pure Simulation core.
##
## Owns the accumulator, pause state, time-warp level, and scenario lifecycle.
## _process() only decides how many fixed steps to run; it never touches
## physics state directly.

signal simulation_reset(simulation: Simulation)
signal steps_executed(step_count: int)
signal pause_changed(paused: bool)
signal warp_changed(warp_multiplier: float)

const WARP_LEVELS: Array[float] = [1.0, 10.0, 100.0, 1000.0, 10000.0]
const MAX_STEPS_PER_ADVANCE := 5000

var simulation: Simulation = null
var accumulator: FixedStepAccumulator = null
var warp_multiplier: float = 1.0
var paused: bool = false
var auto_step_enabled: bool = true
var steps_last_advance: int = 0
var total_steps_run: int = 0

var _scenario: ScenarioData = null


func _process(delta: float) -> void:
	if auto_step_enabled:
		advance_real_time(delta)


func setup_scenario(scenario: ScenarioData) -> void:
	_scenario = scenario
	paused = false
	accumulator = FixedStepAccumulator.new(scenario.fixed_dt_s, MAX_STEPS_PER_ADVANCE)
	total_steps_run = 0
	steps_last_advance = 0
	_apply_warp(scenario.default_warp, true)
	_rebuild_simulation()


func advance_real_time(real_delta_s: float) -> int:
	if paused or simulation == null or accumulator == null:
		steps_last_advance = 0
		return 0

	var steps := accumulator.advance(real_delta_s, warp_multiplier)
	for _step_index in range(steps):
		simulation.step()

	steps_last_advance = steps
	if steps > 0:
		total_steps_run += steps
		steps_executed.emit(steps)
	return steps


func set_paused(value: bool) -> void:
	if paused == value:
		return
	paused = value
	pause_changed.emit(paused)


func toggle_pause() -> bool:
	set_paused(not paused)
	return paused


func set_warp_index(index: int) -> void:
	var clamped_index := clampi(index, 0, WARP_LEVELS.size() - 1)
	_apply_warp(WARP_LEVELS[clamped_index], false)


func warp_level_index() -> int:
	for index in range(WARP_LEVELS.size()):
		if is_equal_approx(warp_multiplier, WARP_LEVELS[index]):
			return index
	return -1


func reset_scenario() -> void:
	if _scenario == null:
		return

	var was_paused := paused
	paused = false
	accumulator = FixedStepAccumulator.new(_scenario.fixed_dt_s, MAX_STEPS_PER_ADVANCE)
	total_steps_run = 0
	steps_last_advance = 0
	_apply_warp(_scenario.default_warp, false)
	_rebuild_simulation()
	if was_paused:
		pause_changed.emit(false)


func current_scenario() -> ScenarioData:
	return _scenario


func _apply_warp(value: float, force_emit: bool) -> void:
	if not force_emit and is_equal_approx(value, warp_multiplier):
		return
	warp_multiplier = value
	warp_changed.emit(warp_multiplier)


func _rebuild_simulation() -> void:
	simulation = _scenario.build_simulation()
	simulation_reset.emit(simulation)
