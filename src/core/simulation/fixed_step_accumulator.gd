class_name FixedStepAccumulator
extends RefCounted
## Converts variable real-time frame deltas into whole fixed simulation steps.
##
## The simulation never sees a variable delta. Real time is accumulated (after
## applying the time-warp multiplier) and converted into an integer step count.
## If a frame would require more than max_steps_per_advance steps, the backlog
## is dropped to avoid a spiral of death; this only slows wall-clock progress.

const FLOAT_EPSILON := 1e-9

var fixed_dt_s: float
var max_steps_per_advance: int
var _pending_s: float = 0.0


func _init(p_fixed_dt_s: float = 1.0, p_max_steps_per_advance: int = 5000) -> void:
	fixed_dt_s = maxf(p_fixed_dt_s, 1e-6)
	max_steps_per_advance = maxi(p_max_steps_per_advance, 1)


func advance(real_delta_s: float, warp_multiplier: float = 1.0) -> int:
	if real_delta_s <= 0.0 or warp_multiplier <= 0.0:
		return 0

	_pending_s += real_delta_s * warp_multiplier
	var steps := int(floor((_pending_s + FLOAT_EPSILON) / fixed_dt_s))

	if steps > max_steps_per_advance:
		steps = max_steps_per_advance
		_pending_s = 0.0
		return steps

	_pending_s -= steps * fixed_dt_s
	if absf(_pending_s) <= FLOAT_EPSILON:
		_pending_s = 0.0
	return steps


func pending_time_s() -> float:
	return _pending_s


func reset() -> void:
	_pending_s = 0.0
