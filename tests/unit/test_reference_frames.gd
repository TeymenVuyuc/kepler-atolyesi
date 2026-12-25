extends GutTest

const MASS_EARTH := 5.9722e24
const MASS_MOON := 7.342e22


func _body(
	id: String,
	mass_kg: float,
	position: Vec2d,
	velocity: Vec2d,
	is_fixed: bool = false
) -> CelestialBodyState:
	return CelestialBodyState.new(id, id, mass_kg, 1.0, position, velocity, is_fixed)


func test_body_centered_transform_and_inverse_round_trip() -> void:
	var body := _body("earth", MASS_EARTH, Vec2d.new(10.0, -5.0), Vec2d.new(-3.0, 2.0))
	var inertial := FrameState.new(Vec2d.new(25.0, 7.0), Vec2d.new(4.0, 9.0))

	var relative := ReferenceFrames.to_body_centered(inertial, body)
	var restored := ReferenceFrames.from_body_centered(relative, body)

	assert_true(relative.position.equals(Vec2d.new(15.0, 12.0)))
	assert_true(relative.velocity.equals(Vec2d.new(7.0, 7.0)))
	assert_true(restored.position.equals(inertial.position))
	assert_true(restored.velocity.equals(inertial.velocity))


func test_barycenter_is_mass_weighted_for_position_and_velocity() -> void:
	var bodies: Array[CelestialBodyState] = [
		_body("heavy", 2.0, Vec2d.new(0.0, 0.0), Vec2d.new(0.0, 0.0)),
		_body("light", 1.0, Vec2d.new(6.0, 0.0), Vec2d.new(0.0, 3.0)),
	]

	var barycenter := ReferenceFrames.barycenter(bodies)

	assert_true(barycenter.position.equals(Vec2d.new(2.0, 0.0)))
	assert_true(barycenter.velocity.equals(Vec2d.new(0.0, 1.0)))


func test_barycentric_transform_round_trips() -> void:
	var bodies: Array[CelestialBodyState] = [
		_body("a", 2.0, Vec2d.new(0.0, 0.0), Vec2d.new(0.0, 0.0)),
		_body("b", 1.0, Vec2d.new(6.0, 0.0), Vec2d.new(0.0, 3.0)),
	]
	var inertial := FrameState.new(Vec2d.new(5.0, 4.0), Vec2d.new(1.0, 1.0))

	var barycentric := ReferenceFrames.to_barycentric(inertial, bodies)
	var restored := ReferenceFrames.from_barycentric(barycentric, bodies)

	assert_true(barycentric.position.equals(Vec2d.new(3.0, 4.0)))
	assert_true(barycentric.velocity.equals(Vec2d.new(1.0, 0.0)))
	assert_true(restored.position.equals(inertial.position))
	assert_true(restored.velocity.equals(inertial.velocity))


func test_earth_moon_barycenter_lies_inside_earth_and_is_much_closer_to_it() -> void:
	var distance := 384_400_000.0
	var total_mass := MASS_EARTH + MASS_MOON
	var earth_x := -distance * MASS_MOON / total_mass
	var moon_x := distance * MASS_EARTH / total_mass
	var bodies: Array[CelestialBodyState] = [
		_body("earth", MASS_EARTH, Vec2d.new(earth_x, 0.0), Vec2d.zero()),
		_body("moon", MASS_MOON, Vec2d.new(moon_x, 0.0), Vec2d.zero()),
	]

	var barycenter := ReferenceFrames.barycenter(bodies)

	assert_almost_eq(barycenter.position.x, 0.0, 1e-6)
	assert_almost_eq(barycenter.position.y, 0.0, 1e-6)
	assert_lt(barycenter.position.sub(bodies[0].position).length(), 6_371_000.0,
		"Earth-Moon barycenter must lie inside Earth")
	assert_lt(barycenter.position.sub(bodies[0].position).length(),
		barycenter.position.sub(bodies[1].position).length() / 50.0)


func test_empty_body_list_returns_zero_barycenter_without_nan() -> void:
	var bodies: Array[CelestialBodyState] = []
	var barycenter := ReferenceFrames.barycenter(bodies)

	assert_true(barycenter.position.is_zero_approx())
	assert_true(barycenter.velocity.is_zero_approx())
