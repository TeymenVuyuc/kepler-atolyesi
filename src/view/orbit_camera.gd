class_name OrbitCamera
extends RefCounted
## Two-dimensional map camera with a double-precision world centre in metres.
##
## Godot's Camera2D transforms are single precision and awkward at planetary
## scales. This class keeps the camera centre in Vec2d and projects world
## points to screen pixels explicitly. Physical +Y is up, screen +Y is down.

const MIN_ZOOM_FACTOR := 0.25
const MAX_ZOOM_FACTOR := 150.0

var center_m: Vec2d = Vec2d.zero()
var pixels_per_meter: float = 1.0
var viewport_size: Vector2 = Vector2(1280.0, 720.0)
var view_center_px: Vector2 = Vector2(640.0, 360.0)
var fit_center_m: Vec2d = Vec2d.zero()
var fit_content_radius_m: float = 1.0
var fit_pixels_per_meter: float = 1.0


func configure(
	p_viewport_size: Vector2,
	p_view_center_px: Vector2,
	p_fit_half_extent_px: float,
	p_content_center_m: Vec2d,
	p_content_radius_m: float
) -> void:
	viewport_size = p_viewport_size
	view_center_px = p_view_center_px
	fit_center_m = p_content_center_m
	fit_content_radius_m = maxf(p_content_radius_m, 1e-6)
	fit_pixels_per_meter = maxf(p_fit_half_extent_px, 1.0) / fit_content_radius_m
	fit_view()


func fit_view() -> void:
	center_m = fit_center_m
	pixels_per_meter = fit_pixels_per_meter


func world_to_screen(world_position: Vec2d) -> Vector2:
	return Vector2(
		view_center_px.x + (world_position.x - center_m.x) * pixels_per_meter,
		view_center_px.y - (world_position.y - center_m.y) * pixels_per_meter
	)


func screen_to_world(screen_position: Vector2) -> Vec2d:
	return Vec2d.new(
		center_m.x + (screen_position.x - view_center_px.x) / pixels_per_meter,
		center_m.y - (screen_position.y - view_center_px.y) / pixels_per_meter
	)


func pan_by_pixels(delta_px: Vector2) -> void:
	center_m = Vec2d.new(
		center_m.x - delta_px.x / pixels_per_meter,
		center_m.y + delta_px.y / pixels_per_meter
	)


func zoom_at(anchor_screen_px: Vector2, factor: float) -> void:
	if factor <= 0.0:
		return
	var anchor_world := screen_to_world(anchor_screen_px)
	pixels_per_meter = clampf(
		pixels_per_meter * factor,
		fit_pixels_per_meter * MIN_ZOOM_FACTOR,
		fit_pixels_per_meter * MAX_ZOOM_FACTOR
	)
	var offset_px := anchor_screen_px - view_center_px
	center_m = Vec2d.new(
		anchor_world.x - offset_px.x / pixels_per_meter,
		anchor_world.y + offset_px.y / pixels_per_meter
	)
