extends GutTest

const ORBIT_RADIUS_M := 18_371_000.0
const FIT_HALF_EXTENT_PX := 280.0
const VIEW_CENTER_PX := Vector2(480.0, 332.0)

var camera: OrbitCamera


func before_each() -> void:
	camera = OrbitCamera.new()
	camera.configure(
		Vector2(1280.0, 720.0),
		VIEW_CENTER_PX,
		FIT_HALF_EXTENT_PX,
		Vec2d.zero(),
		ORBIT_RADIUS_M
	)


func test_configure_fits_the_content_radius_into_the_requested_extent() -> void:
	assert_almost_eq(camera.pixels_per_meter, FIT_HALF_EXTENT_PX / ORBIT_RADIUS_M, 1e-18)
	assert_true(camera.center_m.equals(Vec2d.zero()))
	assert_eq(camera.world_to_screen(Vec2d.zero()), VIEW_CENTER_PX)


func test_projection_puts_positive_y_up_and_round_trips() -> void:
	var point := Vec2d.new(4_250_000.0, 9_750_000.0)
	var screen := camera.world_to_screen(point)
	var round_trip := camera.screen_to_world(screen)

	assert_lt(screen.y, VIEW_CENTER_PX.y, "positive physical y must point up on screen")
	assert_gt(screen.x, VIEW_CENTER_PX.x)
	assert_lt(round_trip.distance_to(point), 25.0, "screen Vector2 precision costs at most metres at this scale")


func test_pan_by_pixels_moves_content_with_the_pointer() -> void:
	var point := Vec2d.new(1_000_000.0, 2_000_000.0)
	var before := camera.world_to_screen(point)

	camera.pan_by_pixels(Vector2(40.0, -25.0))
	var after := camera.world_to_screen(point)

	assert_almost_eq(after.x, before.x + 40.0, 1e-3)
	assert_almost_eq(after.y, before.y - 25.0, 1e-3)


func test_zoom_at_keeps_the_world_point_under_the_cursor_fixed() -> void:
	var cursor := Vector2(630.0, 240.0)
	var anchor_before := camera.screen_to_world(cursor)

	camera.zoom_at(cursor, 2.0)
	var anchor_after := camera.screen_to_world(cursor)

	assert_almost_eq(camera.pixels_per_meter, 2.0 * camera.fit_pixels_per_meter, 1e-18)
	assert_lt(anchor_after.distance_to(anchor_before), 25.0)


func test_zoom_is_clamped_relative_to_fit_scale() -> void:
	camera.zoom_at(VIEW_CENTER_PX, 1.0e12)
	assert_almost_eq(camera.pixels_per_meter, camera.fit_pixels_per_meter * OrbitCamera.MAX_ZOOM_FACTOR, 1e-18)

	camera.zoom_at(VIEW_CENTER_PX, 1.0e-12)
	assert_almost_eq(camera.pixels_per_meter, camera.fit_pixels_per_meter * OrbitCamera.MIN_ZOOM_FACTOR, 1e-18)


func test_non_positive_zoom_factor_is_ignored() -> void:
	var ppm_before := camera.pixels_per_meter
	var center_before := camera.center_m

	camera.zoom_at(Vector2(600.0, 300.0), 0.0)
	camera.zoom_at(Vector2(600.0, 300.0), -3.0)

	assert_almost_eq(camera.pixels_per_meter, ppm_before, 1e-18)
	assert_true(camera.center_m.equals(center_before))


func test_fit_view_restores_center_and_scale() -> void:
	camera.pan_by_pixels(Vector2(120.0, 80.0))
	camera.zoom_at(Vector2(300.0, 260.0), 5.0)

	camera.fit_view()

	assert_almost_eq(camera.pixels_per_meter, camera.fit_pixels_per_meter, 1e-18)
	assert_true(camera.center_m.equals(Vec2d.zero()))


func test_projection_round_trip_holds_at_extreme_physical_scales() -> void:
	camera.zoom_at(VIEW_CENTER_PX, OrbitCamera.MAX_ZOOM_FACTOR / 4.0)
	var close_point := Vec2d.new(6_371_000.0, 160_000.0)
	var close_round_trip := camera.screen_to_world(camera.world_to_screen(close_point))
	assert_lt(close_round_trip.distance_to(close_point), 5.0)

	camera.fit_view()
	camera.zoom_at(VIEW_CENTER_PX, OrbitCamera.MIN_ZOOM_FACTOR / 4.0)
	var far_point := Vec2d.new(1.0e9, -4.0e8)
	var far_round_trip := camera.screen_to_world(camera.world_to_screen(far_point))
	assert_lt(far_round_trip.distance_to(far_point), 2.0e5, "sub-pixel rounding at 10^9 m is acceptable")
