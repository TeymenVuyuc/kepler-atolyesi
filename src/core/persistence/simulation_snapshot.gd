class_name SimulationSnapshot
extends RefCounted
## Complete, versioned, bit-exact snapshot of a Simulation.
##
## In-memory fields hold ordinary float arrays; to_payload() encodes every
## float as a 16-digit hex string through BitCodec. JSON payload integers are
## limited to step_count (validated as an exact non-negative integer).
## restore() rebuilds a Simulation with the stored acceleration caches and
## initial diagnostics so later fixed steps or analytic jumps are identical.

const SCHEMA_VERSION := 1
const MAX_EXACT_INTEGER := 9007199254740991.0

var scenario_id: String = ""
var fixed_dt_s: float = 1.0
var time_s: float = 0.0
var step_count: int = 0
var bodies: Array[Dictionary] = []
var vessels: Array[Dictionary] = []
var initial_center_of_mass_m: Vec2d = Vec2d.zero()
var initial_center_of_mass_velocity_mps: Vec2d = Vec2d.zero()
var initial_total_momentum_ns: Vec2d = Vec2d.zero()
var initial_momentum_scale_ns: float = 0.0
var initial_total_energy_j: float = 0.0


static func capture(simulation: Simulation, p_scenario_id: String = "") -> SimulationSnapshot:
	var snapshot := SimulationSnapshot.new()
	snapshot.scenario_id = p_scenario_id
	snapshot.fixed_dt_s = simulation.fixed_dt_s
	snapshot.time_s = simulation.time_s
	snapshot.step_count = simulation.step_count
	for body in simulation.bodies:
		snapshot.bodies.append({
			"id": body.id,
			"display_name": body.display_name,
			"mass_kg": body.mass_kg,
			"radius_m": body.radius_m,
			"position": _position_array(body.position),
			"velocity": _position_array(body.velocity),
			"acceleration": _position_array(body.acceleration),
			"is_fixed": body.is_fixed,
		})
	for vessel in simulation.vessels:
		snapshot.vessels.append({
			"id": vessel.id,
			"display_name": vessel.display_name,
			"primary_body_id": vessel.primary_body_id,
			"position": _position_array(vessel.position),
			"velocity": _position_array(vessel.velocity),
			"acceleration": _position_array(vessel.acceleration),
		})
	snapshot.initial_center_of_mass_m = _vec(simulation.initial_center_of_mass_m)
	snapshot.initial_center_of_mass_velocity_mps = _vec(simulation.initial_center_of_mass_velocity_mps)
	snapshot.initial_total_momentum_ns = _vec(simulation.initial_total_momentum_ns)
	snapshot.initial_momentum_scale_ns = simulation.initial_momentum_scale_ns
	snapshot.initial_total_energy_j = simulation.initial_total_energy_j
	return snapshot


func restore() -> Simulation:
	var body_states: Array[CelestialBodyState] = []
	for data in bodies:
		body_states.append(CelestialBodyState.new(
			String(data["id"]),
			String(data["display_name"]),
			float(data["mass_kg"]),
			float(data["radius_m"]),
			_vec_from_array(data["position"]),
			_vec_from_array(data["velocity"]),
			bool(data["is_fixed"]),
			_vec_from_array(data["acceleration"])
		))
	var vessel_states: Array[VesselState] = []
	for data in vessels:
		vessel_states.append(VesselState.new(
			String(data["id"]),
			String(data["display_name"]),
			_vec_from_array(data["position"]),
			_vec_from_array(data["velocity"]),
			_vec_from_array(data["acceleration"]),
			String(data["primary_body_id"])
		))

	var simulation := Simulation.new(body_states, vessel_states, fixed_dt_s)
	simulation.time_s = time_s
	simulation.step_count = step_count
	# Simulation.new refreshes accelerations; put the stored caches back so the
	# restored state is bit-identical and a later live step starts from them.
	for index in range(body_states.size()):
		simulation.bodies[index].acceleration = _vec_from_array(bodies[index]["acceleration"])
	for index in range(vessel_states.size()):
		simulation.vessels[index].acceleration = _vec_from_array(vessels[index]["acceleration"])
	simulation.initial_center_of_mass_m = initial_center_of_mass_m
	simulation.initial_center_of_mass_velocity_mps = initial_center_of_mass_velocity_mps
	simulation.initial_total_momentum_ns = initial_total_momentum_ns
	simulation.initial_momentum_scale_ns = initial_momentum_scale_ns
	simulation.initial_total_energy_j = initial_total_energy_j
	return simulation


func to_payload() -> Dictionary:
	var encoded_bodies: Array = []
	for data in bodies:
		encoded_bodies.append({
			"id": data["id"],
			"display_name": data["display_name"],
			"mass_kg": BitCodec.encode_float(float(data["mass_kg"])),
			"radius_m": BitCodec.encode_float(float(data["radius_m"])),
			"position": _encode_vec(data["position"]),
			"velocity": _encode_vec(data["velocity"]),
			"acceleration": _encode_vec(data["acceleration"]),
			"is_fixed": data["is_fixed"],
		})
	var encoded_vessels: Array = []
	for data in vessels:
		encoded_vessels.append({
			"id": data["id"],
			"display_name": data["display_name"],
			"primary_body_id": data["primary_body_id"],
			"position": _encode_vec(data["position"]),
			"velocity": _encode_vec(data["velocity"]),
			"acceleration": _encode_vec(data["acceleration"]),
		})
	return {
		"schema_version": SCHEMA_VERSION,
		"scenario_id": scenario_id,
		"fixed_dt_s": BitCodec.encode_float(fixed_dt_s),
		"time_s": BitCodec.encode_float(time_s),
		"step_count": step_count,
		"bodies": encoded_bodies,
		"vessels": encoded_vessels,
		"diagnostics": {
			"initial_center_of_mass_m": _encode_vec_array(_position_array(initial_center_of_mass_m)),
			"initial_center_of_mass_velocity_mps": _encode_vec_array(_position_array(initial_center_of_mass_velocity_mps)),
			"initial_total_momentum_ns": _encode_vec_array(_position_array(initial_total_momentum_ns)),
			"initial_momentum_scale_ns": BitCodec.encode_float(initial_momentum_scale_ns),
			"initial_total_energy_j": BitCodec.encode_float(initial_total_energy_j),
		},
	}


func equals(other: SimulationSnapshot) -> bool:
	if other == null:
		return false
	return JSON.stringify(to_payload()) == JSON.stringify(other.to_payload())


static func from_payload(payload: Dictionary) -> SnapshotLoadResult:
	if typeof(payload) != TYPE_DICTIONARY:
		return SnapshotLoadResult.failure("invalid_payload", "Snapshot payload must be an object.")
	var version_value: Variant = payload.get("schema_version")
	if typeof(version_value) != TYPE_FLOAT and typeof(version_value) != TYPE_INT:
		return SnapshotLoadResult.failure("invalid_payload", "Snapshot payload has no numeric schema_version.")
	var version_number := float(version_value)
	if floor(version_number) != version_number:
		return SnapshotLoadResult.failure("invalid_payload", "Snapshot payload schema_version must be an integer.")
	if int(version_number) != SCHEMA_VERSION:
		return SnapshotLoadResult.failure(
			"unsupported_version",
			"Snapshot payload schema_version %d is not supported (expected %d)."
			% [int(version_number), SCHEMA_VERSION]
		)

	var errors: Array[String] = []
	var snapshot := SimulationSnapshot.new()
	snapshot.scenario_id = _read_optional_string(payload, "scenario_id", "", "payload", errors)
	snapshot.fixed_dt_s = _read_float_hex(payload, "fixed_dt_s", "payload", errors)
	if snapshot.fixed_dt_s <= 0.0:
		errors.append("payload.fixed_dt_s must be positive")
	snapshot.time_s = _read_float_hex(payload, "time_s", "payload", errors)
	snapshot.step_count = _read_step_count(payload, "step_count", "payload", errors)

	var bodies_value: Variant = payload.get("bodies")
	if typeof(bodies_value) != TYPE_ARRAY or (bodies_value as Array).is_empty():
		errors.append("payload.bodies must be a non-empty array")
	else:
		var seen_body_ids: Dictionary = {}
		var body_index := 0
		for raw_body in bodies_value:
			var context := "payload.bodies[%d]" % body_index
			body_index += 1
			var parsed := _parse_body_entry(raw_body, context, seen_body_ids, errors)
			if not parsed.is_empty():
				snapshot.bodies.append(parsed)

	var vessels_value: Variant = payload.get("vessels")
	if typeof(vessels_value) != TYPE_ARRAY:
		errors.append("payload.vessels must be an array")
	else:
		var seen_vessel_ids: Dictionary = {}
		var vessel_index := 0
		for raw_vessel in vessels_value:
			var context := "payload.vessels[%d]" % vessel_index
			vessel_index += 1
			var parsed := _parse_vessel_entry(raw_vessel, context, seen_vessel_ids, errors)
			if not parsed.is_empty():
				snapshot.vessels.append(parsed)

	var diagnostics_value: Variant = payload.get("diagnostics")
	if typeof(diagnostics_value) != TYPE_DICTIONARY:
		errors.append("payload.diagnostics must be an object")
	else:
		var diagnostics: Dictionary = diagnostics_value
		snapshot.initial_center_of_mass_m = _vec_from_array(
			_read_vec2_hex(diagnostics, "initial_center_of_mass_m", "payload.diagnostics", errors)
		)
		snapshot.initial_center_of_mass_velocity_mps = _vec_from_array(
			_read_vec2_hex(diagnostics, "initial_center_of_mass_velocity_mps", "payload.diagnostics", errors)
		)
		snapshot.initial_total_momentum_ns = _vec_from_array(
			_read_vec2_hex(diagnostics, "initial_total_momentum_ns", "payload.diagnostics", errors)
		)
		snapshot.initial_momentum_scale_ns = _read_float_hex(
			diagnostics, "initial_momentum_scale_ns", "payload.diagnostics", errors
		)
		snapshot.initial_total_energy_j = _read_float_hex(
			diagnostics, "initial_total_energy_j", "payload.diagnostics", errors
		)

	if not errors.is_empty():
		return SnapshotLoadResult.failure(
			"invalid_payload", "Invalid snapshot payload: %s" % "; ".join(PackedStringArray(errors))
		)
	return SnapshotLoadResult.ok(snapshot, snapshot.restore())


static func _parse_body_entry(
	raw_value: Variant,
	context: String,
	seen_ids: Dictionary,
	errors: Array[String]
) -> Dictionary:
	if typeof(raw_value) != TYPE_DICTIONARY:
		errors.append("%s must be an object" % context)
		return {}
	var raw: Dictionary = raw_value
	var errors_before := errors.size()
	var body_id := _read_required_string(raw, "id", context, errors)
	if not body_id.is_empty():
		if seen_ids.has(body_id):
			errors.append("%s duplicate body id '%s'" % [context, body_id])
		else:
			seen_ids[body_id] = true
	var display_name := _read_required_string(raw, "display_name", context, errors)
	var mass_kg := _read_float_hex(raw, "mass_kg", context, errors)
	var radius_m := _read_float_hex(raw, "radius_m", context, errors)
	if mass_kg <= 0.0:
		errors.append("%s.mass_kg must be positive" % context)
	if radius_m <= 0.0:
		errors.append("%s.radius_m must be positive" % context)
	var position := _read_vec2_hex(raw, "position", context, errors)
	var velocity := _read_vec2_hex(raw, "velocity", context, errors)
	var acceleration := _read_vec2_hex(raw, "acceleration", context, errors)
	var is_fixed := false
	if raw.has("is_fixed") and typeof(raw["is_fixed"]) == TYPE_BOOL:
		is_fixed = bool(raw["is_fixed"])
	else:
		errors.append("%s.is_fixed must be a boolean" % context)
	if errors.size() > errors_before:
		return {}
	return {
		"id": body_id,
		"display_name": display_name,
		"mass_kg": mass_kg,
		"radius_m": radius_m,
		"position": position,
		"velocity": velocity,
		"acceleration": acceleration,
		"is_fixed": is_fixed,
	}


static func _parse_vessel_entry(
	raw_value: Variant,
	context: String,
	seen_ids: Dictionary,
	errors: Array[String]
) -> Dictionary:
	if typeof(raw_value) != TYPE_DICTIONARY:
		errors.append("%s must be an object" % context)
		return {}
	var raw: Dictionary = raw_value
	var errors_before := errors.size()
	var vessel_id := _read_required_string(raw, "id", context, errors)
	if not vessel_id.is_empty():
		if seen_ids.has(vessel_id):
			errors.append("%s duplicate vessel id '%s'" % [context, vessel_id])
		else:
			seen_ids[vessel_id] = true
	var display_name := _read_required_string(raw, "display_name", context, errors)
	var primary_body_id := _read_optional_string(raw, "primary_body_id", "", context, errors)
	var position := _read_vec2_hex(raw, "position", context, errors)
	var velocity := _read_vec2_hex(raw, "velocity", context, errors)
	var acceleration := _read_vec2_hex(raw, "acceleration", context, errors)
	if errors.size() > errors_before:
		return {}
	return {
		"id": vessel_id,
		"display_name": display_name,
		"primary_body_id": primary_body_id,
		"position": position,
		"velocity": velocity,
		"acceleration": acceleration,
	}


static func _read_required_string(data: Dictionary, key: String, context: String, errors: Array[String]) -> String:
	if not data.has(key):
		errors.append("%s.%s is missing" % [context, key])
		return ""
	var value: Variant = data[key]
	if typeof(value) != TYPE_STRING or String(value).strip_edges().is_empty():
		errors.append("%s.%s must be a non-empty string" % [context, key])
		return ""
	return String(value)


static func _read_optional_string(
	data: Dictionary, key: String, fallback: String, context: String, errors: Array[String]
) -> String:
	if not data.has(key):
		return fallback
	var value: Variant = data[key]
	if typeof(value) != TYPE_STRING:
		errors.append("%s.%s must be a string" % [context, key])
		return fallback
	return String(value)


static func _read_step_count(data: Dictionary, key: String, context: String, errors: Array[String]) -> int:
	if not data.has(key):
		errors.append("%s.%s is missing" % [context, key])
		return 0
	var value: Variant = data[key]
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		errors.append("%s.%s must be a number" % [context, key])
		return 0
	var number := float(value)
	if not is_finite(number) or number < 0.0 or number > MAX_EXACT_INTEGER or floor(number) != number:
		errors.append("%s.%s must be a non-negative exact integer" % [context, key])
		return 0
	return int(number)


static func _read_float_hex(data: Dictionary, key: String, context: String, errors: Array[String]) -> float:
	if not data.has(key):
		errors.append("%s.%s is missing" % [context, key])
		return 0.0
	var value: Variant = data[key]
	if not BitCodec.is_valid_float_text(value):
		errors.append("%s.%s must be a 16-digit hex float" % [context, key])
		return 0.0
	var decoded := BitCodec.decode_float(String(value))
	if not is_finite(decoded):
		errors.append("%s.%s must be finite" % [context, key])
		return 0.0
	return decoded


static func _read_vec2_hex(data: Dictionary, key: String, context: String, errors: Array[String]) -> Array:
	if not data.has(key):
		errors.append("%s.%s is missing" % [context, key])
		return [0.0, 0.0]
	var value: Variant = data[key]
	if typeof(value) != TYPE_ARRAY or (value as Array).size() != 2:
		errors.append("%s.%s must be an array of two hex floats" % [context, key])
		return [0.0, 0.0]
	var raw: Array = value
	if not BitCodec.is_valid_float_text(raw[0]) or not BitCodec.is_valid_float_text(raw[1]):
		errors.append("%s.%s must contain two 16-digit hex floats" % [context, key])
		return [0.0, 0.0]
	var x := BitCodec.decode_float(String(raw[0]))
	var y := BitCodec.decode_float(String(raw[1]))
	if not is_finite(x) or not is_finite(y):
		errors.append("%s.%s must contain finite values" % [context, key])
		return [0.0, 0.0]
	return [x, y]


static func _vec(value: Vec2d) -> Vec2d:
	return Vec2d.new(value.x, value.y)


static func _position_array(value: Vec2d) -> Array:
	return [value.x, value.y]


static func _vec_from_array(values: Array) -> Vec2d:
	return Vec2d.new(float(values[0]), float(values[1]))


static func _encode_vec(values: Array) -> Array:
	return [BitCodec.encode_float(float(values[0])), BitCodec.encode_float(float(values[1]))]


static func _encode_vec_array(values: Array) -> Array:
	return _encode_vec(values)
