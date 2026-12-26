extends GutTest

const MU_EARTH := PhysicalConstants.G * 5.9722e24
const ROUND_TRIP_TOLERANCE := 1e-9
const KEPLER_RELATION_TOLERANCE := 1e-9


func _solve_kepler_state(
	semi_major_axis_m: float,
	eccentricity: float,
	argument_of_periapsis_rad: float,
	true_anomaly_rad: float,
	mu: float = MU_EARTH,
	retrograde: bool = false
) -> FrameState:
	## Independent test generator: p, r(nu), perifocal velocity components,
	## rotated into inertial axes. Deliberately does not call production code.
	var p := semi_major_axis_m * (1.0 - eccentricity * eccentricity)
	var r := p / (1.0 + eccentricity * cos(true_anomaly_rad))
	var motion_sign := -1.0 if retrograde else 1.0
	var theta := argument_of_periapsis_rad + motion_sign * true_anomaly_rad
	var radial_hat := Vec2d.new(cos(theta), sin(theta))
	var along_motion := Vec2d.new(sin(theta), -cos(theta)) if retrograde else Vec2d.new(-sin(theta), cos(theta))
	var radial_speed := sqrt(mu / p) * eccentricity * sin(true_anomaly_rad)
	var tangential_speed := sqrt(mu / p) * (1.0 + eccentricity * cos(true_anomaly_rad))
	return FrameState.new(
		radial_hat.scale(r),
		radial_hat.scale(radial_speed).add(along_motion.scale(tangential_speed))
	)


func _assert_round_trip(result: OrbitalElementsResult, original: FrameState) -> void:
	assert_true(result.is_ok(), result.message)
	var restored := OrbitalMechanics.state_from_elements(result.elements)
	var position_error := restored.position.distance_to(original.position) / original.position.length()
	var velocity_error := restored.velocity.distance_to(original.velocity) / original.velocity.length()
	assert_lt(position_error, ROUND_TRIP_TOLERANCE, "relative position round-trip error")
	assert_lt(velocity_error, ROUND_TRIP_TOLERANCE, "relative velocity round-trip error")


func test_circular_prograde_orbit_elements_and_round_trip() -> void:
	var radius := 18_371_000.0
	var speed := sqrt(MU_EARTH / radius)
	var state := FrameState.new(Vec2d.new(radius, 0.0), Vec2d.new(0.0, speed))

	var result := OrbitalMechanics.elements_from_state(state.position, state.velocity, MU_EARTH)

	assert_true(result.is_ok(), result.message)
	var elements := result.elements
	assert_eq(elements.classification, OrbitalElements.Classification.CIRCULAR)
	assert_almost_eq(elements.eccentricity, 0.0, 1e-15)
	assert_almost_eq(elements.semi_major_axis_m, radius, radius * 1e-12)
	assert_almost_eq(elements.periapsis_radius_m, radius, radius * 1e-12)
	assert_almost_eq(elements.apoapsis_radius_m, radius, radius * 1e-12)
	assert_almost_eq(elements.argument_of_periapsis_rad, 0.0, 1e-15)
	assert_almost_eq(elements.true_anomaly_rad, 0.0, 1e-12)
	assert_almost_eq(elements.orbital_period_s, TAU * sqrt(radius * radius * radius / MU_EARTH), 1e-6)
	assert_almost_eq(elements.specific_energy_j_per_kg, -0.5 * speed * speed, 1e-6)
	assert_almost_eq(elements.specific_angular_momentum_m2_s, radius * speed, 1e-6)
	_assert_round_trip(result, state)


func test_elliptic_orbit_elements_satisfy_kepler_relations_and_round_trip() -> void:
	var semi_major := 25_000_000.0
	var eccentricity := 0.35
	var state := _solve_kepler_state(semi_major, eccentricity, 0.6, 1.1)

	var result := OrbitalMechanics.elements_from_state(state.position, state.velocity, MU_EARTH)

	assert_true(result.is_ok(), result.message)
	var elements := result.elements
	assert_eq(elements.classification, OrbitalElements.Classification.ELLIPTIC)
	assert_almost_eq(elements.semi_major_axis_m, semi_major, semi_major * 1e-12)
	assert_almost_eq(elements.eccentricity, eccentricity, 1e-12)
	assert_almost_eq(elements.apoapsis_radius_m, semi_major * (1.0 + eccentricity), semi_major * 1e-9)
	assert_almost_eq(elements.periapsis_radius_m, semi_major * (1.0 - eccentricity), semi_major * 1e-9)
	assert_almost_eq(elements.orbital_period_s, TAU * sqrt(pow(semi_major, 3.0) / MU_EARTH), elements.orbital_period_s * 1e-12)
	assert_almost_eq(elements.argument_of_periapsis_rad, 0.6, 1e-12)
	assert_almost_eq(elements.true_anomaly_rad, 1.1, 1e-12)
	assert_gt(elements.specific_angular_momentum_m2_s, 0.0)
	assert_almost_eq(
		OrbitalMechanics.vis_viva_speed(MU_EARTH, state.position.length(), elements.semi_major_axis_m),
		state.velocity.length(),
		state.velocity.length() * 1e-12
	)
	_assert_round_trip(result, state)


func test_retrograde_elliptic_orbit_round_trips_with_signed_angular_momentum() -> void:
	var state := _solve_kepler_state(30_000_000.0, 0.25, 0.4, 2.0, MU_EARTH, true)

	var result := OrbitalMechanics.elements_from_state(state.position, state.velocity, MU_EARTH)

	assert_true(result.is_ok(), result.message)
	assert_eq(result.elements.classification, OrbitalElements.Classification.ELLIPTIC)
	assert_lt(result.elements.specific_angular_momentum_m2_s, 0.0)
	assert_almost_eq(result.elements.argument_of_periapsis_rad, 0.4, 1e-12)
	assert_almost_eq(result.elements.true_anomaly_rad, 2.0, 1e-12)
	_assert_round_trip(result, state)


func test_hyperbolic_orbit_elements_and_round_trip() -> void:
	var periapsis := 12_000_000.0
	var eccentricity := 1.5
	var speed := sqrt(MU_EARTH * (1.0 + eccentricity) / periapsis)
	var state := FrameState.new(Vec2d.new(periapsis, 0.0), Vec2d.new(0.0, speed))

	var result := OrbitalMechanics.elements_from_state(state.position, state.velocity, MU_EARTH)

	assert_true(result.is_ok(), result.message)
	var elements := result.elements
	assert_eq(elements.classification, OrbitalElements.Classification.HYPERBOLIC)
	assert_gt(elements.specific_energy_j_per_kg, 0.0)
	assert_almost_eq(elements.eccentricity, eccentricity, 1e-12)
	assert_almost_eq(elements.semi_major_axis_m, -periapsis / (eccentricity - 1.0), periapsis * 1e-12)
	assert_almost_eq(elements.periapsis_radius_m, periapsis, periapsis * 1e-12)
	assert_true(is_inf(elements.apoapsis_radius_m))
	assert_true(is_inf(elements.orbital_period_s))
	assert_false(elements.is_bound())
	assert_almost_eq(
		OrbitalMechanics.vis_viva_speed(MU_EARTH, elements.radius_m, elements.semi_major_axis_m),
		speed,
		speed * 1e-12
	)
	_assert_round_trip(result, state)


func test_parabolic_orbit_has_infinite_apoapsis_and_period() -> void:
	var periapsis := 12_000_000.0
	var speed := sqrt(2.0 * MU_EARTH / periapsis)
	var state := FrameState.new(Vec2d.new(periapsis, 0.0), Vec2d.new(0.0, speed))

	var result := OrbitalMechanics.elements_from_state(state.position, state.velocity, MU_EARTH)

	assert_true(result.is_ok(), result.message)
	var elements := result.elements
	assert_eq(elements.classification, OrbitalElements.Classification.PARABOLIC)
	assert_almost_eq(elements.eccentricity, 1.0, 1e-9)
	assert_almost_eq(elements.specific_energy_j_per_kg, 0.0, 1e-3)
	assert_almost_eq(elements.periapsis_radius_m, periapsis, periapsis * 1e-9)
	assert_true(is_inf(elements.semi_major_axis_m))
	assert_true(is_inf(elements.apoapsis_radius_m))
	assert_true(is_inf(elements.orbital_period_s))
	assert_almost_eq(
		OrbitalMechanics.vis_viva_speed(MU_EARTH, elements.radius_m, elements.semi_major_axis_m),
		speed,
		speed * 1e-12
	)
	_assert_round_trip(result, state)


func test_radial_orbit_returns_explicit_error_without_nan() -> void:
	var state := FrameState.new(Vec2d.new(12_000_000.0, 0.0), Vec2d.new(-2_500.0, 0.0))

	var result := OrbitalMechanics.elements_from_state(state.position, state.velocity, MU_EARTH)

	assert_eq(result.status, OrbitalElementsResult.Status.RADIAL)
	assert_false(result.is_ok())
	assert_eq(result.error_code, "radial_orbit")
	assert_false(result.message.is_empty())
	assert_null(result.elements)


func test_degenerate_and_non_finite_inputs_return_explicit_error_codes() -> void:
	var valid_state := FrameState.new(Vec2d.new(12_000_000.0, 0.0), Vec2d.new(0.0, 4_000.0))

	var zero_radius := OrbitalMechanics.elements_from_state(Vec2d.zero(), valid_state.velocity, MU_EARTH)
	assert_eq(zero_radius.status, OrbitalElementsResult.Status.INVALID)
	assert_eq(zero_radius.error_code, "invalid_radius")
	assert_false(zero_radius.is_ok())

	var zero_mu := OrbitalMechanics.elements_from_state(valid_state.position, valid_state.velocity, 0.0)
	assert_eq(zero_mu.error_code, "invalid_mu")
	var negative_mu := OrbitalMechanics.elements_from_state(valid_state.position, valid_state.velocity, -1.0)
	assert_eq(negative_mu.error_code, "invalid_mu")

	var nan_position := OrbitalMechanics.elements_from_state(
		Vec2d.new(NAN, 1.0), valid_state.velocity, MU_EARTH
	)
	assert_eq(nan_position.status, OrbitalElementsResult.Status.INVALID)
	assert_eq(nan_position.error_code, "non_finite_state")
	assert_false(nan_position.message.is_empty())

	var infinite_velocity := OrbitalMechanics.elements_from_state(
		valid_state.position, Vec2d.new(0.0, INF), MU_EARTH
	)
	assert_eq(infinite_velocity.error_code, "non_finite_state")


func test_vis_viva_speed_matches_state_speed_for_every_conic_class() -> void:
	var circular_state := FrameState.new(Vec2d.new(20_000_000.0, 0.0), Vec2d.new(0.0, sqrt(MU_EARTH / 20_000_000.0)))
	var elliptic_state := _solve_kepler_state(25_000_000.0, 0.35, 0.6, 1.1)
	var hyperbolic_periapsis := 12_000_000.0
	var hyperbolic_state := FrameState.new(
		Vec2d.new(hyperbolic_periapsis, 0.0),
		Vec2d.new(0.0, sqrt(MU_EARTH * 2.5 / hyperbolic_periapsis))
	)
	var parabolic_state := FrameState.new(
		Vec2d.new(hyperbolic_periapsis, 0.0),
		Vec2d.new(0.0, sqrt(2.0 * MU_EARTH / hyperbolic_periapsis))
	)

	for state in [circular_state, elliptic_state, hyperbolic_state, parabolic_state]:
		var result := OrbitalMechanics.elements_from_state(state.position, state.velocity, MU_EARTH)
		assert_true(result.is_ok(), result.message)
		var vis_viva := OrbitalMechanics.vis_viva_speed(
			MU_EARTH, state.position.length(), result.elements.semi_major_axis_m
		)
		assert_almost_eq(vis_viva, state.velocity.length(), state.velocity.length() * 1e-12)

	assert_true(is_nan(OrbitalMechanics.vis_viva_speed(0.0, 1.0e7, 1.0e7)))
	assert_true(is_nan(OrbitalMechanics.vis_viva_speed(MU_EARTH, 0.0, 1.0e7)))


func test_sampled_conics_satisfy_the_focus_directrix_equation() -> void:
	var circular := OrbitalMechanics.elements_from_state(
		Vec2d.new(20_000_000.0, 0.0), Vec2d.new(0.0, sqrt(MU_EARTH / 20_000_000.0)), MU_EARTH
	).elements
	var elliptic_state := _solve_kepler_state(25_000_000.0, 0.35, 0.6, 1.1)
	var elliptic := OrbitalMechanics.elements_from_state(
		elliptic_state.position, elliptic_state.velocity, MU_EARTH
	).elements
	var hyperbolic_rp := 12_000_000.0
	var hyperbolic := OrbitalMechanics.elements_from_state(
		Vec2d.new(hyperbolic_rp, 0.0), Vec2d.new(0.0, sqrt(MU_EARTH * 2.5 / hyperbolic_rp)), MU_EARTH
	).elements
	var parabolic := OrbitalMechanics.elements_from_state(
		Vec2d.new(hyperbolic_rp, 0.0), Vec2d.new(0.0, sqrt(2.0 * MU_EARTH / hyperbolic_rp)), MU_EARTH
	).elements

	var cases := [
		[elliptic, 60_000_000.0],
		[hyperbolic, 80_000_000.0],
		[parabolic, 80_000_000.0],
		[circular, 30_000_000.0],
	]
	for entry in cases:
		var elements: OrbitalElements = entry[0]
		var points := OrbitalMechanics.sample_conic(elements, entry[1], 160)
		assert_gt(points.size(), 32)
		var eccentricity := elements.eccentricity
		var p := elements.semi_latus_rectum_m
		var periapsis_hat := Vec2d.new(
			cos(elements.argument_of_periapsis_rad), sin(elements.argument_of_periapsis_rad)
		)
		var length_scale := absf(elements.semi_major_axis_m) if not is_inf(elements.semi_major_axis_m) else p
		for point in points:
			assert_false(is_nan(point.x) or is_nan(point.y))
			var radius := point.length()
			var focus_equation_value := p - eccentricity * point.dot(periapsis_hat)
			assert_lt(absf(radius - focus_equation_value), 1e-6 * length_scale,
				"focus/directrix residual for %s" % str(elements.classification))
			if elements.is_bound():
				assert_almost_eq(radius, clampf(radius, elements.periapsis_radius_m, elements.apoapsis_radius_m), length_scale * 1e-12)
			else:
				assert_lt(radius, float(entry[1]) * (1.0 + 1e-9))

		if elements.is_bound():
			assert_lt(points[0].distance_to(points[points.size() - 1]), length_scale * 1e-12,
				"closed conics must return to their starting point")
		else:
			assert_gt(points[0].distance_to(points[points.size() - 1]), length_scale * 0.1,
				"open conics must not close")
