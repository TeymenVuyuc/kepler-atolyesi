class_name Vec2d
extends RefCounted
## Immutable-style two-dimensional vector backed by GDScript 64-bit floats.
##
## Godot's built-in Vector2 uses 32-bit components in standard builds, which is
## not enough precision for metre-scale orbital mechanics. Physics code uses
## this type; rendering converts to Vector2 at the boundary.


var x: float
var y: float


func _init(px: float = 0.0, py: float = 0.0) -> void:
	x = px
	y = py


static func zero() -> Vec2d:
	return Vec2d.new(0.0, 0.0)


static func from_polar(radius: float, angle_rad: float) -> Vec2d:
	return Vec2d.new(radius * cos(angle_rad), radius * sin(angle_rad))


static func from_vector2(value: Vector2) -> Vec2d:
	return Vec2d.new(float(value.x), float(value.y))


func add(other: Vec2d) -> Vec2d:
	return Vec2d.new(x + other.x, y + other.y)


func sub(other: Vec2d) -> Vec2d:
	return Vec2d.new(x - other.x, y - other.y)


func scale(factor: float) -> Vec2d:
	return Vec2d.new(x * factor, y * factor)


func add_scaled(other: Vec2d, factor: float) -> Vec2d:
	return Vec2d.new(x + other.x * factor, y + other.y * factor)


func neg() -> Vec2d:
	return Vec2d.new(-x, -y)


func dot(other: Vec2d) -> float:
	return x * other.x + y * other.y


func length_squared() -> float:
	return x * x + y * y


func length() -> float:
	return sqrt(length_squared())


func normalized() -> Vec2d:
	var magnitude := length()
	if magnitude == 0.0:
		return Vec2d.zero()
	return scale(1.0 / magnitude)


func distance_to(other: Vec2d) -> float:
	return sub(other).length()


func angle() -> float:
	return atan2(y, x)


func rotated(angle_rad: float) -> Vec2d:
	var c := cos(angle_rad)
	var s := sin(angle_rad)
	return Vec2d.new(x * c - y * s, x * s + y * c)


func is_zero_approx() -> bool:
	return is_equal_approx(x, 0.0) and is_equal_approx(y, 0.0)


func equals(other: Vec2d) -> bool:
	return x == other.x and y == other.y


func to_vector2() -> Vector2:
	return Vector2(x, y)


func _to_string() -> String:
	return "Vec2d(%.6f, %.6f)" % [x, y]
