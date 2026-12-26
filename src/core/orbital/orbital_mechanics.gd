class_name OrbitalMechanics
extends RefCounted
## Pure 2D two-body orbital mechanics: state vectors <-> orbital elements,
## vis-viva speed and conic sampling for visualization.

const CIRCULAR_ECCENTRICITY_TOLERANCE := 1e-9
const PARABOLIC_ENERGY_RELATIVE_TOLERANCE := 1e-10
const MIN_ANGULAR_MOMENTUM_RELATIVE := 1e-12


static func elements_from_state(
	relative_position: Vec2d,
	relative_velocity: Vec2d,
	mu_m3_s2: float
) -> OrbitalElementsResult:
	if not _is_finite(relative_position) or not _is_finite(relative_velocity):
		return OrbitalElementsResult.failure(
			OrbitalElementsResult.Status.INVALID,
			"non_finite_state",
			"Relative position or velocity contains a non-finite component."
		)
	var radius := relative_position.length()
	if not is_finite(radius) or radius <= 0.0:
		return OrbitalElementsResult.failure(
			OrbitalElementsResult.Status.INVALID,
			"invalid_radius",
			"Relative position must have a positive finite length."
		)
	if not is_finite(mu_m3_s2) or mu_m3_s2 <= 0.0:
		return OrbitalElementsResult.failure(
			OrbitalElementsResult.Status.INVALID,
			"invalid_mu",
			"Gravitational parameter mu must be finite and positive."
		)

	var speed_squared := relative_velocity.length_squared()
	var energy := 0.5 * speed_squared - mu_m3_s2 / radius
	var angular_momentum := (
		relative_position.x * relative_velocity.y
		- relative_position.y * relative_velocity.x
	)
	var h_abs := absf(angular_momentum)
	var h_scale := sqrt(mu_m3_s2 * radius)
	if h_abs <= MIN_ANGULAR_MOMENTUM_RELATIVE * h_scale:
		return OrbitalElementsResult.failure(
			OrbitalElementsResult.Status.RADIAL,
			"radial_orbit",
			"Angular momentum is zero or negligible; a radial orbit has no conic elements."
		)

	# Eccentricity vector e = (v x h)/mu - r_hat, evaluated in 2D.
	var e_x := relative_velocity.y * angular_momentum / mu_m3_s2 - relative_position.x / radius
	var e_y := -relative_velocity.x * angular_momentum / mu_m3_s2 - relative_position.y / radius
	var e_vec := Vec2d.new(e_x, e_y)
	var eccentricity := e_vec.length()
	var p := angular_momentum * angular_momentum / mu_m3_s2
	var motion_sign := 1.0 if angular_momentum > 0.0 else -1.0

	var elements := OrbitalElements.new()
	elements.mu_m3_s2 = mu_m3_s2
	elements.specific_energy_j_per_kg = energy
	elements.specific_angular_momentum_m2_s = angular_momentum
	elements.semi_latus_rectum_m = p
	elements.radius_m = radius

	if eccentricity <= CIRCULAR_ECCENTRICITY_TOLERANCE:
		elements.classification = OrbitalElements.Classification.CIRCULAR
		elements.eccentricity = 0.0
		elements.semi_major_axis_m = p
		elements.argument_of_periapsis_rad = 0.0
		elements.true_anomaly_rad = _wrap_angle(
			motion_sign * atan2(relative_position.y, relative_position.x)
		)
		elements.periapsis_radius_m = p
		elements.apoapsis_radius_m = p
		elements.orbital_period_s = TAU * sqrt(p * p * p / mu_m3_s2)
		return OrbitalElementsResult.ok(elements)

	elements.eccentricity = eccentricity
	elements.argument_of_periapsis_rad = atan2(e_y, e_x)
	var geometric_angle := atan2(
		e_x * relative_position.y - e_y * relative_position.x,
		e_x * relative_position.x + e_y * relative_position.y
	)
	elements.true_anomaly_rad = _wrap_angle(motion_sign * geometric_angle)
	elements.periapsis_radius_m = p / (1.0 + eccentricity)

	var energy_scale := mu_m3_s2 / radius
	if absf(energy) <= PARABOLIC_ENERGY_RELATIVE_TOLERANCE * energy_scale:
		elements.classification = OrbitalElements.Classification.PARABOLIC
		elements.semi_major_axis_m = INF
		elements.apoapsis_radius_m = INF
		elements.orbital_period_s = INF
	elif energy < 0.0:
		elements.classification = OrbitalElements.Classification.ELLIPTIC
		elements.semi_major_axis_m = -mu_m3_s2 / (2.0 * energy)
		elements.apoapsis_radius_m = elements.semi_major_axis_m * (1.0 + eccentricity)
		var a := elements.semi_major_axis_m
		elements.orbital_period_s = TAU * sqrt(a * a * a / mu_m3_s2)
	else:
		elements.classification = OrbitalElements.Classification.HYPERBOLIC
		elements.semi_major_axis_m = -mu_m3_s2 / (2.0 * energy)
		elements.apoapsis_radius_m = INF
		elements.orbital_period_s = INF

	return OrbitalElementsResult.ok(elements)


static func state_from_elements(elements: OrbitalElements) -> FrameState:
	if elements == null:
		return FrameState.new()
	var h := elements.specific_angular_momentum_m2_s
	var p := elements.semi_latus_rectum_m
	var mu := elements.mu_m3_s2
	if absf(h) <= 0.0 or p <= 0.0 or mu <= 0.0 or elements.eccentricity < 0.0:
		return FrameState.new()
	var motion_sign := 1.0 if h > 0.0 else -1.0
	var nu := elements.true_anomaly_rad
	var theta := elements.argument_of_periapsis_rad + motion_sign * nu
	var radius := p / (1.0 + elements.eccentricity * cos(nu))
	var radial_hat := Vec2d.new(cos(theta), sin(theta))
	var tangential_ccw := Vec2d.new(-sin(theta), cos(theta))
	var radial_speed := (mu / absf(h)) * elements.eccentricity * sin(nu)
	var position := radial_hat.scale(radius)
	var velocity := radial_hat.scale(radial_speed).add(tangential_ccw.scale(h / radius))
	return FrameState.new(position, velocity)


static func vis_viva_speed(
	mu_m3_s2: float,
	radius_m: float,
	semi_major_axis_m: float
) -> float:
	if not is_finite(mu_m3_s2) or mu_m3_s2 <= 0.0:
		return NAN
	if not is_finite(radius_m) or radius_m <= 0.0:
		return NAN
	if is_nan(semi_major_axis_m) or semi_major_axis_m == 0.0:
		return NAN
	var inverse_a := 0.0 if is_inf(semi_major_axis_m) else 1.0 / semi_major_axis_m
	var speed_squared := mu_m3_s2 * (2.0 / radius_m - inverse_a)
	if speed_squared < 0.0:
		return NAN
	return sqrt(speed_squared)


static func point_at_true_anomaly(elements: OrbitalElements, true_anomaly_rad: float) -> Vec2d:
	var motion_sign := 1.0 if elements.specific_angular_momentum_m2_s > 0.0 else -1.0
	var theta := elements.argument_of_periapsis_rad + motion_sign * true_anomaly_rad
	var radius := elements.semi_latus_rectum_m / (
		1.0 + elements.eccentricity * cos(true_anomaly_rad)
	)
	return Vec2d.new(radius * cos(theta), radius * sin(theta))


static func sample_conic(
	elements: OrbitalElements,
	max_radius_m: float,
	segments: int = 160
) -> Array[Vec2d]:
	## Samples the conic relative to its focus. Bound conics return one full
	## closed loop (0..2*pi true anomaly); parabolic/hyperbolic arcs are limited
	## to |r| <= max_radius_m and run from -nu_limit to +nu_limit through
	## periapsis. The returned array has segments + 1 points.
	var points: Array[Vec2d] = []
	if elements == null:
		return points
	var p := elements.semi_latus_rectum_m
	var eccentricity := elements.eccentricity
	if not is_finite(p) or p <= 0.0 or not is_finite(eccentricity) or eccentricity < 0.0:
		return points
	var count := clampi(segments, 8, 2048)
	var nu_start := 0.0
	var nu_end := TAU
	if not elements.is_bound():
		if eccentricity <= 0.0:
			return points
		var radius_limit := maxf(max_radius_m, elements.periapsis_radius_m * 1.000001)
		if not is_finite(radius_limit) or radius_limit <= 0.0:
			return points
		var cos_limit := clampf((p / radius_limit - 1.0) / eccentricity, -1.0, 1.0)
		var nu_limit := acos(cos_limit)
		if nu_limit <= 1e-9:
			return points
		nu_start = -nu_limit
		nu_end = nu_limit

	for index in range(count + 1):
		var true_anomaly := lerpf(nu_start, nu_end, float(index) / float(count))
		points.append(point_at_true_anomaly(elements, true_anomaly))
	return points


static func _is_finite(vector: Vec2d) -> bool:
	return is_finite(vector.x) and is_finite(vector.y)


static func _wrap_angle(angle_rad: float) -> float:
	return atan2(sin(angle_rad), cos(angle_rad))
