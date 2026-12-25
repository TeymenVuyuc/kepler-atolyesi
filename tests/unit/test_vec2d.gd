extends GutTest


func test_components_are_stored_as_double_precision_floats() -> void:
	var value := Vec2d.new(1.25, -2.5)

	assert_eq(value.x, 1.25)
	assert_eq(value.y, -2.5)


func test_addition_subtraction_and_negation() -> void:
	var a := Vec2d.new(3.0, 4.0)
	var b := Vec2d.new(-1.0, 2.0)

	var sum := a.add(b)
	var difference := a.sub(b)

	assert_almost_eq(sum.x, 2.0, 1e-12)
	assert_almost_eq(sum.y, 6.0, 1e-12)
	assert_almost_eq(difference.x, 4.0, 1e-12)
	assert_almost_eq(difference.y, 2.0, 1e-12)
	assert_almost_eq(a.neg().x, -3.0, 1e-12)
	assert_almost_eq(a.neg().y, -4.0, 1e-12)


func test_scaling_and_add_scaled_do_not_mutate_inputs() -> void:
	var base := Vec2d.new(2.0, -3.0)
	var delta := Vec2d.new(0.5, 1.5)

	var scaled := base.scale(4.0)
	var combined := base.add_scaled(delta, 2.0)

	assert_almost_eq(scaled.x, 8.0, 1e-12)
	assert_almost_eq(scaled.y, -12.0, 1e-12)
	assert_almost_eq(combined.x, 3.0, 1e-12)
	assert_almost_eq(combined.y, 0.0, 1e-12)
	assert_eq(base.x, 2.0, "scale must not mutate the receiver")
	assert_eq(delta.y, 1.5, "add_scaled must not mutate the argument")


func test_dot_length_and_normalization() -> void:
	var value := Vec2d.new(3.0, 4.0)
	var direction := Vec2d.new(2.0, -1.0)

	assert_almost_eq(value.dot(direction), 2.0, 1e-12)
	assert_almost_eq(value.length_squared(), 25.0, 1e-12)
	assert_almost_eq(value.length(), 5.0, 1e-12)
	assert_almost_eq(value.normalized().length(), 1.0, 1e-12)
	assert_almost_eq(value.normalized().x, 0.6, 1e-12)
	assert_almost_eq(value.normalized().y, 0.8, 1e-12)


func test_normalizing_zero_vector_is_safe() -> void:
	var zero := Vec2d.zero()
	var normalized := zero.normalized()

	assert_true(zero.is_zero_approx())
	assert_almost_eq(normalized.x, 0.0, 1e-12)
	assert_almost_eq(normalized.y, 0.0, 1e-12)
	assert_false(is_nan(normalized.x))
	assert_false(is_nan(normalized.y))


func test_distance_angle_and_rotation() -> void:
	var east := Vec2d.new(1.0, 0.0)
	var east_rotated := east.rotated(PI / 2.0)
	var point := Vec2d.new(1.0, 1.0)

	assert_almost_eq(east.distance_to(point), 1.0, 1e-12)
	assert_almost_eq(east.angle(), 0.0, 1e-12)
	assert_almost_eq(east_rotated.x, 0.0, 1e-12)
	assert_almost_eq(east_rotated.y, 1.0, 1e-12)


func test_polar_constructor_and_conversion_helpers() -> void:
	var up := Vec2d.from_polar(2.0, PI / 2.0)
	var round_trip := Vec2d.from_vector2(Vector2(4.0, -5.0))

	assert_almost_eq(up.x, 0.0, 1e-12)
	assert_almost_eq(up.y, 2.0, 1e-12)
	assert_eq(round_trip.x, 4.0)
	assert_eq(round_trip.y, -5.0)
	assert_eq(round_trip.to_vector2(), Vector2(4.0, -5.0))


func test_exact_equality_checks_both_components() -> void:
	var value := Vec2d.new(1.5, -0.0)

	assert_true(value.equals(Vec2d.new(1.5, 0.0)))
	assert_false(value.equals(Vec2d.new(1.5, 0.1)))
