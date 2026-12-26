extends GutTest

const SCENE_PATH := "res://scenes/kepler_coast_lab.tscn"
const MU_EARTH := PhysicalConstants.G * 5.9722e24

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


func _push_action(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	scene.get_viewport().push_input(event)


func _advance_frames(count: int) -> void:
	for _frame in range(count):
		host.advance_real_time(1.0 / 60.0)


func test_scene_loads_eccentric_orbit_with_hud_panel_event_line_and_full_conic() -> void:
	assert_not_null(host.simulation)
	assert_eq(host.simulation.bodies.size(), 1)
	assert_eq(hud.title_label.text, "Kepler Kıyı Laboratuvarı")
	assert_eq(hud.summary_label.text, "Eliptik yörünge · olaylar ve otomatik yavaşlama")
	assert_true(hud.frame_info_label.text.contains("Dünya merkezli"), hud.frame_info_label.text)
	assert_eq(hud.warp_label.text, "1.000×")
	assert_eq(hud._time_mode_label.text, "Canlı N-cisim · sabit adım")
	assert_true(hud._annotation.text.contains("Velocity Verlet"), hud._annotation.text)
	assert_true(hud._event_info_label.visible, "an event line must be shown for the scheduled apoapsis")

	assert_eq(hud.telemetry_labels["altitude"].text, "41.629")
	assert_eq(hud.telemetry_labels["orbit_radius"].text, "48.000")
	assert_eq(hud.telemetry_labels["speed"].text, "3.645")
	assert_eq(hud.telemetry_labels["gravity"].text, "0,17")
	assert_eq(hud.telemetry_labels["specific_energy"].text, "-1,66")
	assert_eq(hud.orbit_labels["classification"].text, "Elips")
	assert_eq(hud.orbit_labels["apoapsis"].text, "192.000 km")
	assert_eq(hud.orbit_labels["periapsis"].text, "48.000 km")
	assert_eq(hud.orbit_labels["period"].text, "4,79 gün")
	assert_eq(hud.orbit_labels["eccentricity"].text, "0,600000")
	assert_eq(hud.orbit_labels["semi_major_axis"].text, "120.000 km")

	assert_true(hud._event_info_label.text.begins_with("Sonraki olay:"), hud._event_info_label.text)
	assert_true(hud._event_info_label.text.contains("Apoapsis"), hud._event_info_label.text)

	var points := canvas.predicted_orbit_points()
	var min_radius := INF
	var max_radius := 0.0
	for point in points:
		min_radius = minf(min_radius, point.length())
		max_radius = maxf(max_radius, point.length())
	assert_eq(points.size(), 161)
	assert_almost_eq(min_radius, 48_000_000.0, 1.0)
	assert_almost_eq(max_radius, 192_000_000.0, 1.0)
	# The initial velocity follows the standard vis-viva speed at periapsis.
	assert_almost_eq(
		host.simulation.vessels[0].velocity.length(),
		sqrt(MU_EARTH * 1.6 / 48_000_000.0),
		1e-6
	)


func test_warp_keys_six_and_seven_enter_kepler_launch_coast_and_five_returns_to_live() -> void:
	_push_action("sim_warp_6")
	assert_eq(host.warp_multiplier, 100_000.0)
	assert_true(host.is_analytic_coasting())
	assert_eq(hud.warp_label.text, "100.000×")
	assert_eq(hud._time_mode_label.text, "Kepler kıyısı · analitik yayılım")
	assert_true(hud._annotation.text.contains("Kepler kıyısı"), hud._annotation.text)

	_push_action("sim_warp_7")
	assert_eq(host.warp_multiplier, 1_000_000.0)
	assert_true(host.is_analytic_coasting())
	assert_eq(hud.warp_label.text, "1.000.000×")
	assert_eq(hud._time_mode_label.text, "Kepler kıyısı · analitik yayılım")
	assert_true(hud._annotation.text.contains("Kepler kıyısı"), hud._annotation.text)

	_push_action("sim_warp_5")
	assert_eq(host.warp_multiplier, 10_000.0)
	assert_false(host.is_analytic_coasting())
	assert_eq(hud.warp_label.text, "10.000×")
	assert_eq(hud._time_mode_label.text, "Canlı N-cisim · sabit adım")
	assert_true(hud._annotation.text.contains("Velocity Verlet"), hud._annotation.text)


func test_high_warp_ui_shows_auto_slow_then_next_event_and_resumes_coast() -> void:
	_push_action("sim_warp_7")
	var apoapsis_event_id := host.next_event().event_id
	var auto_slow_frames := 0
	while not host.is_auto_slowing() and auto_slow_frames < 60:
		_advance_frames(1)
		auto_slow_frames += 1
	assert_true(host.is_auto_slowing(), "auto-slow should engage before the apoapsis")
	assert_eq(hud.warp_label.text, "1.000×")
	assert_eq(hud._time_mode_label.text, "Otomatik yavaşlama")
	assert_true(hud._event_info_label.text.contains("Apoapsis"), hud._event_info_label.text)

	var event_frames := 0
	while host.last_event() == null and event_frames < 80:
		_advance_frames(1)
		event_frames += 1
	assert_not_null(host.last_event())
	assert_eq(host.last_event().event_id, apoapsis_event_id)
	assert_eq(host.last_event().event_id, "apsis:probe:apoapsis")
	assert_eq(host.next_event().event_id, "atmosphere_boundary")
	assert_true(hud._event_info_label.text.contains("Atmosfer sınırı"), hud._event_info_label.text)
	assert_eq(hud._time_mode_label.text, "Otomatik yavaşlama")
	assert_eq(hud.warp_label.text, "1.000×")

	var hold_frames := 0
	while host.is_auto_slowing() and hold_frames < 60:
		_advance_frames(1)
		hold_frames += 1
	assert_false(host.is_auto_slowing(), "auto-slow must release after the hold window")
	assert_eq(hud._time_mode_label.text, "Kepler kıyısı · analitik yayılım")
	assert_eq(hud.warp_label.text, "1.000.000×")
	assert_true(hud._event_info_label.text.contains("Atmosfer sınırı"), hud._event_info_label.text)
