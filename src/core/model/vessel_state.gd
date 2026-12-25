class_name VesselState
extends RefCounted
## Runtime state of a spacecraft treated as a point mass in Phase 1.

var id: String
var display_name: String
var position: Vec2d
var velocity: Vec2d
var acceleration: Vec2d
var primary_body_id: String


func _init(
	p_id: String = "",
	p_display_name: String = "",
	p_position: Vec2d = null,
	p_velocity: Vec2d = null,
	p_acceleration: Vec2d = null,
	p_primary_body_id: String = ""
) -> void:
	id = p_id
	display_name = p_display_name
	position = p_position if p_position != null else Vec2d.zero()
	velocity = p_velocity if p_velocity != null else Vec2d.zero()
	acceleration = p_acceleration if p_acceleration != null else Vec2d.zero()
	primary_body_id = p_primary_body_id


func speed() -> float:
	return velocity.length()


func altitude_above(body: CelestialBodyState) -> float:
	return position.distance_to(body.position) - body.radius_m
