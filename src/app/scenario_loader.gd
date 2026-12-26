class_name ScenarioLoader
extends RefCounted
## Loads and validates JSON scenario files into ScenarioData.
##
## Validation is explicit and collects human-readable errors instead of
## crashing on bad content. Scenario files are untrusted data: every field is
## type-checked, range-checked, and cross-referenced before use.

const SUPPORTED_SCHEMA_VERSION := 1
const WARP_LEVELS: Array[float] = [1.0, 10.0, 100.0, 1000.0, 10000.0, 100000.0, 1000000.0]
const DEFAULT_TRAIL_INTERVAL_S := 30.0
const FIT_MARGIN := 1.08
const BARYCENTER_FRAME := "barycenter"
const ALLOWED_VISUAL_STYLES: Array[String] = ["earth", "moon", "generic"]


static func load_file(path: String) -> ScenarioLoadResult:
	if not FileAccess.file_exists(path):
		return ScenarioLoadResult.fail("Scenario file not found: %s" % path)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ScenarioLoadResult.fail(
			"Cannot open scenario file: %s (error %d)" % [path, FileAccess.get_open_error()]
		)
	var text := file.get_as_text()
	file.close()
	return parse_text(text, path)


static func parse_text(text: String, source_label: String = "<memory>") -> ScenarioLoadResult:
	var parser := JSON.new()
	var parse_error := parser.parse(text)
	if parse_error != OK:
		return ScenarioLoadResult.fail(
			"Invalid JSON in %s at line %d: %s"
			% [source_label, parser.get_error_line(), parser.get_error_message()]
		)
	if typeof(parser.data) != TYPE_DICTIONARY:
		return ScenarioLoadResult.fail("Scenario root in %s must be a JSON object" % source_label)

	var errors: Array[String] = []
	var scenario := _parse_root(parser.data, errors)
	if not errors.is_empty():
		return ScenarioLoadResult.fail(
			"Invalid scenario %s: %s" % [source_label, "; ".join(PackedStringArray(errors))]
		)
	return ScenarioLoadResult.ok(scenario)


static func _parse_root(root: Dictionary, errors: Array[String]) -> ScenarioData:
	var scenario := ScenarioData.new()

	var schema_value: Variant = _read_required_number(root, "schema_version", "scenario", errors)
	if schema_value != null:
		var version := float(schema_value)
		if not is_equal_approx(version, float(SUPPORTED_SCHEMA_VERSION)):
			errors.append(
				"scenario: 'schema_version' %s is not supported (expected %d)"
				% [str(version), SUPPORTED_SCHEMA_VERSION]
			)
		else:
			scenario.schema_version = SUPPORTED_SCHEMA_VERSION

	scenario.id = _read_required_string(root, "id", "scenario", errors)
	scenario.title = _read_required_string(root, "title", "scenario", errors)
	scenario.summary = _read_optional_string(root, "summary", "", "scenario", errors)

	var simulation_value: Variant = root.get("simulation")
	if typeof(simulation_value) != TYPE_DICTIONARY:
		errors.append("scenario: 'simulation' must be an object")
	else:
		_parse_simulation(simulation_value, scenario, errors)

	var seen_body_ids: Dictionary = {}
	var bodies_value: Variant = root.get("bodies")
	if typeof(bodies_value) != TYPE_ARRAY or (bodies_value as Array).is_empty():
		errors.append("scenario: 'bodies' must be a non-empty array")
	else:
		var body_index := 0
		for raw_body in bodies_value:
			var context := "bodies[%d]" % body_index
			if typeof(raw_body) != TYPE_DICTIONARY:
				errors.append("%s: must be an object" % context)
			else:
				var body := _parse_body(raw_body, context, seen_body_ids, scenario.body_styles, errors)
				if body != null:
					scenario.bodies.append(body)
			body_index += 1

	var seen_vessel_ids: Dictionary = {}
	var vessels_value: Variant = root.get("vessels")
	if typeof(vessels_value) != TYPE_ARRAY or (vessels_value as Array).is_empty():
		errors.append("scenario: 'vessels' must be a non-empty array")
	else:
		var vessel_index := 0
		for raw_vessel in vessels_value:
			var context := "vessels[%d]" % vessel_index
			if typeof(raw_vessel) != TYPE_DICTIONARY:
				errors.append("%s: must be an object" % context)
			else:
				var orbit := _parse_vessel(raw_vessel, context, seen_vessel_ids, seen_body_ids, errors)
				if orbit != null:
					scenario.vessel_orbits.append(orbit)
			vessel_index += 1

	_parse_watch_events(root, scenario, seen_vessel_ids, seen_body_ids, errors)

	var default_frame := _read_optional_string(
		root, "default_frame", BARYCENTER_FRAME, "scenario", errors
	)
	if default_frame != BARYCENTER_FRAME and not seen_body_ids.has(default_frame):
		errors.append("scenario: 'default_frame' references unknown body '%s'" % default_frame)
	else:
		scenario.default_frame = default_frame

	if errors.is_empty():
		scenario.fit_radius_m = _compute_fit_radius(scenario) * FIT_MARGIN
	return scenario


static func _parse_simulation(simulation: Dictionary, scenario: ScenarioData, errors: Array[String]) -> void:
	var context := "simulation"

	var dt_value: Variant = _read_required_number(simulation, "fixed_dt_s", context, errors)
	if dt_value != null:
		var fixed_dt := float(dt_value)
		if fixed_dt <= 0.0:
			errors.append("simulation: 'fixed_dt_s' must be greater than zero")
		else:
			scenario.fixed_dt_s = fixed_dt

	var warp_value: Variant = _read_required_number(simulation, "default_warp", context, errors)
	if warp_value != null:
		var warp := float(warp_value)
		var is_supported_level := false
		for level in WARP_LEVELS:
			if is_equal_approx(warp, level):
				is_supported_level = true
				break
		if not is_supported_level:
			errors.append(
				"simulation: 'default_warp' must be one of %s" % str(WARP_LEVELS)
			)
		else:
			scenario.default_warp = warp

	var trail_interval := _read_optional_number(
		simulation, "trail_sample_interval_s", DEFAULT_TRAIL_INTERVAL_S, context, errors
	)
	if trail_interval <= 0.0:
		errors.append("simulation: 'trail_sample_interval_s' must be greater than zero")
	else:
		scenario.trail_sample_interval_s = trail_interval


static func _parse_body(
	raw: Dictionary,
	context: String,
	seen_ids: Dictionary,
	body_styles: Dictionary,
	errors: Array[String]
) -> CelestialBodyState:
	var errors_before := errors.size()
	var body_id := _read_required_string(raw, "id", context, errors)
	if not body_id.is_empty():
		if seen_ids.has(body_id):
			errors.append("%s: duplicate body id '%s'" % [context, body_id])
		else:
			seen_ids[body_id] = true

	var display_name := _read_required_string(raw, "display_name", context, errors)
	var mass_kg := _read_positive_number(raw, "mass_kg", context, errors)
	var radius_m := _read_positive_number(raw, "radius_m", context, errors)
	var position := _read_optional_vector2(raw, "position_m", context, errors)
	var velocity := _read_optional_vector2(raw, "velocity_mps", context, errors)

	var is_fixed := true
	if raw.has("is_fixed"):
		var fixed_value: Variant = raw["is_fixed"]
		if typeof(fixed_value) != TYPE_BOOL:
			errors.append("%s: 'is_fixed' must be a boolean" % context)
		else:
			is_fixed = bool(fixed_value)

	var visual_style := _read_optional_string(raw, "visual_style", "generic", context, errors)
	if not ALLOWED_VISUAL_STYLES.has(visual_style):
		errors.append(
			"%s: 'visual_style' must be one of %s" % [context, str(ALLOWED_VISUAL_STYLES)]
		)

	if errors.size() > errors_before:
		return null
	body_styles[body_id] = visual_style
	return CelestialBodyState.new(body_id, display_name, mass_kg, radius_m, position, velocity, is_fixed)


static func _parse_vessel(
	raw: Dictionary,
	context: String,
	seen_ids: Dictionary,
	body_ids: Dictionary,
	errors: Array[String]
) -> VesselOrbitDefinition:
	var errors_before := errors.size()
	var vessel_id := _read_required_string(raw, "id", context, errors)
	if not vessel_id.is_empty():
		if seen_ids.has(vessel_id):
			errors.append("%s: duplicate vessel id '%s'" % [context, vessel_id])
		else:
			seen_ids[vessel_id] = true

	var display_name := _read_required_string(raw, "display_name", context, errors)
	var orbit_value: Variant = raw.get("orbit")
	if typeof(orbit_value) != TYPE_DICTIONARY:
		errors.append("%s: 'orbit' must be an object" % context)
		return null

	var orbit: Dictionary = orbit_value
	var orbit_context := "%s.orbit" % context
	var body_id := _read_required_string(orbit, "body", orbit_context, errors)
	if not body_id.is_empty() and not body_ids.has(body_id):
		errors.append("%s: orbit references unknown body '%s'" % [orbit_context, body_id])

	var definition := VesselOrbitDefinition.new(vessel_id, display_name, body_id)
	var is_elliptic := orbit.has("eccentricity") or orbit.has("periapsis_altitude_m")
	if is_elliptic:
		if orbit.has("altitude_m"):
			errors.append("%s: elliptic orbit must use 'periapsis_altitude_m', not 'altitude_m'" % orbit_context)
		if orbit.has("phase_rad"):
			errors.append("%s: 'phase_rad' is not supported for elliptic orbits (they start at periapsis)" % orbit_context)
		definition.mode = VesselOrbitDefinition.MODE_ELLIPTIC
		definition.altitude_m = _read_non_negative_number(orbit, "periapsis_altitude_m", orbit_context, errors)
		var eccentricity: Variant = _read_required_number(orbit, "eccentricity", orbit_context, errors)
		if eccentricity != null:
			var e := float(eccentricity)
			if e < 0.0 or e >= 1.0:
				errors.append("%s: 'eccentricity' must satisfy 0 <= e < 1 for a bound elliptic orbit" % orbit_context)
			else:
				definition.eccentricity = e
		definition.periapsis_argument_rad = _read_optional_number(
			orbit, "periapsis_argument_rad", 0.0, orbit_context, errors
		)
		if orbit.has("retrograde"):
			var retrograde_value: Variant = orbit["retrograde"]
			if typeof(retrograde_value) != TYPE_BOOL:
				errors.append("%s: 'retrograde' must be a boolean" % orbit_context)
			else:
				definition.retrograde = bool(retrograde_value)
	else:
		definition.mode = VesselOrbitDefinition.MODE_CIRCULAR
		definition.altitude_m = _read_non_negative_number(orbit, "altitude_m", orbit_context, errors)
		definition.phase_rad = _read_optional_number(orbit, "phase_rad", 0.0, orbit_context, errors)

	if errors.size() > errors_before:
		return null
	return definition


static func _parse_watch_events(
	root: Dictionary,
	scenario: ScenarioData,
	vessel_ids: Dictionary,
	body_ids: Dictionary,
	errors: Array[String]
) -> void:
	if not root.has("watch_events"):
		return
	var events_value: Variant = root["watch_events"]
	if typeof(events_value) != TYPE_ARRAY:
		errors.append("scenario: 'watch_events' must be an array")
		return
	var seen_event_ids: Dictionary = {}
	var event_index := 0
	for raw_event in events_value:
		var context := "watch_events[%d]" % event_index
		event_index += 1
		if typeof(raw_event) != TYPE_DICTIONARY:
			errors.append("%s: must be an object" % context)
			continue
		var event: Dictionary = raw_event
		var errors_before := errors.size()

		var event_id := _read_required_string(event, "id", context, errors)
		if not event_id.is_empty():
			if seen_event_ids.has(event_id):
				errors.append("%s: duplicate watch event id '%s'" % [context, event_id])
			else:
				seen_event_ids[event_id] = true

		var kind := _read_required_string(event, "kind", context, errors)
		if not kind.is_empty() and kind != "radius_crossing":
			errors.append(
				"%s: unsupported watch event kind '%s' (supported: radius_crossing)" % [context, kind]
			)

		var vessel_id := _read_required_string(event, "vessel", context, errors)
		if not vessel_id.is_empty() and not vessel_ids.has(vessel_id):
			errors.append("%s: watch event references unknown vessel '%s'" % [context, vessel_id])
		var body_id := _read_required_string(event, "body", context, errors)
		if not body_id.is_empty() and not body_ids.has(body_id):
			errors.append("%s: watch event references unknown body '%s'" % [context, body_id])

		var radius_m := _read_positive_number(event, "radius_m", context, errors)
		var direction := CoastEvent.DIRECTION_ANY
		if event.has("direction"):
			var direction_text := _read_required_string(event, "direction", context, errors)
			match direction_text:
				"inbound":
					direction = CoastEvent.DIRECTION_INBOUND
				"outbound":
					direction = CoastEvent.DIRECTION_OUTBOUND
				"any":
					direction = CoastEvent.DIRECTION_ANY
				_:
					if not direction_text.is_empty():
						errors.append(
							"%s: 'direction' must be one of inbound, outbound, any" % context
						)
		var label := _read_optional_string(event, "label", "", context, errors)
		if event.has("label") and label.strip_edges().is_empty():
			errors.append("%s: 'label' must not be empty when provided" % context)
		if label.is_empty():
			label = event_id

		if errors.size() > errors_before:
			continue
		scenario.watch_events.append(CoastEvent.create(
			CoastEvent.Kind.RADIUS_CROSSING,
			event_id,
			label,
			vessel_id,
			body_id,
			0.0,
			radius_m,
			direction
		))


static func _compute_fit_radius(scenario: ScenarioData) -> float:
	## System-view framing radius around the bodies' barycenter. Body-centered
	## frames compute their own tighter fit in WorldCanvas at runtime.
	var barycenter := ReferenceFrames.barycenter(scenario.bodies).position
	var max_radius := 0.0
	for body in scenario.bodies:
		max_radius = maxf(max_radius, body.position.distance_to(barycenter) + body.radius_m)
	for orbit in scenario.vessel_orbits:
		for body in scenario.bodies:
			if body.id == orbit.body_id:
				var orbit_radius := orbit.characteristic_orbit_radius_m(body.radius_m)
				var orbit_direction := orbit.phase_rad
				if orbit.is_elliptic():
					orbit_direction = orbit.periapsis_argument_rad + PI
				var orbit_position := body.position.add(Vec2d.from_polar(
					orbit_radius, orbit_direction
				))
				max_radius = maxf(max_radius, orbit_position.distance_to(barycenter))
				break
	return max_radius


static func _read_required_string(
	dict: Dictionary,
	key: String,
	context: String,
	errors: Array[String]
) -> String:
	if not dict.has(key):
		errors.append("%s: missing required field '%s'" % [context, key])
		return ""
	var value: Variant = dict[key]
	if typeof(value) != TYPE_STRING or String(value).strip_edges().is_empty():
		errors.append("%s: '%s' must be a non-empty string" % [context, key])
		return ""
	return String(value)


static func _read_optional_string(
	dict: Dictionary,
	key: String,
	fallback: String,
	context: String,
	errors: Array[String]
) -> String:
	if not dict.has(key):
		return fallback
	var value: Variant = dict[key]
	if typeof(value) != TYPE_STRING:
		errors.append("%s: '%s' must be a string" % [context, key])
		return fallback
	return String(value)


static func _read_required_number(
	dict: Dictionary,
	key: String,
	context: String,
	errors: Array[String]
) -> Variant:
	if not dict.has(key):
		errors.append("%s: missing required field '%s'" % [context, key])
		return null
	var value: Variant = dict[key]
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		errors.append("%s: '%s' must be a number" % [context, key])
		return null
	var number := float(value)
	if not is_finite(number):
		errors.append("%s: '%s' must be finite" % [context, key])
		return null
	return number


static func _read_optional_number(
	dict: Dictionary,
	key: String,
	fallback: float,
	context: String,
	errors: Array[String]
) -> float:
	if not dict.has(key):
		return fallback
	var value: Variant = _read_required_number(dict, key, context, errors)
	if value == null:
		return fallback
	return float(value)


static func _read_positive_number(
	dict: Dictionary,
	key: String,
	context: String,
	errors: Array[String]
) -> float:
	var value: Variant = _read_required_number(dict, key, context, errors)
	if value == null:
		return 0.0
	var number := float(value)
	if number <= 0.0:
		errors.append("%s: '%s' must be greater than zero" % [context, key])
		return 0.0
	return number


static func _read_non_negative_number(
	dict: Dictionary,
	key: String,
	context: String,
	errors: Array[String]
) -> float:
	var value: Variant = _read_required_number(dict, key, context, errors)
	if value == null:
		return 0.0
	var number := float(value)
	if number < 0.0:
		errors.append("%s: '%s' must be zero or greater" % [context, key])
		return 0.0
	return number


static func _read_optional_vector2(
	dict: Dictionary,
	key: String,
	context: String,
	errors: Array[String]
) -> Vec2d:
	if not dict.has(key):
		return Vec2d.zero()
	var value: Variant = dict[key]
	if typeof(value) != TYPE_ARRAY or (value as Array).size() != 2:
		errors.append("%s: '%s' must be an array of two numbers" % [context, key])
		return Vec2d.zero()
	var raw_x: Variant = value[0]
	var raw_y: Variant = value[1]
	if (typeof(raw_x) != TYPE_FLOAT and typeof(raw_x) != TYPE_INT) \
			or (typeof(raw_y) != TYPE_FLOAT and typeof(raw_y) != TYPE_INT):
		errors.append("%s: '%s' must contain only numbers" % [context, key])
		return Vec2d.zero()
	var x := float(raw_x)
	var y := float(raw_y)
	if not is_finite(x) or not is_finite(y):
		errors.append("%s: '%s' must contain finite numbers" % [context, key])
		return Vec2d.zero()
	return Vec2d.new(x, y)
