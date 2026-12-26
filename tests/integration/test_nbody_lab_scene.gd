extends GutTest

const SCENE_PATH := "res://scenes/nbody_lab.tscn"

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


func test_scene_loads_earth_moon_system_in_barycenter_view_with_initial_telemetry() -> void:
	assert_not_null(host.simulation)
	assert_eq(host.simulation.bodies.size(), 2)
	assert_eq(host.simulation.bodies[0].id, "earth")
	assert_eq(host.simulation.bodies[1].id, "moon")
	assert_false(host.simulation.bodies[0].is_fixed)
	assert_false(host.simulation.bodies[1].is_fixed)

	assert_eq(hud.title_label.text, "Dünya–Ay N-Cisim Laboratuvarı")
	assert_eq(hud.summary_label.text, "Karşılıklı çekim · 384.400 km Dünya–Ay uzaklığı")
	assert_eq(hud.warp_label.text, "1.000×")
	assert_eq(hud.flow_label.text, "Akışta")
	assert_true(hud.frame_info_label.text.contains("Kütle merkezi"), hud.frame_info_label.text)
	assert_eq(canvas.current_frame(), "barycenter")
	assert_eq(canvas.frame_label(), "Kütle merkezi")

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

	assert_eq(hud.system_labels["com_drift"].text, "0,000 m")
	assert_eq(hud.system_labels["momentum_drift"].text, "0 %")
	assert_eq(hud.system_labels["energy_drift"].text, "0,0000 %")
	assert_eq(canvas.trail.size(), 1)
	assert_gt(canvas.camera.pixels_per_meter, 0.0)


func test_predicted_orbit_follows_earth_in_barycenter_view_and_origin_in_earth_view() -> void:
	var simulation := host.simulation
	var earth := simulation.bodies[0]
	var expected_radius := 18_371_000.0
	var barycenter := ReferenceFrames.barycenter(simulation.bodies).position
	var expected_center_in_system_view := earth.position.sub(barycenter)

	var system_points := canvas.predicted_orbit_points()
	assert_eq(system_points.size(), 161)
	for point_index in range(0, system_points.size(), 8):
		assert_almost_eq(
			system_points[point_index].distance_to(expected_center_in_system_view),
			expected_radius,
			expected_radius * 1e-8
		)

	_push_action("sim_cycle_frame")
	assert_eq(canvas.current_frame(), "earth")
	var earth_points := canvas.predicted_orbit_points()
	assert_eq(earth_points.size(), 161)
	for point_index in range(0, earth_points.size(), 8):
		assert_almost_eq(earth_points[point_index].length(), expected_radius, expected_radius * 1e-8)


func test_hud_rail_fits_720p_and_orbit_panel_handles_radial_failure() -> void:
	assert_lte(hud._rail.get_combined_minimum_size().y, 720.0,
		"the telemetry rail must fit a 1280x720 window without overflowing")
	assert_eq(hud.orbit_labels.size(), 6)

	var radial_result := OrbitalElementsResult.failure(
		OrbitalElementsResult.Status.RADIAL, "radial_orbit", "zero angular momentum"
	)
	hud.update_orbit_summary(radial_result)
	assert_eq(hud.orbit_labels["classification"].text, "Radyal")
	for key in ["apoapsis", "periapsis", "period", "eccentricity", "semi_major_axis"]:
		assert_eq(hud.orbit_labels[key].text, "—", "radial orbits must not show stale values")

	var invalid_result := OrbitalElementsResult.failure(
		OrbitalElementsResult.Status.INVALID, "invalid_mu", "bad mu"
	)
	hud.update_orbit_summary(invalid_result)
	assert_eq(hud.orbit_labels["classification"].text, "Geçersiz")


func test_frame_action_cycles_barycenter_earth_moon_and_updates_camera() -> void:
	var barycenter_ppm := canvas.camera.pixels_per_meter

	_push_action("sim_cycle_frame")
	assert_eq(canvas.current_frame(), "earth")
	assert_eq(canvas.frame_label(), "Dünya merkezli")
	assert_true(hud.frame_info_label.text.contains("Dünya merkezli"), hud.frame_info_label.text)
	var earth_ppm := canvas.camera.pixels_per_meter
	assert_gt(earth_ppm, barycenter_ppm * 5.0)

	_push_action("sim_cycle_frame")
	assert_eq(canvas.current_frame(), "moon")
	assert_eq(canvas.frame_label(), "Ay merkezli")
	assert_true(hud.frame_info_label.text.contains("Ay merkezli"), hud.frame_info_label.text)
	assert_gt(canvas.camera.pixels_per_meter, barycenter_ppm)

	_push_action("sim_cycle_frame")
	assert_eq(canvas.current_frame(), "barycenter")
	assert_eq(canvas.frame_label(), "Kütle merkezi")
	assert_almost_eq(canvas.camera.pixels_per_meter, barycenter_ppm, 1e-18)
	assert_eq(canvas.trail.size(), 1)


func test_advancing_updates_telemetry_system_diagnostics_and_all_trails() -> void:
	host.set_warp_index(2)  # 100x
	host.advance_real_time(0.1)
	assert_eq(host.simulation.step_count, 10)
	assert_eq(hud.telemetry_labels["mission_time"].text, "T+ 00:00:10")

	host.advance_real_time(0.25)
	assert_eq(host.simulation.step_count, 35)
	assert_eq(hud.telemetry_labels["mission_time"].text, "T+ 00:00:35")
	assert_eq(canvas.trail.size(), 2)
	assert_eq(canvas.body_trail_point_count("earth"), 2)
	assert_eq(canvas.body_trail_point_count("moon"), 2)

	var simulation := host.simulation
	assert_eq(
		hud.system_labels["com_drift"].text,
		TelemetryFormat.format_compact_distance(simulation.center_of_mass_drift_m())
	)
	assert_eq(
		hud.system_labels["momentum_drift"].text,
		"%s %%" % TelemetryFormat.format_scientific(simulation.linear_momentum_relative_error() * 100.0)
	)
	assert_eq(
		hud.system_labels["energy_drift"].text,
		TelemetryFormat.format_signed_percent(simulation.relative_energy_drift() * 100.0, 4)
	)


func test_reset_returns_to_the_scenario_default_frame() -> void:
	_push_action("sim_cycle_frame")
	_push_action("sim_cycle_frame")
	assert_eq(canvas.current_frame(), "moon")

	_push_action("sim_reset")

	assert_eq(canvas.current_frame(), "barycenter")
	assert_true(hud.frame_info_label.text.contains("Kütle merkezi"), hud.frame_info_label.text)
	assert_eq(host.simulation.step_count, 0)
	assert_eq(canvas.trail.size(), 1)


func test_fit_action_in_earth_frame_restores_that_frames_fitted_view() -> void:
	_push_action("sim_cycle_frame")
	var fitted_ppm := canvas.camera.pixels_per_meter
	var chart := canvas.chart_rect()
	canvas.camera.zoom_at(chart.position + chart.size * 0.5, 3.0)
	canvas.camera.pan_by_pixels(Vector2(60.0, -35.0))

	_push_action("camera_fit")

	assert_almost_eq(canvas.camera.pixels_per_meter, fitted_ppm, 1e-18)
	assert_true(canvas.camera.center_m.equals(Vec2d.zero()))
