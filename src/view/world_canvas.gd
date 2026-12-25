class_name WorldCanvas
extends Node2D
## Immediate-mode map renderer for the Gravity Lab.
##
## Reads the simulation state and projects it through OrbitCamera. It never
## mutates physics state; trail points are a presentation-only history.

const TRAIL_MAX_POINTS := 2048
const STAR_COUNT := 130
const FIT_CENTER_Y_OFFSET := 18.0
const MARGIN_LEFT := 40.0
const MARGIN_TOP := 82.0
const MARGIN_BOTTOM := 34.0

var camera: OrbitCamera = OrbitCamera.new()
var simulation: Simulation = null
var scenario: ScenarioData = null
var trail: Array[Vec2d] = []

var _next_trail_step: int = 0
var _trail_step_interval: int = 30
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
	trail.clear()
	_trail_step_interval = maxi(
		1, int(round(scenario.trail_sample_interval_s / scenario.fixed_dt_s))
	)
	_next_trail_step = simulation.step_count + _trail_step_interval
	if not simulation.vessels.is_empty():
		trail.append(simulation.vessels[0].position)
	_layout_camera()
	queue_redraw()


func on_steps_executed(_step_count: int) -> void:
	if simulation == null or simulation.vessels.is_empty():
		return
	if simulation.step_count < _next_trail_step:
		return
	trail.append(simulation.vessels[0].position)
	if trail.size() > TRAIL_MAX_POINTS:
		trail.pop_front()
	_next_trail_step = simulation.step_count + _trail_step_interval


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


func _layout_camera() -> void:
	if scenario == null or simulation == null or simulation.bodies.is_empty():
		return
	var chart := chart_rect()
	var view_center := Vector2(chart.size.x * 0.5, chart.size.y * 0.5 + FIT_CENTER_Y_OFFSET)
	var half_extent_x := minf(view_center.x - MARGIN_LEFT, chart.size.x - view_center.x - MARGIN_LEFT)
	var half_extent_y := minf(view_center.y - MARGIN_TOP, chart.size.y - view_center.y - MARGIN_BOTTOM)
	var fit_half_extent := maxf(80.0, minf(half_extent_x, half_extent_y))
	camera.configure(
		_view_size,
		view_center,
		fit_half_extent,
		simulation.bodies[0].position,
		scenario.fit_radius_m
	)


func _draw() -> void:
	var full_rect := Rect2(Vector2.ZERO, _view_size)
	draw_rect(full_rect, UiTokens.COLOR_INK, true)
	var chart := chart_rect()
	_draw_stars(chart)
	_draw_dot_grid(chart)
	if simulation == null or simulation.bodies.is_empty():
		return

	var primary := simulation.bodies[0]
	var primary_px := camera.world_to_screen(primary.position)
	var primary_radius_px := primary.radius_m * camera.pixels_per_meter
	_draw_body_glow(primary_px, primary_radius_px)
	_draw_earth(primary, primary_px, primary_radius_px)
	_draw_trail()
	if not simulation.vessels.is_empty():
		_draw_vessel(primary, simulation.vessels[0], chart)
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


func _draw_body_glow(center_px: Vector2, radius_px: float) -> void:
	if radius_px < 2.0:
		return
	for layer in range(7, 0, -1):
		var glow_radius := radius_px + float(layer) * 5.0
		draw_circle(center_px, glow_radius, Color(UiTokens.COLOR_TELEMETRY, 0.018))


func _draw_earth(body: CelestialBodyState, center_px: Vector2, radius_px: float) -> void:
	var chart := chart_rect()
	if radius_px < 1.5:
		draw_circle(center_px, 2.5, UiTokens.COLOR_TELEMETRY)
		return
	if center_px.x + radius_px < 0.0 or center_px.x - radius_px > chart.size.x \
			or center_px.y + radius_px < 0.0 or center_px.y - radius_px > chart.size.y:
		return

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

	if radius_px >= 24.0 and _sans_label != null:
		var label := body.display_name
		var size := 13
		var text_width := _sans_label.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var label_pos := Vector2(center_px.x - text_width * 0.5, center_px.y + radius_px + 24.0)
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


func _draw_trail() -> void:
	if trail.size() < 2:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var last_index := trail.size() - 1
	for point_index in range(trail.size()):
		points.append(camera.world_to_screen(trail[point_index]))
		var age := float(point_index) / float(last_index)
		var eased_age := age * age * (3.0 - 2.0 * age)
		colors.append(Color(UiTokens.COLOR_ACCENT, lerpf(0.04, 0.88, eased_age)))
	draw_polyline_colors(points, colors, 2.0, true)


func _draw_vessel(primary: CelestialBodyState, vessel: VesselState, chart: Rect2) -> void:
	var primary_px := camera.world_to_screen(primary.position)
	var vessel_px := camera.world_to_screen(vessel.position)
	draw_dashed_line(
		primary_px,
		vessel_px,
		Color(UiTokens.COLOR_TEXT, 0.17),
		1.0,
		5.0,
		true,
		true
	)

	var velocity := vessel.velocity
	var heading := atan2(-velocity.y, velocity.x)
	var marker_radius := 15.0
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

	# Short prograde arrow so heading is readable before the vessel moves far.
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
		if label_pos.y < 58.0:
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
