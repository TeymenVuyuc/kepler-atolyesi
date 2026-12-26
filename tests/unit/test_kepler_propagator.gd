extends GutTest

const MU_EARTH := PhysicalConstants.G * 5.9722e24
const LONG_TERM_RELATIVE_TOLERANCE := 1e-6
const CLASSICAL_RELATIVE_TOLERANCE := 1e-9


func _state_at_true_anomaly(
	semi_major_or_abs_a: float,
	eccentricity: float,
	argument_of_periapsis: float,
	true_anomaly: float,
	mu: float = MU_EARTH,
	hyperbolic: bool = false
) -> FrameState:
	var p := semi_major_or_abs_a * (1.0 - eccentricity * eccentricity)
	if hyperbolic:
		if absf(eccentricity - 1.0) < 1e-12:
			# Parabolic helper form: pass periapsis radius, so p = 2*r_p.
			p = 2.0 * semi_major_or_abs_a
		else:
			p = semi_major_or_abs_a * (eccentricity * eccentricity - 1.0)
	var radius := p / (1.0 + eccentricity * cos(true_anomaly))
	var theta := argument_of_periapsis + true_anomaly
	var radial_hat := Vec2d.new(cos(theta), sin(theta))
	var tangent_hat := Vec2d.new(-sin(theta), cos(theta))
	var radial_speed := sqrt(mu / p) * eccentricity * sin(true_anomaly)
	var transverse_speed := sqrt(mu / p) * (1.0 + eccentricity * cos(true_anomaly))
	return FrameState.new(
		radial_hat.scale(radius),
		radial_hat.scale(radial_speed).add(tangent_hat.scale(transverse_speed))
	)


func _solve_elliptic_kepler(mean_anomaly: float, eccentricity: float) -> float:
	var wrapped := fposmod(mean_anomaly + PI, TAU) - PI
	var eccentric_anomaly := wrapped
	for _iteration in range(40):
		var residual := eccentric_anomaly - eccentricity * sin(eccentric_anomaly) - wrapped
		var derivative := 1.0 - eccentricity * cos(eccentric_anomaly)
		var delta := residual / derivative
		eccentric_anomaly -= delta
		if absf(delta) < 1e-15:
			break
	return eccentric_anomaly


func _elliptic_state_after(
	a: float, e: float, omega: float, nu0: float, dt: float
) -> FrameState:
	## Independent classical-anomaly propagator used as the test reference.
	var p := a * (1.0 - e * e)
	var eccentric_anomaly0 := atan2(sqrt(1.0 - e * e) * sin(nu0), e + cos(nu0))
	var mean0 := eccentric_anomaly0 - e * sin(eccentric_anomaly0)
	var mean_motion := sqrt(MU_EARTH / (a * a * a))
	var mean := mean0 + mean_motion * dt
	var eccentric_anomaly := _solve_elliptic_kepler(mean, e)
	var nu := 2.0 * atan2(
		sqrt(1.0 + e) * sin(eccentric_anomaly * 0.5),
		sqrt(1.0 - e) * cos(eccentric_anomaly * 0.5)
	)
	return _state_at_true_anomaly(a, e, omega, nu)


func _solve_hyperbolic_kepler(mean_anomaly: float, eccentricity: float) -> float:
	var h := asinh(mean_anomaly / eccentricity)
	for _iteration in range(60):
		var residual := eccentricity * sinh(h) - h - mean_anomaly
		var derivative := eccentricity * cosh(h) - 1.0
		var delta := residual / derivative
		h -= delta
		if absf(delta) < 1e-15:
			break
	return h


func _hyperbolic_state_after(
	periapsis_radius: float, e: float, omega: float, dt: float
) -> FrameState:
	## Independent hyperbolic-anomaly propagator from periapsis.
	var abs_a := periapsis_radius / (e - 1.0)
	var mean_motion := sqrt(MU_EARTH / (abs_a * abs_a * abs_a))
	var h := _solve_hyperbolic_kepler(mean_motion * dt, e)
	var nu := 2.0 * atan2(
		sqrt(e + 1.0) * sinh(h * 0.5),
		sqrt(e - 1.0) * cosh(h * 0.5)
	)
	return _state_at_true_anomaly(abs_a, e, omega, nu, MU_EARTH, true)


func _circular_state(radius: float) -> FrameState:
	return FrameState.new(
		Vec2d.new(radius, 0.0),
		Vec2d.new(0.0, sqrt(MU_EARTH / radius))
	)


func test_zero_delta_time_returns_the_original_state() -> void:
	var state := _state_at_true_anomaly(25_000_000.0, 0.35, 0.6, 1.1)
	var result := KeplerPropagator.propagate(state.position, state.velocity, MU_EARTH, 0.0)

	assert_true(result.is_ok(), result.message)
	assert_lt(result.state.position.distance_to(state.position), state.position.length() * 1e-12)
	assert_lt(result.state.velocity.distance_to(state.velocity), state.velocity.length() * 1e-12)


func test_circular_orbit_after_100_periods_meets_tolerance() -> void:
	var radius := 20_000_000.0
	var state := _circular_state(radius)
	var period := TAU * radius / state.velocity.length()

	var result := KeplerPropagator.propagate(
		state.position, state.velocity, MU_EARTH, 100.0 * period
	)

	assert_true(result.is_ok(), result.message)
	var position_error := result.state.position.distance_to(state.position) / radius
	assert_lt(position_error, LONG_TERM_RELATIVE_TOLERANCE)
	assert_lt(result.state.velocity.distance_to(state.velocity) / state.velocity.length(), LONG_TERM_RELATIVE_TOLERANCE)


func test_circular_fractional_100_orbits_matches_trigonometry() -> void:
	var radius := 20_000_000.0
	var state := _circular_state(radius)
	var angular_speed := state.velocity.length() / radius
	var dt := 100.37 * TAU / angular_speed
	var angle := angular_speed * dt

	var result := KeplerPropagator.propagate(state.position, state.velocity, MU_EARTH, dt)

	assert_true(result.is_ok(), result.message)
	var expected_position := Vec2d.new(radius * cos(angle), radius * sin(angle))
	assert_lt(result.state.position.distance_to(expected_position) / radius, LONG_TERM_RELATIVE_TOLERANCE)
	assert_lt(result.state.velocity.distance_to(expected_position.normalized().rotated(PI * 0.5).scale(state.velocity.length())) / state.velocity.length(), LONG_TERM_RELATIVE_TOLERANCE)


func test_elliptic_orbit_after_100_orbits_returns_near_start() -> void:
	var semi_major := 25_000_000.0
	var eccentricity := 0.4
	var state := _state_at_true_anomaly(semi_major, eccentricity, 0.6, 0.7)
	var period := TAU * sqrt(pow(semi_major, 3.0) / MU_EARTH)

	var result := KeplerPropagator.propagate(
		state.position, state.velocity, MU_EARTH, 100.0 * period
	)

	assert_true(result.is_ok(), result.message)
	assert_lt(result.state.position.distance_to(state.position) / state.position.length(), LONG_TERM_RELATIVE_TOLERANCE)
	assert_lt(result.state.velocity.distance_to(state.velocity) / state.velocity.length(), LONG_TERM_RELATIVE_TOLERANCE)


func test_elliptic_propagation_matches_independent_classical_solution() -> void:
	var semi_major := 25_000_000.0
	var eccentricity := 0.4
	var omega := 0.6
	var nu0 := 0.7
	var state := _state_at_true_anomaly(semi_major, eccentricity, omega, nu0)
	var period := TAU * sqrt(pow(semi_major, 3.0) / MU_EARTH)
	var dt := period * 0.37

	var result := KeplerPropagator.propagate(state.position, state.velocity, MU_EARTH, dt)
	var expected := _elliptic_state_after(semi_major, eccentricity, omega, nu0, dt)

	assert_true(result.is_ok(), result.message)
	assert_lt(result.state.position.distance_to(expected.position) / expected.position.length(), CLASSICAL_RELATIVE_TOLERANCE)
	assert_lt(result.state.velocity.distance_to(expected.velocity) / expected.velocity.length(), CLASSICAL_RELATIVE_TOLERANCE)


func test_hyperbolic_propagation_matches_independent_solution_for_both_time_signs() -> void:
	var periapsis := 12_000_000.0
	var eccentricity := 1.5
	var omega := 0.25
	var periapsis_position := Vec2d.new(periapsis * cos(omega), periapsis * sin(omega))
	var tangent := Vec2d.new(-sin(omega), cos(omega))
	var speed := sqrt(MU_EARTH * (1.0 + eccentricity) / periapsis)
	var state := FrameState.new(periapsis_position, tangent.scale(speed))

	for dt in [3600.0, -7200.0, 90_000.0]:
		var result := KeplerPropagator.propagate(state.position, state.velocity, MU_EARTH, dt)
		var expected := _hyperbolic_state_after(periapsis, eccentricity, omega, dt)
		assert_true(result.is_ok(), result.message)
		assert_lt(result.state.position.distance_to(expected.position) / expected.position.length(), CLASSICAL_RELATIVE_TOLERANCE)
		assert_lt(result.state.velocity.distance_to(expected.velocity) / expected.velocity.length(), CLASSICAL_RELATIVE_TOLERANCE)


func test_parabolic_propagation_matches_barker_time_and_is_reversible() -> void:
	var periapsis := 12_000_000.0
	var speed := sqrt(2.0 * MU_EARTH / periapsis)
	var state := FrameState.new(Vec2d.new(periapsis, 0.0), Vec2d.new(0.0, speed))
	var p := 2.0 * periapsis
	# Barker's equation for D = tan(nu/2) = 2: t = 0.5*sqrt(p^3/mu)*(D + D^3/3).
	var dt := 0.5 * sqrt(p * p * p / MU_EARTH) * (2.0 + 8.0 / 3.0)
	var expected_nu := 2.0 * atan(2.0)
	var expected := _state_at_true_anomaly(periapsis, 1.0, 0.0, expected_nu, MU_EARTH, true)

	var forward := KeplerPropagator.propagate(state.position, state.velocity, MU_EARTH, dt)
	assert_true(forward.is_ok(), forward.message)
	assert_lt(forward.state.position.distance_to(expected.position) / expected.position.length(), CLASSICAL_RELATIVE_TOLERANCE)
	assert_lt(forward.state.velocity.distance_to(expected.velocity) / expected.velocity.length(), CLASSICAL_RELATIVE_TOLERANCE)

	var backward := KeplerPropagator.propagate(
		forward.state.position, forward.state.velocity, MU_EARTH, -dt
	)
	assert_true(backward.is_ok(), backward.message)
	assert_lt(backward.state.position.distance_to(state.position) / state.position.length(), LONG_TERM_RELATIVE_TOLERANCE)
	assert_lt(backward.state.velocity.distance_to(state.velocity) / state.velocity.length(), LONG_TERM_RELATIVE_TOLERANCE)


func test_time_reversibility_for_elliptic_and_hyperbolic_arcs() -> void:
	var elliptic_initial := _state_at_true_anomaly(25_000_000.0, 0.4, 0.6, 0.7)
	var elliptic_period := TAU * sqrt(pow(25_000_000.0, 3.0) / MU_EARTH)
	var elliptic_forward := KeplerPropagator.propagate(
		elliptic_initial.position, elliptic_initial.velocity, MU_EARTH, 12.345 * elliptic_period
	)
	var elliptic_back := KeplerPropagator.propagate(
		elliptic_forward.state.position, elliptic_forward.state.velocity, MU_EARTH, -12.345 * elliptic_period
	)
	assert_true(elliptic_forward.is_ok() and elliptic_back.is_ok())
	assert_lt(elliptic_back.state.position.distance_to(elliptic_initial.position) / elliptic_initial.position.length(), LONG_TERM_RELATIVE_TOLERANCE)
	assert_lt(elliptic_back.state.velocity.distance_to(elliptic_initial.velocity) / elliptic_initial.velocity.length(), LONG_TERM_RELATIVE_TOLERANCE)

	var periapsis := 12_000_000.0
	var hyperbolic_initial := FrameState.new(
		Vec2d.new(periapsis, 0.0),
		Vec2d.new(0.0, sqrt(MU_EARTH * 2.5 / periapsis))
	)
	var hyperbolic_forward := KeplerPropagator.propagate(
		hyperbolic_initial.position, hyperbolic_initial.velocity, MU_EARTH, 15_000.0
	)
	var hyperbolic_back := KeplerPropagator.propagate(
		hyperbolic_forward.state.position, hyperbolic_forward.state.velocity, MU_EARTH, -15_000.0
	)
	assert_true(hyperbolic_forward.is_ok() and hyperbolic_back.is_ok())
	assert_lt(hyperbolic_back.state.position.distance_to(hyperbolic_initial.position) / hyperbolic_initial.position.length(), LONG_TERM_RELATIVE_TOLERANCE)
	assert_lt(hyperbolic_back.state.velocity.distance_to(hyperbolic_initial.velocity) / hyperbolic_initial.velocity.length(), LONG_TERM_RELATIVE_TOLERANCE)


func test_stumpff_functions_match_closed_forms_and_series_near_zero() -> void:
	assert_almost_eq(KeplerPropagator.stumpff_c2(0.0), 0.5, 1e-15)
	assert_almost_eq(KeplerPropagator.stumpff_c3(0.0), 1.0 / 6.0, 1e-15)
	assert_almost_eq(KeplerPropagator.stumpff_c2(1.0), 1.0 - cos(1.0), 1e-14)
	assert_almost_eq(KeplerPropagator.stumpff_c3(1.0), 1.0 - sin(1.0), 1e-14)
	assert_almost_eq(KeplerPropagator.stumpff_c2(-1.0), cosh(1.0) - 1.0, 1e-14)
	assert_almost_eq(KeplerPropagator.stumpff_c3(-1.0), sinh(1.0) - 1.0, 1e-14)
	assert_almost_eq(KeplerPropagator.stumpff_c2(1e-6), 0.5 - 1e-6 / 24.0, 1e-14)
	assert_almost_eq(KeplerPropagator.stumpff_c3(1e-6), 1.0 / 6.0 - 1e-6 / 120.0, 1e-14)
	assert_almost_eq(KeplerPropagator.stumpff_c2(-1e-6), 0.5 + 1e-6 / 24.0, 1e-14)
	assert_almost_eq(KeplerPropagator.stumpff_c3(-1e-6), 1.0 / 6.0 + 1e-6 / 120.0, 1e-14)


func test_invalid_inputs_return_explicit_error_codes() -> void:
	var state := _circular_state(20_000_000.0)

	var zero_mu := KeplerPropagator.propagate(state.position, state.velocity, 0.0, 10.0)
	assert_false(zero_mu.is_ok())
	assert_eq(zero_mu.error_code, "invalid_mu")
	assert_null(zero_mu.state)

	var negative_mu := KeplerPropagator.propagate(state.position, state.velocity, -1.0, 10.0)
	assert_eq(negative_mu.error_code, "invalid_mu")

	var nan_state := KeplerPropagator.propagate(Vec2d.new(NAN, 1.0), state.velocity, MU_EARTH, 10.0)
	assert_false(nan_state.is_ok())
	assert_eq(nan_state.error_code, "non_finite_input")

	var infinite_dt := KeplerPropagator.propagate(state.position, state.velocity, MU_EARTH, INF)
	assert_eq(infinite_dt.error_code, "non_finite_input")

	var zero_radius := KeplerPropagator.propagate(Vec2d.zero(), state.velocity, MU_EARTH, 10.0)
	assert_eq(zero_radius.error_code, "invalid_radius")
