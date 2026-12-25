extends GutTest

const EARTH_MASS_KG := 5.9722e24
const EARTH_RADIUS_M := 6.371e6

var gravity: GravityField


func before_each() -> void:
	gravity = GravityField.new()


func _make_body(mass_kg: float, position: Vec2d = null) -> CelestialBodyState:
	var pos := Vec2d.zero() if position == null else position
	return CelestialBodyState.new("body", "Test Body", mass_kg, EARTH_RADIUS_M, pos, Vec2d.zero(), true)


func test_surface_gravity_of_earth_is_about_9_point_82() -> void:
	var bodies: Array[CelestialBodyState] = [_make_body(EARTH_MASS_KG)]

	var acceleration := gravity.acceleration_at(Vec2d.new(EARTH_RADIUS_M, 0.0), bodies)

	assert_almost_eq(acceleration.length(), 9.82, 0.01)
	assert_lt(acceleration.x, 0.0, "gravity must pull toward the body")
	assert_almost_eq(acceleration.y, 0.0, 1e-9)


func test_gravity_follows_the_inverse_square_law() -> void:
	var bodies: Array[CelestialBodyState] = [_make_body(EARTH_MASS_KG)]
	var surface := gravity.acceleration_at(Vec2d.new(EARTH_RADIUS_M, 0.0), bodies)
	var twice_as_far := gravity.acceleration_at(Vec2d.new(2.0 * EARTH_RADIUS_M, 0.0), bodies)

	assert_almost_eq(twice_as_far.length(), surface.length() / 4.0, 1e-9)


func test_superposition_adds_contributions_from_every_body() -> void:
	var bodies: Array[CelestialBodyState] = [
		_make_body(EARTH_MASS_KG, Vec2d.new(-EARTH_RADIUS_M, 0.0)),
		_make_body(EARTH_MASS_KG, Vec2d.new(EARTH_RADIUS_M, 0.0)),
	]
	var single: Array[CelestialBodyState] = [_make_body(EARTH_MASS_KG, Vec2d.new(EARTH_RADIUS_M, 0.0))]
	var origin := Vec2d.zero()

	var balanced := gravity.acceleration_at(origin, bodies)
	var half := gravity.acceleration_at(origin, single)

	assert_almost_eq(balanced.length(), 0.0, 1e-9)
	assert_almost_eq(half.length(), 9.82, 0.01, "a single nearby body pulls toward itself")
	assert_gt(half.x, 0.0, "the body at +x pulls the origin toward +x")


func test_coincident_body_is_skipped_without_nan() -> void:
	var bodies: Array[CelestialBodyState] = [
		_make_body(EARTH_MASS_KG, Vec2d.zero()),
		_make_body(EARTH_MASS_KG, Vec2d.new(EARTH_RADIUS_M * 2.0, 0.0)),
	]

	var acceleration := gravity.acceleration_at(Vec2d.zero(), bodies)

	assert_false(is_nan(acceleration.x))
	assert_false(is_nan(acceleration.y))
	assert_gt(acceleration.x, 0.0, "the non-coincident body at +2R still contributes")
	assert_almost_eq(acceleration.length(), 9.82 / 4.0, 0.01)


func test_specific_potential_is_negative_and_matches_mu_over_r() -> void:
	var bodies: Array[CelestialBodyState] = [_make_body(EARTH_MASS_KG)]
	var distance := EARTH_RADIUS_M
	var expected := -PhysicalConstants.G * EARTH_MASS_KG / distance

	var potential := gravity.specific_potential_at(Vec2d.new(distance, 0.0), bodies)

	assert_almost_eq(potential, expected, 1e-3)
	assert_lt(potential, 0.0)


func test_empty_body_list_produces_no_acceleration_or_potential() -> void:
	var bodies: Array[CelestialBodyState] = []

	assert_true(gravity.acceleration_at(Vec2d.new(10.0, 20.0), bodies).is_zero_approx())
	assert_almost_eq(gravity.specific_potential_at(Vec2d.new(10.0, 20.0), bodies), 0.0, 1e-12)


func test_physical_constants_expose_si_reference_values() -> void:
	assert_almost_eq(PhysicalConstants.G, 6.67430e-11, 1e-22)
	assert_almost_eq(PhysicalConstants.STANDARD_GRAVITY, 9.80665, 1e-12)
	assert_almost_eq(PhysicalConstants.ASTRONOMICAL_UNIT_M, 1.495978707e11, 1.0)
