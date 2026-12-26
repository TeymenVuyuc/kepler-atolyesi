class_name SimulationCommand
extends RefCounted
## One deterministic command applied to a Simulation.
##
## ADVANCE_STEPS: live fixed-step integration (advance_steps(count)).
## ADVANCE_COAST: analytic Kepler coast jump (KeplerCoastPropagator.advance).
## Both kinds are deterministic; only forward positive time is allowed.

enum Kind { ADVANCE_STEPS, ADVANCE_COAST }

var kind: Kind = Kind.ADVANCE_STEPS
var steps: int = 0
var delta_time_s: float = 0.0


static func advance_steps(count: int) -> SimulationCommand:
	var command := SimulationCommand.new()
	command.kind = Kind.ADVANCE_STEPS
	command.steps = count
	return command


static func advance_coast(p_delta_time_s: float) -> SimulationCommand:
	var command := SimulationCommand.new()
	command.kind = Kind.ADVANCE_COAST
	command.delta_time_s = p_delta_time_s
	return command


func is_valid() -> bool:
	if kind == Kind.ADVANCE_STEPS:
		return steps > 0
	return is_finite(delta_time_s) and delta_time_s > 0.0


func apply(simulation: Simulation, coast_propagator: KeplerCoastPropagator = null) -> bool:
	if simulation == null or not is_valid():
		return false
	if kind == Kind.ADVANCE_STEPS:
		simulation.advance_steps(steps)
		return true
	var propagator := coast_propagator if coast_propagator != null else KeplerCoastPropagator.new()
	return propagator.advance(simulation, delta_time_s)


func equals(other: SimulationCommand) -> bool:
	if other == null or other.kind != kind:
		return false
	if kind == Kind.ADVANCE_STEPS:
		return steps == other.steps
	return BitCodec.encode_float(delta_time_s) == BitCodec.encode_float(other.delta_time_s)


func to_dict() -> Dictionary:
	if kind == Kind.ADVANCE_STEPS:
		return {"kind": "advance_steps", "steps": steps}
	return {"kind": "advance_coast", "delta_time_hex": BitCodec.encode_float(delta_time_s)}


static func from_dict(data: Dictionary) -> SimulationCommand:
	if typeof(data) != TYPE_DICTIONARY:
		return null
	var kind_text: Variant = data.get("kind")
	if kind_text == "advance_steps":
		if not data.has("steps"):
			return null
		var steps_value: Variant = data["steps"]
		if typeof(steps_value) != TYPE_FLOAT and typeof(steps_value) != TYPE_INT:
			return null
		var steps_number := float(steps_value)
		if not is_finite(steps_number) or steps_number <= 0.0 or floor(steps_number) != steps_number or steps_number > 9007199254740991.0:
			return null
		return advance_steps(int(steps_number))
	if kind_text == "advance_coast":
		var delta_text: Variant = data.get("delta_time_hex")
		if not BitCodec.is_valid_float_text(delta_text):
			return null
		var delta := BitCodec.decode_float(String(delta_text))
		if not is_finite(delta) or delta <= 0.0:
			return null
		return advance_coast(delta)
	return null
