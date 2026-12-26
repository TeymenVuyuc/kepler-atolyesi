class_name WorldCanvas
extends Node2D
## Immediate-mode map renderer for the simulation labs.
##
## Reads simulation state and projects it through OrbitCamera using the
## currently selected non-rotating view frame (system barycenter or a body
## centre). Trails are presentation-only histories stored in that same frame's
## coordinates, so switching frames clears and restarts them.

const TRAIL_MAX_POINTS := 2048
const STAR_COUNT := 130
const FIT_CENTER_Y_OFFSET := 18.0
const MARGIN_LEFT := 40.0
const MARGIN_TOP := 82.0
const MARGIN_BOTTOM := 34.0
const SYSTEM_FIT_MARGIN := 1.12
const BODY_FRAME_FIT_MARGIN := 1.08
const BODY_ONLY_FIT_FACTOR := 3.2
const MIN_EARTH_VISUAL_RADIUS_PX := 5.0
const MIN_MOON_VISUAL_RADIUS_PX := 3.5
const MIN_GENERIC_VISUAL_RADIUS_PX := 4.0
const EARTH_FULL_DETAIL_RADIUS_PX := 12.0
const BODY_DETAIL_RADIUS_PX := 16.0
const VESSEL_ICON_MIN_SEPARATION_PX := 24.0
const PREDICTED_ORBIT_MIN_RADIUS_PX := 18.0
const PREDICTED_ORBIT_SEGMENTS := 160
const BARYCENTER_FRAME := "barycenter"

const MOON_CRATERS := [
	Vector3(-0.30, -0.18, 0.16),
	Vector3(0.22, 0.08, 0.20),
	Vector3(-0.08, 0.36, 0.12),
	Vector3(0.40, -0.34, 0.10),
	Vector3(-0.48, 0.26, 0.09),
]

var camera: OrbitCamera = OrbitCamera.new()
var simulation: Simulation = null
var scenario: ScenarioData = null
var frame_id: String = BARYCENTER_FRAME
var trail: Array[Vec2d] = []

var _body_trails: Dictionary = {}
var _next_trail_time_s: float = 0.0
var _fit_radius_m: float = 1.0
var _view_size: Vector2 = Vector2(1280.0, 720.0)
var _stars: Array[Dictionary] = []
var _land_masses: Array[PackedVector2Array] = []
var _sans_label: Font
var _mono_label: Font


func _ready() -> void:
	_sans_label = UiTokens.sans(600)
	_mono_label = UiTokens.mono_regular()
	_build_stars()
	_build_land_masses()
	_view_size = get_viewport_rect().size
	get_viewport().size_changed.connect(_on_viewport_resized)


func _process(_delta: float) -> void:
	queue_redraw()


func bind_scenario(p_scenario: ScenarioData, p_simulation: Simulation) -> void:
	scenario = p_scenario
	simulation = p_simulation
	var options := scenario.frame_options()
	frame_id = scenario.default_frame if options.has(scenario.default_frame) else BARYCENTER_FRAME
	_reset_trails()
	_layout_camera()
	queue_redraw()


func on_steps_executed(_step_count: int) -> void:
	on_simulation_advanced()


func on_simulation_advanced() -> void:
	# Trail sampling is driven by simulation time, not fixed-step count, so it
	# works identically for live Velocity Verlet steps and analytic coast jumps.
	if simulation == null or scenario == null:
		return
	if simulation.time_s + 1e-9 < _next_trail_time_s:
		return
	var origin := _frame_origin()
	for body in simulation.bodies:
		if not _should_record_body_trail(body):
			continue
		var points: Array = _body_trails.get(body.id, [])
		points.append(_relative_state(body.position, body.velocity, origin).position)
		if points.size() > TRAIL_MAX_POINTS:
			points.pop_front()
		_body_trails[body.id] = points
	if not simulation.vessels.is_empty():
		var vessel := simulation.vessels[0]
		trail.append(_relative_state(vessel.position, vessel.velocity, origin).position)
		if trail.size() > TRAIL_MAX_POINTS:
			trail.pop_front()
	_next_trail_time_s = simulation.time_s + scenario.trail_sample_interval_s


func current_frame() -> String:
	return frame_id


func frame_options() -> Array[String]:
	if scenario != null:
		return scenario.frame_options()
	var fallback: Array[String] = [BARYCENTER_FRAME]
	return fallback


func frame_label() -> String:
	if frame_id == BARYCENTER_FRAME:
		return "Kütle merkezi"
	var body := _find_body(frame_id)
	if body == null:
		return "Kütle merkezi"
	return "%s merkezli" % body.display_name


func cycle_frame() -> String:
	if scenario == null or simulation == null:
		return frame_id
	var options := scenario.frame_options()
	if options.is_empty():
		return frame_id
	var current_index := options.find(frame_id)
	frame_id = options[(current_index + 1) % options.size()]
	_reset_trails()
	_layout_camera()
	queue_redraw()
	return frame_id


func set_frame(p_frame_id: String) -> bool:
	if scenario == null or simulation == null:
		return false
	if not scenario.frame_options().has(p_frame_id) or p_frame_id == frame_id:
		return false
	frame_id = p_frame_id
	_reset_trails()
	_layout_camera()
	queue_redraw()
	return true


func body_trail_point_count(body_id: String) -> int:
	if not _body_trails.has(body_id):
		return 0
	var points: Array = _body_trails[body_id]
	return points.size()


func chart_rect() -> Rect2:
	var chart_width := maxf(1.0, _view_size.x - UiTokens.RAIL_WIDTH)
	var chart_height := maxf(1.0, _view_size.y - UiTokens.BOTTOM_BAR_HEIGHT)
	return Rect2(0.0, 0.0, chart_width, chart_height)


func is_in_chart(screen_point: Vector2) -> bool:
	return chart_rect().has_point(screen_point)


func zoom_at(screen_point: Vector2, factor: float) -> void:
	camera.zoom_at(screen_point, factor)
	queue_redraw()


func pan_by_pixels(delta_px: Vector2) -> void:
	camera.pan_by_pixels(delta_px)
	queue_redraw()


func fit_camera() -> void:
	camera.fit_view()
	queue_redraw()


func _on_viewport_resized() -> void:
	_view_size = get_viewport_rect().size
	_layout_camera()
	queue_redraw()


func _find_body(body_id: String) -> CelestialBodyState:
	if simulation == null:
		return null
	for body in simulation.bodies:
		if body.id == body_id:
			return body
	return null


func _primary_for_vessel(vessel: VesselState) -> CelestialBodyState:
	var primary := _find_body(vessel.primary_body_id)
	if primary == null and simulation != null and not simulation.bodies.is_empty():
		primary = simulation.bodies[0]
	return primary


func predicted_orbit_points() -> Array[Vec2d]:
	## Osculating conic of the first vessel around its primary, expressed in the
	## current view frame's coordinates. Empty when elements are undefined.
	var points: Array[Vec2d] = []
	if simulation == null or scenario == null or simulation.vessels.is_empty():
		return points
	var vessel := simulation.vessels[0]
	var primary := _primary_for_vessel(vessel)
	if primary == null:
		return points
	var origin := _frame_origin()
	var primary_relative := _relative_state(primary.position, primary.velocity, origin)
	var relative := ReferenceFrames.to_body_centered(
		FrameState.new(vessel.position, vessel.velocity), primary
	)
	var result := OrbitalMechanics.elements_from_state(
		relative.position,
		relative.velocity,
		primary.standard_gravitational_parameter()
	)
	if not result.is_ok():
		return points
	var elements := result.elements
	var sample_radius := maxf(_fit_radius_m * 1.35, elements.periapsis_radius_m * 1.05)
	var local_points := OrbitalMechanics.sample_conic(
		elements, sample_radius, PREDICTED_ORBIT_SEGMENTS
	)
	for local_point in local_points:
		points.append(primary_relative.position.add(local_point))
	return points


func _frame_origin() -> FrameState:
	if simulation == null or simulation.bodies.is_empty():
		return FrameState.new()
	if frame_id == BARYCENTER_FRAME:
		return ReferenceFrames.barycenter(simulation.bodies)
	var body := _find_body(frame_id)
	if body == null:
		return ReferenceFrames.barycenter(simulation.bodies)
	return ReferenceFrames.at_body(body)


func _relative_state(position: Vec2d, velocity: Vec2d, origin: FrameState) -> FrameState:
	return ReferenceFrames.relative_to(FrameState.new(position, velocity), origin)


func _should_record_body_trail(body: CelestialBodyState) -> bool:
	return not body.is_fixed and frame_id != body.id


func _reset_trails() -> void:
	trail.clear()
	_body_trails.clear()
	if simulation == null or scenario == null:
		return
	_next_trail_time_s = simulation.time_s + scenario.trail_sample_interval_s
	var origin := _frame_origin()
	for body in simulation.bodies:
		var points: Array[Vec2d] = []
		if _should_record_body_trail(body):
			points.append(_relative_state(body.position, body.velocity, origin).position)
		_body_trails[body.id] = points
	if not simulation.vessels.is_empty():
		var vessel := simulation.vessels[0]
		trail.append(_relative_state(vessel.position, vessel.velocity, origin).position)


func _fit_radius_for_frame() -> float:
	if simulation == null or simulation.bodies.is_empty():
		return 1.0
	if frame_id == BARYCENTER_FRAME:
		var origin := ReferenceFrames.barycenter(simulation.bodies)
		var max_radius := 0.0
		for body in simulation.bodies:
			var relative := _relative_state(body.position, body.velocity, origin)
			max_radius = maxf(max_radius, relative.position.length() + body.radius_m)
		for vessel in simulation.vessels:
			var relative := _relative_state(vessel.position, vessel.velocity, origin)
			max_radius = maxf(max_radius, relative.position.length())
			var primary := _primary_for_vessel(vessel)
			var orbit := _orbit_definition_for_vessel(vessel.id)
			if primary != null and orbit != null:
				var primary_relative := _relative_state(primary.position, primary.velocity, origin)
				max_radius = maxf(
					max_radius,
					primary_relative.position.length() + orbit.characteristic_orbit_radius_m(primary.radius_m)
				)
		return maxf(max_radius * SYSTEM_FIT_MARGIN, 1.0)

	var body := _find_body(frame_id)
	if body == null:
		return 1.0
	var orbit_radius := 0.0
	for orbit in scenario.vessel_orbits:
		if orbit.body_id == frame_id:
			orbit_radius = maxf(orbit_radius, orbit.characteristic_orbit_radius_m(body.radius_m))
	var fitted_radius := body.radius_m * BODY_ONLY_FIT_FACTOR
	if orbit_radius > 0.0:
		fitted_radius = maxf(orbit_radius, body.radius_m * 1.2)
	return fitted_radius * BODY_FRAME_FIT_MARGIN


func _orbit_definition_for_vessel(vessel_id: String) -> VesselOrbitDefinition:
	if scenario == null:
		return null
	for orbit in scenario.vessel_orbits:
		if orbit.id == vessel_id:
			return orbit
	return null


func _layout_camera() -> void:
	if scenario == null or simulation == null or simulation.bodies.is_empty():
		return
	var chart := chart_rect()
	var view_center := Vector2(chart.size.x * 0.5, chart.size.y * 0.5 + FIT_CENTER_Y_OFFSET)
	var half_extent_x := minf(view_center.x - MARGIN_LEFT, chart.size.x - view_center.x - MARGIN_LEFT)
	var half_extent_y := minf(view_center.y - MARGIN_TOP, chart.size.y - view_center.y - MARGIN_BOTTOM)
	var fit_half_extent := maxf(80.0, minf(half_extent_x, half_extent_y))
	_fit_radius_m = _fit_radius_for_frame()
	camera.configure(
		_view_size,
		view_center,
		fit_half_extent,
		Vec2d.zero(),
		_fit_radius_m
	)


func _is_near_chart(point: Vector2, margin_px: float) -> bool:
	var chart := chart_rect()
	return (
		point.x >= -margin_px and point.x <= chart.size.x + margin_px
		and point.y >= -margin_px and point.y <= chart.size.y + margin_px
	)


func _visual_radius_px(style: String, true_radius_px: float) -> float:
	match style:
		"earth":
			return maxf(true_radius_px, MIN_EARTH_VISUAL_RADIUS_PX)
		"moon":
			return maxf(true_radius_px, MIN_MOON_VISUAL_RADIUS_PX)
		_:
			return maxf(true_radius_px, MIN_GENERIC_VISUAL_RADIUS_PX)


func _glow_color(style: String) -> Color:
	match style:
		"earth":
			return UiTokens.COLOR_TELEMETRY
		"moon":
			return UiTokens.COLOR_MOON_LIGHT
		_:
			return UiTokens.COLOR_ACCENT


func _trail_color(style: String) -> Color:
	match style:
		"earth":
			return UiTokens.COLOR_TELEMETRY
		"moon":
			return UiTokens.COLOR_MOON_LIGHT
		_:
			return UiTokens.COLOR_GENERIC_LIGHT


func _draw() -> void:
	var full_rect := Rect2(Vector2.ZERO, _view_size)
	draw_rect(full_rect, UiTokens.COLOR_INK, true)
	var chart := chart_rect()
	_draw_stars(chart)
	_draw_dot_grid(chart)
	if simulation == null or scenario == null or simulation.bodies.is_empty():
		return

	var origin := _frame_origin()

	for body in simulation.bodies:
		var style := scenario.visual_style_for_body(body.id)
		var relative := _relative_state(body.position, body.velocity, origin)
		var center_px := camera.world_to_screen(relative.position)
		var true_radius_px := body.radius_m * camera.pixels_per_meter
		var visual_radius_px := _visual_radius_px(style, true_radius_px)
		if _is_near_chart(center_px, visual_radius_px + 90.0):
			_draw_body_glow(center_px, visual_radius_px, style)

	_draw_body_trails()
	_draw_predicted_orbit()
	_draw_vessel_trail_if_readable()

	for body in simulation.bodies:
		var style := scenario.visual_style_for_body(body.id)
		var relative := _relative_state(body.position, body.velocity, origin)
		var center_px := camera.world_to_screen(relative.position)
		var true_radius_px := body.radius_m * camera.pixels_per_meter
		var visual_radius_px := _visual_radius_px(style, true_radius_px)
		if _is_near_chart(center_px, visual_radius_px + 90.0):
			_draw_body(body, style, center_px, true_radius_px, visual_radius_px, chart)

	for vessel in simulation.vessels:
		var primary := _primary_for_vessel(vessel)
		if primary == null:
			continue
		var primary_relative := _relative_state(primary.position, primary.velocity, origin)
		var vessel_relative := _relative_state(vessel.position, vessel.velocity, origin)
		_draw_vessel(
			primary,
			vessel,
			camera.world_to_screen(primary_relative.position),
			camera.world_to_screen(vessel_relative.position),
			vessel_relative.velocity,
			chart
		)

	_draw_scale_bar(chart)


func _draw_stars(chart: Rect2) -> void:
	var pan_px := Vector2(
		(camera.center_m.x - camera.fit_center_m.x) * camera.pixels_per_meter,
		-(camera.center_m.y - camera.fit_center_m.y) * camera.pixels_per_meter
	)
	var offset := -pan_px * 0.035
	for star in _stars:
		var normalized: Vector2 = star["position"]
		var screen_x := fposmod(normalized.x * chart.size.x + offset.x, chart.size.x)
		var screen_y := fposmod(normalized.y * chart.size.y + offset.y, chart.size.y)
		var tint: Color = star["color"]
		tint.a = star["alpha"]
		draw_circle(Vector2(screen_x, screen_y), star["radius"], tint)


func _draw_dot_grid(chart: Rect2) -> void:
	const SPACING := 32.0
	var dot_color := Color(UiTokens.COLOR_TEXT_MUTED, 0.10)
	var x := SPACING * 0.5
	while x < chart.size.x:
		var y := SPACING * 0.5
		while y < chart.size.y:
			draw_circle(Vector2(x, y), 1.0, dot_color)
			y += SPACING
		x += SPACING


func _draw_body_glow(center_px: Vector2, radius_px: float, style: String) -> void:
	if radius_px < 1.5:
		return
	var glow := _glow_color(style)
	glow.a = 0.018
	for layer in range(7, 0, -1):
		var glow_radius := radius_px + float(layer) * 5.0
		draw_circle(center_px, glow_radius, glow)


func _draw_body(
	body: CelestialBodyState,
	style: String,
	center_px: Vector2,
	true_radius_px: float,
	visual_radius_px: float,
	chart: Rect2
) -> void:
	match style:
		"earth":
			if true_radius_px < EARTH_FULL_DETAIL_RADIUS_PX:
				_draw_earth_simple(center_px, visual_radius_px)
			else:
				_draw_earth(center_px, true_radius_px)
		"moon":
			_draw_moon(center_px, visual_radius_px, true_radius_px >= BODY_DETAIL_RADIUS_PX)
		_:
			_draw_generic_body(center_px, visual_radius_px, true_radius_px >= BODY_DETAIL_RADIUS_PX)

	if _sans_label == null:
		return
	var label := body.display_name
	var size := 13
	var text_width := _sans_label.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var label_offset := 24.0 if (
		style == "earth" and true_radius_px >= EARTH_FULL_DETAIL_RADIUS_PX
	) else 18.0
	var label_pos := Vector2(
		center_px.x - text_width * 0.5,
		center_px.y + visual_radius_px + label_offset
	)
	if label_pos.y < chart.size.y - 66.0:
		draw_string(
			_sans_label,
			label_pos,
			label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			size,
			Color(UiTokens.COLOR_TEXT, 0.82)
		)


func _draw_earth_simple(center_px: Vector2, radius_px: float) -> void:
	draw_circle(center_px, radius_px, UiTokens.COLOR_EARTH_DARK)
	var highlight_direction := Vector2(-0.46, -0.70).normalized()
	draw_circle(center_px + highlight_direction * radius_px * 0.16, radius_px * 0.80, UiTokens.COLOR_EARTH_LIGHT)
	draw_arc(center_px, radius_px, 0.0, TAU, 28, Color(0.66, 0.89, 0.85, 0.62), 1.1, true)


func _draw_earth(center_px: Vector2, radius_px: float) -> void:
	# Base disc and a 24-step lit dome tangent toward the upper-left highlight.
	draw_circle(center_px, radius_px, UiTokens.COLOR_EARTH_DARK)
	var light_steps := 24
	for step_index in range(light_steps + 1):
		var fraction := float(step_index) / float(light_steps)
		var shift := 0.30 * radius_px * (1.0 - fraction)
		var disc_radius := radius_px - shift
		var disc_center := center_px + Vector2(-0.46, -0.70).normalized() * shift
		var disc_color := UiTokens.COLOR_EARTH_DARK.lerp(UiTokens.COLOR_EARTH_LIGHT, fraction)
		draw_circle(disc_center, disc_radius, disc_color)

	if radius_px >= 26.0:
		var land_material := Color(UiTokens.COLOR_EARTH_LAND, 0.86)
		var land_material_dark := Color(UiTokens.COLOR_EARTH_LAND_DARK, 0.90)
		for mass_index in range(_land_masses.size()):
			var normalized_shape := _land_masses[mass_index]
			var polygon := PackedVector2Array()
			for point in normalized_shape:
				polygon.append(center_px + point * radius_px)
			var land_color := land_material if mass_index == 1 else land_material_dark
			draw_colored_polygon(polygon, land_color)

		var grid_color := Color(UiTokens.COLOR_TEXT, 0.085)
		for latitude in [-0.66, -0.33, 0.0, 0.33, 0.66]:
			var ring_center := center_px + Vector2(0.0, latitude * radius_px)
			var ring_rx := sqrt(maxf(0.0, 1.0 - latitude * latitude)) * radius_px * 0.98
			var ring_ry := maxf(1.5, ring_rx * 0.17)
			draw_polyline(_ellipse_points(ring_center, ring_rx, ring_ry), grid_color, 1.0, true)

	draw_arc(center_px, radius_px, 0.0, TAU, 128, Color(0.66, 0.89, 0.85, 0.58), 1.4, true)


func _draw_moon(center_px: Vector2, radius_px: float, with_craters: bool) -> void:
	draw_circle(center_px, radius_px, UiTokens.COLOR_MOON_DARK)
	var light_steps := 18
	for step_index in range(light_steps + 1):
		var fraction := float(step_index) / float(light_steps)
		var shift := 0.32 * radius_px * (1.0 - fraction)
		var disc_radius := radius_px - shift
		var disc_center := center_px + Vector2(-0.46, -0.70).normalized() * shift
		var disc_color := UiTokens.COLOR_MOON_DARK.lerp(UiTokens.COLOR_MOON_LIGHT, fraction)
		draw_circle(disc_center, disc_radius, disc_color)

	if with_craters:
		for crater in MOON_CRATERS:
			var crater_data: Vector3 = crater
			var crater_center := center_px + Vector2(crater_data.x, crater_data.y) * radius_px
			var crater_radius: float = crater_data.z * radius_px
			draw_circle(crater_center, crater_radius, Color(UiTokens.COLOR_MOON_CRATER, 0.55))
			draw_arc(
				crater_center, crater_radius, 0.0, TAU, 24,
				Color(UiTokens.COLOR_MOON_LIGHT, 0.30), 1.0, true
			)

	draw_arc(center_px, radius_px, 0.0, TAU, 72, Color(0.90, 0.88, 0.82, 0.55), 1.2, true)


func _draw_generic_body(center_px: Vector2, radius_px: float, with_details: bool) -> void:
	draw_circle(center_px, radius_px, UiTokens.COLOR_GENERIC_DARK)
	var light_steps := 16
	for step_index in range(light_steps + 1):
		var fraction := float(step_index) / float(light_steps)
		var shift := 0.30 * radius_px * (1.0 - fraction)
		var disc_radius := radius_px - shift
		var disc_center := center_px + Vector2(-0.46, -0.70).normalized() * shift
		var disc_color := UiTokens.COLOR_GENERIC_DARK.lerp(UiTokens.COLOR_GENERIC_LIGHT, fraction)
		draw_circle(disc_center, disc_radius, disc_color)

	if with_details:
		draw_arc(
			center_px, radius_px * 0.72, 0.2, 2.4, 24,
			Color(UiTokens.COLOR_INK, 0.22), maxf(1.0, radius_px * 0.05), true
		)

	draw_arc(center_px, radius_px, 0.0, TAU, 64, Color(0.88, 0.78, 0.60, 0.5), 1.2, true)


func _draw_body_trails() -> void:
	if simulation == null or scenario == null:
		return
	for body in simulation.bodies:
		if not _body_trails.has(body.id):
			continue
		var points: Array = _body_trails[body.id]
		if points.size() < 2:
			continue
		var style := scenario.visual_style_for_body(body.id)
		_draw_trail_points(points, _trail_color(style), 1.6, 0.04, 0.60)


func _draw_predicted_orbit() -> void:
	if simulation == null or scenario == null or simulation.vessels.is_empty():
		return
	var vessel := simulation.vessels[0]
	var primary := _primary_for_vessel(vessel)
	if primary == null:
		return
	var origin := _frame_origin()
	var primary_relative := _relative_state(primary.position, primary.velocity, origin)
	var primary_px := camera.world_to_screen(primary_relative.position)
	if not _is_near_chart(primary_px, 120.0):
		return
	var world_points := predicted_orbit_points()
	if world_points.size() < 2:
		return
	var screen_points := PackedVector2Array()
	var max_screen_radius := 0.0
	for world_point in world_points:
		var screen_point := camera.world_to_screen(world_point)
		screen_points.append(screen_point)
		max_screen_radius = maxf(max_screen_radius, screen_point.distance_to(primary_px))
	if max_screen_radius < PREDICTED_ORBIT_MIN_RADIUS_PX:
		return
	draw_polyline(screen_points, Color(UiTokens.COLOR_TELEMETRY, 0.52), 1.3, true)


func _draw_vessel_trail_if_readable() -> void:
	# In system view a low orbit collapses into a tiny amber ring around its
	# primary that reads as clutter rather than a trajectory. Only draw the
	# vessel trail when its orbit is large enough on screen to be legible.
	if not simulation.vessels.is_empty():
		var vessel := simulation.vessels[0]
		var primary := _primary_for_vessel(vessel)
		if primary != null:
			var separation_m := vessel.position.distance_to(primary.position)
			if separation_m * camera.pixels_per_meter < PREDICTED_ORBIT_MIN_RADIUS_PX:
				return
	_draw_trail()


func _draw_trail() -> void:
	_draw_trail_points(trail, UiTokens.COLOR_ACCENT, 2.0, 0.04, 0.88)


func _draw_trail_points(points_data: Array, base_color: Color, width: float, alpha_start: float, alpha_end: float) -> void:
	if points_data.size() < 2:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var last_index := points_data.size() - 1
	for point_index in range(points_data.size()):
		var world_point: Vec2d = points_data[point_index]
		points.append(camera.world_to_screen(world_point))
		var age := float(point_index) / float(last_index)
		var eased_age := age * age * (3.0 - 2.0 * age)
		colors.append(Color(base_color, lerpf(alpha_start, alpha_end, eased_age)))
	draw_polyline_colors(points, colors, width, true)


func _draw_vessel(
	_primary: CelestialBodyState,
	vessel: VesselState,
	primary_px: Vector2,
	vessel_px: Vector2,
	relative_velocity: Vec2d,
	chart: Rect2
) -> void:
	if not _is_near_chart(vessel_px, 80.0):
		return
	var separation_px := vessel_px.distance_to(primary_px)
	if separation_px < VESSEL_ICON_MIN_SEPARATION_PX:
		# At system scale the vessel sits almost on top of its primary. A small
		# marker keeps it visible without drawing a misleading icon or label.
		draw_circle(vessel_px, 2.4, UiTokens.COLOR_TELEMETRY)
		return

	if _is_near_chart(primary_px, 40.0) and separation_px <= maxf(chart.size.x, chart.size.y) * 1.3:
		draw_dashed_line(
			primary_px,
			vessel_px,
			Color(UiTokens.COLOR_TEXT, 0.17),
			1.0,
			5.0,
			true,
			true
		)

	var heading := atan2(-relative_velocity.y, relative_velocity.x)
	var marker_radius := 14.0
	draw_arc(vessel_px, marker_radius, 0.0, TAU, 40, Color(UiTokens.COLOR_TELEMETRY, 0.55), 1.2, true)

	# Solar wings perpendicular to velocity, body diamond along velocity.
	var left_wing := PackedVector2Array([
		_rotated(vessel_px, Vector2(-4.0, -15.0), heading),
		_rotated(vessel_px, Vector2(4.0, -15.0), heading),
		_rotated(vessel_px, Vector2(4.0, -5.0), heading),
		_rotated(vessel_px, Vector2(-4.0, -5.0), heading),
	])
	var right_wing := PackedVector2Array([
		_rotated(vessel_px, Vector2(-4.0, 5.0), heading),
		_rotated(vessel_px, Vector2(4.0, 5.0), heading),
		_rotated(vessel_px, Vector2(4.0, 15.0), heading),
		_rotated(vessel_px, Vector2(-4.0, 15.0), heading),
	])
	var panel_color := Color(UiTokens.COLOR_TELEMETRY, 0.90)
	draw_colored_polygon(left_wing, panel_color)
	draw_colored_polygon(right_wing, panel_color)
	draw_line(
		_rotated(vessel_px, Vector2(0.0, -15.0), heading),
		_rotated(vessel_px, Vector2(0.0, -5.0), heading),
		Color(UiTokens.COLOR_INK, 0.55),
		1.0,
		true
	)
	draw_line(
		_rotated(vessel_px, Vector2(0.0, 5.0), heading),
		_rotated(vessel_px, Vector2(0.0, 15.0), heading),
		Color(UiTokens.COLOR_INK, 0.55),
		1.0,
		true
	)
	var body_shape := PackedVector2Array([
		_rotated(vessel_px, Vector2(-5.5, 0.0), heading),
		_rotated(vessel_px, Vector2(0.0, -3.8), heading),
		_rotated(vessel_px, Vector2(5.5, 0.0), heading),
		_rotated(vessel_px, Vector2(0.0, 3.8), heading),
	])
	draw_colored_polygon(body_shape, UiTokens.COLOR_TEXT)

	var arrow_start := _rotated(vessel_px, Vector2(19.0, 0.0), heading)
	var arrow_end := _rotated(vessel_px, Vector2(38.0, 0.0), heading)
	draw_line(arrow_start, arrow_end, Color(UiTokens.COLOR_TELEMETRY, 0.72), 1.4, true)
	var arrow_head := PackedVector2Array([
		arrow_end,
		_rotated(vessel_px, Vector2(31.0, -3.5), heading),
		_rotated(vessel_px, Vector2(31.0, 3.5), heading),
	])
	draw_colored_polygon(arrow_head, Color(UiTokens.COLOR_TELEMETRY, 0.80))

	if _sans_label != null:
		var label := vessel.display_name
		var size := 13
		var label_size := _sans_label.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		var label_pos := vessel_px + Vector2(20.0, -22.0)
		if label_pos.x + label_size.x > chart.size.x - 16.0:
			label_pos.x = vessel_px.x - 20.0 - label_size.x
		if label_pos.y < 70.0:
			label_pos.y = vessel_px.y + 34.0
		draw_string(
			_sans_label,
			label_pos,
			label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			size,
			Color(UiTokens.COLOR_TEXT, 0.92)
		)


func _draw_scale_bar(chart: Rect2) -> void:
	if _mono_label == null:
		return
	var target_length_m := 118.0 / camera.pixels_per_meter
	var nice_length_m := TelemetryFormat.nice_length_m(target_length_m)
	if nice_length_m <= 0.0:
		return
	var bar_length_px := nice_length_m * camera.pixels_per_meter
	var start := Vector2(28.0, chart.size.y - 24.0)
	var end := start + Vector2(bar_length_px, 0.0)
	var bar_color := Color(UiTokens.COLOR_TEXT, 0.62)
	draw_line(start, end, bar_color, 1.4, true)
	draw_line(start + Vector2(0.0, -4.0), start + Vector2(0.0, 4.0), bar_color, 1.4, true)
	draw_line(end + Vector2(0.0, -4.0), end + Vector2(0.0, 4.0), bar_color, 1.4, true)
	var label := TelemetryFormat.format_distance_km(nice_length_m)
	draw_string(
		_mono_label,
		Vector2(start.x, start.y - 9.0),
		label,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		11,
		UiTokens.COLOR_TEXT_MUTED
	)


func _ellipse_points(center: Vector2, radius_x: float, radius_y: float, segments: int = 56) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(segments + 1):
		var angle := TAU * float(index) / float(segments)
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points


func _rotated(origin: Vector2, local_point: Vector2, angle_rad: float) -> Vector2:
	var c := cos(angle_rad)
	var s := sin(angle_rad)
	return origin + Vector2(
		local_point.x * c - local_point.y * s,
		local_point.x * s + local_point.y * c
	)


func _build_stars() -> void:
	_stars.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261225
	for _index in range(STAR_COUNT):
		var mix := rng.randf()
		var tint := Color("ece5d3").lerp(Color("9fd8d0"), mix * 0.65)
		_stars.append({
			"position": Vector2(rng.randf(), rng.randf()),
			"radius": 0.55 + rng.randf() * 0.95,
			"alpha": 0.12 + rng.randf() * 0.34,
			"color": tint,
		})


func _build_land_masses() -> void:
	# Stylised, original landmasses in unit-disc coordinates (y grows downward).
	_land_masses = [
		PackedVector2Array([
			Vector2(-0.64, -0.16), Vector2(-0.54, -0.40), Vector2(-0.34, -0.56),
			Vector2(-0.16, -0.48), Vector2(-0.10, -0.30), Vector2(-0.20, -0.12),
			Vector2(-0.10, 0.02), Vector2(-0.26, 0.10), Vector2(-0.46, 0.02),
		]),
		PackedVector2Array([
			Vector2(0.04, 0.06), Vector2(0.20, -0.10), Vector2(0.44, -0.08),
			Vector2(0.64, 0.12), Vector2(0.58, 0.34), Vector2(0.42, 0.56),
			Vector2(0.22, 0.52), Vector2(0.10, 0.32),
		]),
		PackedVector2Array([
			Vector2(-0.52, 0.26), Vector2(-0.34, 0.24), Vector2(-0.24, 0.40),
			Vector2(-0.30, 0.56), Vector2(-0.46, 0.54),
		]),
		PackedVector2Array([
			Vector2(0.72, -0.26), Vector2(0.82, -0.20), Vector2(0.78, -0.08),
			Vector2(0.68, -0.14),
		]),
	]
