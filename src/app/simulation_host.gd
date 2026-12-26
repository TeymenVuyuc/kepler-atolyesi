class_name SimulationHost
extends Node
## Application-layer bridge between real frames and the Simulation core.
##
## Propagation modes:
## - Live N-body (requested warp <= 10,000x, indices 0..4): the accumulator
##   converts real time to whole fixed steps and Simulation.step() integrates
##   every body and vessel (high-fidelity local physics, max 5,000 steps/frame).
## - Analytic coast (requested warp >= 100,000x, indices 5..6, when the system
##   has at most two massive bodies): KeplerCoastPropagator advances bodies and
##   vessels with universal-variable propagation. No fixed steps are consumed.
##
## Near scheduled events the effective warp is automatically capped at 1,000x
## after a short lead window; event boundaries are never skipped. In analytic
## coast the advance lands exactly on an event, stops there, and carries any
## overshoot into the next frame (compensation). If a high-warp step would enter
## the slow-down lead window for the first time, it is clamped at that boundary
## and the unprocessed remainder of that frame is dropped because the warp
## regime changes at that point.

signal simulation_reset(simulation: Simulation)
signal steps_executed(step_count: int)
signal coast_advanced(advanced_time_s: float)
signal pause_changed(paused: bool)
signal warp_changed(warp_multiplier: float)
signal event_triggered(event: CoastEvent)

const WARP_LEVELS: Array[float] = [1.0, 10.0, 100.0, 1000.0, 10000.0, 100000.0, 1000000.0]
const ANALYTIC_COAST_MIN_WARP_INDEX := 5
const ANALYTIC_COAST_MIN_WARP_MULTIPLIER := 100000.0
const LIVE_WARP_MAX_INDEX := 4
const MAX_STEPS_PER_ADVANCE := 5000
const AUTO_SLOW_WARP_MULTIPLIER := 1000.0
const EVENT_SLOW_LEAD_SIM_S := 600.0
const EVENT_SLOW_HOLD_SIM_S := 300.0
const TIME_EPSILON := 1e-9

var simulation: Simulation = null
var accumulator: FixedStepAccumulator = null
var coast_propagator: KeplerCoastPropagator = KeplerCoastPropagator.new()
var event_scheduler: CoastEventScheduler = CoastEventScheduler.new()
var warp_multiplier: float = 1.0
var paused: bool = false
var auto_step_enabled: bool = true
var steps_last_advance: int = 0
var total_steps_run: int = 0
var coast_time_last_advance_s: float = 0.0
var total_coast_time_s: float = 0.0

var _scenario: ScenarioData = null
var _next_event: CoastEvent = null
var _last_event: CoastEvent = null
var _hold_until_sim_s: float = -INF
var _pending_coast_time_s: float = 0.0


func _process(delta: float) -> void:
	if auto_step_enabled:
		advance_real_time(delta)


func setup_scenario(scenario: ScenarioData) -> void:
	_scenario = scenario
	paused = false
	accumulator = FixedStepAccumulator.new(scenario.fixed_dt_s, MAX_STEPS_PER_ADVANCE)
	total_steps_run = 0
	steps_last_advance = 0
	coast_time_last_advance_s = 0.0
	total_coast_time_s = 0.0
	_pending_coast_time_s = 0.0
	_hold_until_sim_s = -INF
	_last_event = null
	_next_event = null
	_apply_warp(scenario.default_warp, true)
	_rebuild_simulation()


func advance_real_time(real_delta_s: float) -> int:
	if paused or simulation == null or accumulator == null:
		steps_last_advance = 0
		coast_time_last_advance_s = 0.0
		return 0
	if is_analytic_coasting():
		return _advance_analytic(real_delta_s)
	return _advance_live(real_delta_s)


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
	var was_analytic := is_analytic_coasting()
	_apply_warp(WARP_LEVELS[clamped_index], false)
	if is_analytic_coasting() != was_analytic:
		_pending_coast_time_s = 0.0
		if accumulator != null:
			accumulator.reset()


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
	coast_time_last_advance_s = 0.0
	total_coast_time_s = 0.0
	_pending_coast_time_s = 0.0
	_hold_until_sim_s = -INF
	_last_event = null
	_next_event = null
	_apply_warp(_scenario.default_warp, false)
	_rebuild_simulation()
	if was_paused:
		pause_changed.emit(false)


func current_scenario() -> ScenarioData:
	return _scenario


func is_analytic_coasting() -> bool:
	return (
		simulation != null
		and warp_multiplier >= ANALYTIC_COAST_MIN_WARP_MULTIPLIER - 1.0
		and coast_propagator.supports(simulation)
	)


func is_event_slow_condition_active() -> bool:
	if simulation == null:
		return false
	var within_lead := (
		_next_event != null
		and (_next_event.time_s - simulation.time_s) <= EVENT_SLOW_LEAD_SIM_S + TIME_EPSILON
	)
	var within_hold := simulation.time_s < _hold_until_sim_s
	return within_lead or within_hold


func is_auto_slowing() -> bool:
	return (
		simulation != null
		and warp_multiplier > AUTO_SLOW_WARP_MULTIPLIER + TIME_EPSILON
		and is_event_slow_condition_active()
	)


func effective_warp_multiplier() -> float:
	if is_auto_slowing():
		return AUTO_SLOW_WARP_MULTIPLIER
	return warp_multiplier


func next_event() -> CoastEvent:
	return _next_event


func last_event() -> CoastEvent:
	return _last_event


func pending_coast_time_s() -> float:
	return _pending_coast_time_s


func _apply_warp(value: float, force_emit: bool) -> void:
	if not force_emit and is_equal_approx(value, warp_multiplier):
		return
	warp_multiplier = value
	warp_changed.emit(warp_multiplier)


func _rebuild_simulation() -> void:
	simulation = _scenario.build_simulation()
	_refresh_next_event()
	simulation_reset.emit(simulation)


func _refresh_next_event() -> void:
	if simulation == null or _scenario == null:
		_next_event = null
		return
	_next_event = event_scheduler.next_event(simulation, _scenario.watch_events)


func _advance_live(real_delta_s: float) -> int:
	coast_time_last_advance_s = 0.0
	var effective_warp := effective_warp_multiplier()
	var steps := accumulator.advance(real_delta_s, effective_warp)
	if steps <= 0:
		steps_last_advance = 0
		return 0

	for _step_index in range(steps):
		simulation.step()
	steps_last_advance = steps
	total_steps_run += steps

	if _next_event != null and simulation.time_s + TIME_EPSILON >= _next_event.time_s:
		_fire_event(_next_event)
	_refresh_next_event()
	steps_executed.emit(steps)
	return steps


func _advance_analytic(real_delta_s: float) -> int:
	steps_last_advance = 0
	var real_delta := maxf(real_delta_s, 0.0)
	var available := real_delta * effective_warp_multiplier() + _pending_coast_time_s
	if available <= 0.0:
		coast_time_last_advance_s = 0.0
		return 0

	# First entry into the slow-down lead window: clamp the jump there and drop
	# the unprocessed part of this frame because the effective warp changes.
	if not is_event_slow_condition_active() and _next_event != null:
		var slow_start_time := _next_event.time_s - EVENT_SLOW_LEAD_SIM_S
		var now := simulation.time_s
		if slow_start_time > now and now + available >= slow_start_time:
			var delta_to_slow_start := slow_start_time - now
			_pending_coast_time_s = 0.0
			if not coast_propagator.advance(simulation, delta_to_slow_start):
				coast_time_last_advance_s = 0.0
				return 0
			_finish_coast_advance(delta_to_slow_start, false)
			return 0

	_pending_coast_time_s = 0.0

	if _next_event != null:
		var until_event := _next_event.time_s - simulation.time_s
		if until_event <= TIME_EPSILON:
			# Safety net: never step past an event that is due right now.
			_pending_coast_time_s = available
			_fire_event(_next_event)
			_finish_coast_advance(0.0, true)
			return 0
		if available >= until_event:
			if not coast_propagator.advance(simulation, until_event):
				coast_time_last_advance_s = 0.0
				return 0
			_pending_coast_time_s = maxf(available - until_event, 0.0)
			_fire_event(_next_event)
			_finish_coast_advance(until_event, true)
			return 0

	if not coast_propagator.advance(simulation, available):
		coast_time_last_advance_s = 0.0
		return 0
	_finish_coast_advance(available, false)
	return 0


func _fire_event(event: CoastEvent) -> void:
	_last_event = event
	_hold_until_sim_s = event.time_s + EVENT_SLOW_HOLD_SIM_S
	event_triggered.emit(event)


func _finish_coast_advance(advanced_time_s: float, event_fired: bool) -> void:
	coast_time_last_advance_s = advanced_time_s
	if advanced_time_s > 0.0:
		total_coast_time_s += advanced_time_s
	_refresh_next_event()
	if advanced_time_s > 0.0 or event_fired:
		coast_advanced.emit(advanced_time_s)
