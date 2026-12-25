class_name CelestialBodyState
extends RefCounted
## Runtime state of a gravitating body. Coordinates are in metres (inertial frame).

var id: String
var display_name: String
var mass_kg: float
var radius_m: float
var position: Vec2d
var velocity: Vec2d
var acceleration: Vec2d
var is_fixed: bool


func _init(
	p_id: String = "",
	p_display_name: String = "",
	p_mass_kg: float = 0.0,
	p_radius_m: float = 0.0,
	p_position: Vec2d = null,
	p_velocity: Vec2d = null,
	p_is_fixed: bool = true,
	p_acceleration: Vec2d = null
) -> void:
	id = p_id
	display_name = p_display_name
	mass_kg = p_mass_kg
	radius_m = p_radius_m
	position = p_position if p_position != null else Vec2d.zero()
	velocity = p_velocity if p_velocity != null else Vec2d.zero()
	acceleration = p_acceleration if p_acceleration != null else Vec2d.zero()
	is_fixed = p_is_fixed


func standard_gravitational_parameter() -> float:
	return PhysicalConstants.G * mass_kg


func clone() -> CelestialBodyState:
	return CelestialBodyState.new(
		id, display_name, mass_kg, radius_m, position, velocity, is_fixed, acceleration
	)
