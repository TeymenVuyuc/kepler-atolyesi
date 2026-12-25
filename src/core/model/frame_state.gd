class_name FrameState
extends RefCounted
## Position and velocity of a point expressed in one reference frame.

var position: Vec2d
var velocity: Vec2d


func _init(p_position: Vec2d = null, p_velocity: Vec2d = null) -> void:
	position = p_position if p_position != null else Vec2d.zero()
	velocity = p_velocity if p_velocity != null else Vec2d.zero()


func equals(other: FrameState) -> bool:
	return position.equals(other.position) and velocity.equals(other.velocity)
