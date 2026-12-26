extends GutTest

const SCENE_PATH := "res://scenes/gravity_lab.tscn"

var scene: Node
var host: SimulationHost
var canvas: WorldCanvas
var hud: GravityLabHud


func before_each() -> void:
	scene = load(SCENE_PATH).instantiate()
	add_child_autofree(scene)
	host = scene.get_node("SimulationHost")
	canvas = scene.get_node("WorldCanvas")
	hud = scene.get_node("HudLayer")
	host.auto_step_enabled = false


func _press_action(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame


func _push_action(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	scene.get_viewport().push_input(event)


func test_scene_starts_with_loaded_scenario_hud_and_initial_telemetry() -> void:
	assert_not_null(host.simulation)
	assert_not_null(canvas.scenario)
	assert_eq(hud.title_label.text, "Yerçekimi Laboratuvarı")
	assert_eq(hud.summary_label.text, "Dünya · 12.000 km dairesel yörünge")
	assert_eq(hud.warp_label.text, "1.000×")
	assert_eq(hud.flow_label.text, "Akışta")
	assert_false(hud.pause_banner.visible)
	assert_eq(hud.telemetry_labels["mission_time"].text, "T+ 00:00:00")
	assert_eq(hud.telemetry_labels["altitude"].text, "12.000")
	assert_eq(hud.telemetry_labels["orbit_radius"].text, "18.371")
	assert_eq(hud.telemetry_labels["speed"].text, "4.658")
	assert_eq(hud.telemetry_labels["gravity"].text, "1,18")
	assert_eq(hud.telemetry_labels["specific_energy"].text, "-10,85")
	assert_eq(hud.orbit_labels["classification"].text, "Dairesel")
	assert_eq(hud.orbit_labels["apoapsis"].text, "18.371 km")
	assert_eq(hud.orbit_labels["periapsis"].text, "18.371 km")
	assert_eq(hud.orbit_labels["period"].text, "6 sa 53 dk")
	assert_eq(hud.orbit_labels["eccentricity"].text, "0,000000")
	assert_eq(hud.orbit_labels["semi_major_axis"].text, "18.371 km")
	assert_eq(canvas.trail.size(), 1)
	assert_gt(canvas.camera.pixels_per_meter, 0.0)


func test_predicted_orbit_is_a_full_conic_around_earth() -> void:
	var points := canvas.predicted_orbit_points()
	var expected_radius := 6_371_000.0 + 12_000_000.0

	assert_eq(points.size(), 161)
	for point_index in range(0, points.size(), 8):
		assert_almost_eq(
			points[point_index].length(),
			expected_radius,
			expected_radius * 1e-8,
			"predicted conic must stay on the circular orbit"
		)
	assert_lt(points[0].distance_to(points[points.size() - 1]), expected_radius * 1e-12)


func test_advancing_simulation_updates_clock_telemetry_and_trail() -> void:
	host.set_warp_index(2)  # 100x

	host.advance_real_time(0.1)
	assert_eq(hud.telemetry_labels["mission_time"].text, "T+ 00:00:10")
	assert_eq(hud.warp_label.text, "100×")
	assert_eq(canvas.trail.size(), 1)

	host.advance_real_time(0.25)
	assert_eq(host.simulation.step_count, 35)
	assert_eq(hud.telemetry_labels["mission_time"].text, "T+ 00:00:35")
	assert_eq(canvas.trail.size(), 2, "trail samples every 30 simulated seconds")


func test_input_actions_control_warp_pause_and_reset() -> void:
	_push_action("sim_warp_2")
	assert_eq(host.warp_multiplier, 10.0)
	assert_eq(hud.warp_label.text, "10×")

	_push_action("sim_toggle_pause")
	assert_true(host.paused)
	assert_eq(hud.flow_label.text, "Duraklatıldı")
	assert_true(hud.pause_banner.visible)
	assert_eq(host.advance_real_time(1.0), 0)

	_push_action("sim_toggle_pause")
	assert_false(host.paused)
	assert_eq(hud.flow_label.text, "Akışta")
	assert_false(hud.pause_banner.visible)

	_push_action("sim_warp_5")
	assert_eq(host.warp_multiplier, 10000.0)
	assert_eq(hud.warp_label.text, "10.000×")

	host.advance_real_time(0.01)
	_push_action("sim_reset")
	assert_eq(host.simulation.step_count, 0)
	assert_eq(host.warp_multiplier, 1000.0)
	assert_eq(hud.warp_label.text, "1.000×")
	assert_eq(hud.telemetry_labels["mission_time"].text, "T+ 00:00:00")
	assert_eq(canvas.trail.size(), 1)


func test_input_actions_reach_the_scene_through_the_input_pipeline() -> void:
	await _press_action("sim_warp_3")

	assert_eq(host.warp_multiplier, 100.0)
	assert_eq(hud.warp_label.text, "100×")


func test_camera_fit_action_restores_scale_and_center_after_zoom_and_pan() -> void:
	var chart := canvas.chart_rect()
	canvas.camera.zoom_at(chart.position + chart.size * 0.5, 3.0)
	canvas.camera.pan_by_pixels(Vector2(70.0, -40.0))

	_push_action("camera_fit")

	assert_almost_eq(canvas.camera.pixels_per_meter, canvas.camera.fit_pixels_per_meter, 1e-18)
	assert_true(canvas.camera.center_m.equals(Vec2d.zero()))


func test_mouse_wheel_zooms_inside_chart_but_not_over_rail() -> void:
	var chart := canvas.chart_rect()
	var inside := chart.position + chart.size * 0.5
	var over_rail := Vector2(chart.end.x + 80.0, chart.size.y * 0.5)
	var ppm_before := canvas.camera.pixels_per_meter

	var ignored_wheel := InputEventMouseButton.new()
	ignored_wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	ignored_wheel.pressed = true
	ignored_wheel.position = over_rail
	scene.get_viewport().push_input(ignored_wheel, true)
	assert_almost_eq(canvas.camera.pixels_per_meter, ppm_before, 1e-18)

	var zoom_wheel := InputEventMouseButton.new()
	zoom_wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom_wheel.pressed = true
	zoom_wheel.position = inside
	scene.get_viewport().push_input(zoom_wheel, true)
	assert_almost_eq(canvas.camera.pixels_per_meter, ppm_before * 1.16, 1e-18, "ppb=%s got=%s" % [ppm_before, canvas.camera.pixels_per_meter])


func test_right_button_drag_pans_the_camera() -> void:
	var chart := canvas.chart_rect()
	var start := chart.position + chart.size * 0.5
	var ppm := canvas.camera.pixels_per_meter
	var center_before := canvas.camera.center_m

	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	press.position = start
	scene.get_viewport().push_input(press, true)

	var motion := InputEventMouseMotion.new()
	motion.position = start + Vector2(30.0, -20.0)
	motion.relative = Vector2(30.0, -20.0)
	scene.get_viewport().push_input(motion, true)

	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_RIGHT
	release.pressed = false
	release.position = motion.position
	scene.get_viewport().push_input(release, true)

	var expected_x := center_before.x - 30.0 / ppm
	var expected_y := center_before.y - 20.0 / ppm
	assert_almost_eq(canvas.camera.center_m.x, expected_x, 1e-3)
	assert_almost_eq(canvas.camera.center_m.y, expected_y, 1e-3)

	var second_motion := InputEventMouseMotion.new()
	second_motion.position = motion.position + Vector2(50.0, 50.0)
	second_motion.relative = Vector2(50.0, 50.0)
	scene.get_viewport().push_input(second_motion, true)
	assert_almost_eq(canvas.camera.center_m.x, expected_x, 1e-3, "motion after release must not pan")
