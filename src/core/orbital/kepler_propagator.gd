class_name KeplerPropagator
extends RefCounted
## Universal-variable two-body propagation (Bate-Mueller-White / Vallado form).
##
## Solves the universal Kepler equation for chi and reconstructs the state with
## Lagrange f and g functions. It handles elliptic, parabolic, hyperbolic and
## radial motion without singularities at e = 1 or a -> infinity. delta_t may be
## negative for time-reversed propagation. Stumpff functions use closed forms
## away from z = 0 and Taylor series near zero.

const STUMPFF_SERIES_THRESHOLD := 1e-4
const MAX_ITERATIONS := 80
const CONVERGENCE_RELATIVE_TOLERANCE := 1e-13
const FUNCTION_RELATIVE_TOLERANCE := 1e-12
const ELLIPTIC_ALPHA_TOLERANCE := 1e-12


static func propagate(
	relative_position: Vec2d,
	relative_velocity: Vec2d,
	mu_m3_s2: float,
	delta_t_s: float
) -> KeplerPropagationResult:
	if not _all_finite(relative_position, relative_velocity, mu_m3_s2, delta_t_s):
		return KeplerPropagationResult.failure(
			"non_finite_input", "Position, velocity, mu and delta time must be finite."
		)
	if mu_m3_s2 <= 0.0:
		return KeplerPropagationResult.failure(
			"invalid_mu", "Gravitational parameter mu must be positive."
		)
	var r0 := relative_position.length()
	if r0 <= 0.0 or not is_finite(r0):
		return KeplerPropagationResult.failure(
			"invalid_radius", "Relative position must have a positive finite length."
		)
	if delta_t_s == 0.0:
		return KeplerPropagationResult.ok(
			FrameState.new(relative_position, relative_velocity), 0
		)

	var sqrt_mu := sqrt(mu_m3_s2)
	var r0_dot_v0 := relative_position.dot(relative_velocity)
	var v0_squared := relative_velocity.length_squared()
	var alpha := 2.0 / r0 - v0_squared / mu_m3_s2  # 1 / a; zero for parabolic
	var sigma0 := r0_dot_v0 / sqrt_mu
	var chi := _initial_chi(r0, r0_dot_v0, alpha, mu_m3_s2, delta_t_s)
	var sqrt_mu_dt := sqrt_mu * delta_t_s
	var iterations := 0
	var converged := false

	for iteration in range(MAX_ITERATIONS):
		iterations = iteration + 1
		var z := alpha * chi * chi
		var c2 := stumpff_c2(z)
		var c3 := stumpff_c3(z)
		var chi_squared := chi * chi
		var chi_cubed := chi_squared * chi

		# Universal Kepler equation in units of sqrt(mu):
		#   sqrt(mu)*dt = sigma0*chi^2*C + (1 - alpha*r0)*chi^3*S + r0*chi
		var residual := (
			sigma0 * chi_squared * c2
			+ (1.0 - alpha * r0) * chi_cubed * c3
			+ r0 * chi
			- sqrt_mu_dt
		)
		var radius := (
			chi_squared * c2
			+ sigma0 * chi * (1.0 - z * c3)
			+ r0 * (1.0 - z * c2)
		)
		if not is_finite(residual) or not is_finite(radius) or radius <= 0.0:
			return KeplerPropagationResult.failure(
				"kepler_not_converged",
				"Universal Kepler iteration produced a non-finite residual or radius."
			)
		var delta := residual / radius
		chi -= delta
		var chi_scale := maxf(1.0, absf(chi))
		if absf(delta) <= CONVERGENCE_RELATIVE_TOLERANCE * chi_scale:
			# Confirm the function itself is small enough at the new chi.
			var z_check := alpha * chi * chi
			var function_scale := maxf(absf(sqrt_mu_dt), r0 * chi_scale + absf(sigma0) * chi_scale * chi_scale)
			var residual_check := (
				sigma0 * chi * chi * stumpff_c2(z_check)
				+ (1.0 - alpha * r0) * chi * chi * chi * stumpff_c3(z_check)
				+ r0 * chi
				- sqrt_mu_dt
			)
			if absf(residual_check) <= FUNCTION_RELATIVE_TOLERANCE * maxf(function_scale, 1.0):
				converged = true
				break

	if not converged:
		return KeplerPropagationResult.failure(
			"kepler_not_converged",
			"Universal Kepler solver did not converge within %d iterations." % MAX_ITERATIONS
		)

	var z_final := alpha * chi * chi
	var c2_final := stumpff_c2(z_final)
	var c3_final := stumpff_c3(z_final)
	var chi2 := chi * chi
	var chi3 := chi2 * chi

	var f := 1.0 - chi2 / r0 * c2_final
	var g := delta_t_s - chi3 / sqrt_mu * c3_final
	var new_position := relative_position.scale(f).add(relative_velocity.scale(g))
	var new_radius := new_position.length()
	if new_radius <= 0.0 or not is_finite(new_radius):
		return KeplerPropagationResult.failure(
			"kepler_not_converged", "Propagated position has an invalid radius."
		)
	var f_dot := sqrt_mu / (new_radius * r0) * chi * (z_final * c3_final - 1.0)
	var g_dot := 1.0 - chi2 / new_radius * c2_final
	var new_velocity := relative_position.scale(f_dot).add(relative_velocity.scale(g_dot))
	if not _is_finite_vec(new_position) or not _is_finite_vec(new_velocity):
		return KeplerPropagationResult.failure(
			"kepler_not_converged", "Propagated state contains non-finite values."
		)
	return KeplerPropagationResult.ok(FrameState.new(new_position, new_velocity), iterations)


static func stumpff_c2(z: float) -> float:
	if absf(z) < STUMPFF_SERIES_THRESHOLD:
		return 0.5 - z / 24.0 + z * z / 720.0 - z * z * z / 40320.0 + z * z * z * z / 3628800.0
	if z > 0.0:
		var sqrt_z := sqrt(z)
		return (1.0 - cos(sqrt_z)) / z
	return (cosh(sqrt(-z)) - 1.0) / (-z)


static func stumpff_c3(z: float) -> float:
	if absf(z) < STUMPFF_SERIES_THRESHOLD:
		return 1.0 / 6.0 - z / 120.0 + z * z / 5040.0 - z * z * z / 362880.0 + z * z * z * z / 39916800.0
	if z > 0.0:
		var sqrt_z := sqrt(z)
		return (sqrt_z - sin(sqrt_z)) / (sqrt_z * sqrt_z * sqrt_z)
	var sqrt_neg_z := sqrt(-z)
	return (sinh(sqrt_neg_z) - sqrt_neg_z) / (sqrt_neg_z * sqrt_neg_z * sqrt_neg_z)


static func _initial_chi(
	r0: float,
	r0_dot_v0: float,
	alpha: float,
	mu: float,
	delta_t_s: float
) -> float:
	var sqrt_mu := sqrt(mu)
	var direction := 1.0 if delta_t_s > 0.0 else -1.0
	if alpha > ELLIPTIC_ALPHA_TOLERANCE:
		return sqrt_mu * alpha * delta_t_s
	if alpha < -ELLIPTIC_ALPHA_TOLERANCE:
		var abs_a := -1.0 / alpha
		var sqrt_abs_a := sqrt(abs_a)
		var denominator := r0_dot_v0 + direction * sqrt(mu * abs_a) * (1.0 - r0 * alpha)
		if absf(denominator) > 1e-30:
			var argument := (-2.0 * mu * alpha * delta_t_s) / denominator
			if argument > 0.0 and is_finite(argument):
				return direction * sqrt_abs_a * log(argument)
		return direction * sqrt_abs_a * log(1.0 + absf(alpha) * sqrt_mu * absf(delta_t_s) / maxf(r0, 1.0))
	return sqrt_mu * delta_t_s / maxf(r0, 1.0)


static func _all_finite(position: Vec2d, velocity: Vec2d, mu: float, delta_t_s: float) -> bool:
	return (
		_is_finite_vec(position)
		and _is_finite_vec(velocity)
		and is_finite(mu)
		and is_finite(delta_t_s)
	)


static func _is_finite_vec(vector: Vec2d) -> bool:
	return is_finite(vector.x) and is_finite(vector.y)
