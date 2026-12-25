extends GutTest


func _body(
	id: String,
	mass_kg: float,
	position: Vec2d,
	velocity: Vec2d = null,
	is_fixed: bool = false
) -> CelestialBodyState:
	return CelestialBodyState.new(id, id, mass_kg, 1.0, position, velocity, is_fixed)


func _direct_acceleration(index: int, bodies: Array[CelestialBodyState]) -> Vec2d:
	var total := Vec2d.zero()
	for other_index in range(bodies.size()):
		if other_index == index:
			continue
		var delta := bodies[other_index].position.sub(bodies[index].position)
		var r2 := delta.length_squared()
		if r2 < 1.0:
			continue
		total = total.add(delta.scale(PhysicalConstants.G * bodies[other_index].mass_kg / (r2 * sqrt(r2))))
	return total


func test_unequal_masses_get_equal_and_opposite_forces() -> void:
	var gravity := GravityField.new()
	var bodies: Array[CelestialBodyState] = [
		_body("light", 2.0e20, Vec2d.zero()),
		_body("heavy", 5.0e20, Vec2d.new(100_000.0, 0.0)),
	]

	var accelerations := gravity.accelerations_for_bodies(bodies)
	var force_on_light := accelerations[0].scale(bodies[0].mass_kg)
	var force_on_heavy := accelerations[1].scale(bodies[1].mass_kg)

	assert_almost_eq(accelerations[0].x, PhysicalConstants.G * bodies[1].mass_kg / (100_000.0 * 100_000.0), 1e-18)
	assert_lt(accelerations[1].x, 0.0)
	assert_almost_eq(force_on_light.x + force_on_heavy.x, 0.0, 1e-3)
	assert_almost_eq(force_on_light.y + force_on_heavy.y, 0.0, 1e-9)
	assert_almost_eq(accelerations[0].length() / accelerations[1].length(), 2.5, 1e-12)


func test_fixed_body_gets_no_acceleration_but_still_pulls_dynamic_body() -> void:
	var gravity := GravityField.new()
	var bodies: Array[CelestialBodyState] = [
		_body("anchor", 5.0e20, Vec2d.zero(), null, true),
		_body("probe", 2.0e20, Vec2d.new(100_000.0, 0.0), null, false),
	]

	var accelerations := gravity.accelerations_for_bodies(bodies)

	assert_true(accelerations[0].is_zero_approx())
	assert_almost_eq(accelerations[1].x, -PhysicalConstants.G * 5.0e20 / (100_000.0 * 100_000.0), 1e-18)
	assert_almost_eq(accelerations[1].y, 0.0, 1e-18)


func test_three_body_accelerations_match_direct_pairwise_sum() -> void:
	var gravity := GravityField.new()
	var bodies: Array[CelestialBodyState] = [
		_body("a", 1.0e20, Vec2d.new(0.0, 0.0)),
		_body("b", 2.0e20, Vec2d.new(300_000.0, 0.0)),
		_body("c", 3.0e20, Vec2d.new(0.0, 400_000.0)),
	]

	var accelerations := gravity.accelerations_for_bodies(bodies)

	for index in range(bodies.size()):
		var expected := _direct_acceleration(index, bodies)
		assert_almost_eq(accelerations[index].x, expected.x, expected.length() * 1e-12)
		assert_almost_eq(accelerations[index].y, expected.y, expected.length() * 1e-12)


func test_sum_of_mass_times_acceleration_is_zero_for_dynamic_bodies() -> void:
	var gravity := GravityField.new()
	var bodies: Array[CelestialBodyState] = [
		_body("a", 1.0e20, Vec2d.new(0.0, 0.0)),
		_body("b", 2.0e20, Vec2d.new(300_000.0, 0.0)),
		_body("c", 3.0e20, Vec2d.new(0.0, 400_000.0)),
	]

	var accelerations := gravity.accelerations_for_bodies(bodies)
	var total_force := Vec2d.zero()
	var force_scale := 0.0
	for index in range(bodies.size()):
		var force := accelerations[index].scale(bodies[index].mass_kg)
		total_force = total_force.add(force)
		force_scale += force.length()

	assert_lt(total_force.length(), force_scale * 1e-12,
		"Newton's third law: residual force must be at floating-point round-off level")


func test_coincident_bodies_are_skipped_without_nan() -> void:
	var gravity := GravityField.new()
	var bodies: Array[CelestialBodyState] = [
		_body("a", 1.0e20, Vec2d.zero()),
		_body("b", 2.0e20, Vec2d.zero()),
		_body("c", 3.0e20, Vec2d.new(200_000.0, 0.0)),
	]

	var accelerations := gravity.accelerations_for_bodies(bodies)

	for acceleration in accelerations:
		assert_false(is_nan(acceleration.x))
		assert_false(is_nan(acceleration.y))
	assert_gt(accelerations[0].x, 0.0, "the non-coincident body still attracts body a")
	assert_gt(accelerations[1].x, 0.0, "the non-coincident body still attracts body b")


func test_pairwise_potential_energy_counts_every_pair_exactly_once() -> void:
	var gravity := GravityField.new()
	var bodies: Array[CelestialBodyState] = [
		_body("a", 1.0e20, Vec2d.new(0.0, 0.0)),
		_body("b", 2.0e20, Vec2d.new(300_000.0, 0.0)),
		_body("c", 3.0e20, Vec2d.new(0.0, 400_000.0)),
	]
	var expected := 0.0
	for i in range(bodies.size()):
		for j in range(i + 1, bodies.size()):
			expected -= (
				PhysicalConstants.G * bodies[i].mass_kg * bodies[j].mass_kg
				/ bodies[i].position.distance_to(bodies[j].position)
			)

	assert_almost_eq(gravity.pairwise_potential_energy_j(bodies), expected, absf(expected) * 1e-12)
	assert_lt(gravity.pairwise_potential_energy_j(bodies), 0.0)


func test_earth_moon_pair_potential_matches_analytic_value() -> void:
	var gravity := GravityField.new()
	var bodies: Array[CelestialBodyState] = [
		_body("earth", 5.9722e24, Vec2d.zero()),
		_body("moon", 7.342e22, Vec2d.new(384_400_000.0, 0.0)),
	]
	var expected := -PhysicalConstants.G * 5.9722e24 * 7.342e22 / 384_400_000.0

	assert_almost_eq(gravity.pairwise_potential_energy_j(bodies), expected, absf(expected) * 1e-12)
