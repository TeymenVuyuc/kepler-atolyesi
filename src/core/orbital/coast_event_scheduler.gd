class_name CoastEventScheduler
extends RefCounted
## Finds the earliest strictly future coast event for a simulation state.
##
## Phase 4 automatic events (bound elliptic two-body orbits only):
## - periapsis and apoapsis passages for noticeably eccentric orbits
##   (e >= APSIS_MIN_ECCENTRICITY), so nearly circular perturbed orbits do not
##   generate spurious alarms;
## - inbound primary-surface impact when periapsis < R_primary < apoapsis.
## Data-driven watch events (RADIUS_CROSSING) plug into the same queue and act
## as the future hooks for atmosphere entry, SOI boundary crossings and other
## radius thresholds. Event times come from Kepler's equation, not sampling, so
## the result is independent of time-warp rate.

const APSIS_MIN_ECCENTRICITY := 0.01
const TIME_EPSILON_FRACTION := 1e-9  # of the orbital period
const TIE_EPSILON_SIM_S := 1e-6


func next_event(simulation: Simulation, watch_events: Array = []) -> CoastEvent:
	if simulation == null or simulation.bodies.is_empty():
		return null
	var now := simulation.time_s
	var best: CoastEvent = null

	for vessel in simulation.vessels:
		var primary := _find_body(simulation.bodies, vessel.primary_body_id)
		if primary == null:
			continue
		var relative := ReferenceFrames.to_body_centered(
			FrameState.new(vessel.position, vessel.velocity), primary
		)
		var result := OrbitalMechanics.elements_from_state(
			relative.position, relative.velocity, primary.standard_gravitational_parameter()
		)
		if not result.is_ok():
			continue
		var elements := result.elements
		if elements.classification != OrbitalElements.Classification.ELLIPTIC:
			continue
		var period := elements.orbital_period_s
		if not is_finite(period) or period <= 0.0:
			continue

		if elements.eccentricity >= APSIS_MIN_ECCENTRICITY:
			var mean0 := _mean_anomaly(elements, elements.true_anomaly_rad)
			var epsilon_m := TIME_EPSILON_FRACTION * TAU

			var periapsis_delta := fposmod(TAU - mean0, TAU)
			if periapsis_delta <= epsilon_m:
				periapsis_delta += TAU
			best = _choose(best, CoastEvent.create(
				CoastEvent.Kind.PERIAPSIS,
				"apsis:%s:periapsis" % vessel.id,
				"%s · Periapsis" % vessel.display_name,
				vessel.id,
				primary.id,
				now + periapsis_delta / TAU * period
			))

			var apoapsis_delta := fposmod(PI - mean0, TAU)
			if apoapsis_delta <= epsilon_m:
				apoapsis_delta += TAU
			best = _choose(best, CoastEvent.create(
				CoastEvent.Kind.APOAPSIS,
				"apsis:%s:apoapsis" % vessel.id,
				"%s · Apoapsis" % vessel.display_name,
				vessel.id,
				primary.id,
				now + apoapsis_delta / TAU * period
			))

		if elements.periapsis_radius_m < primary.radius_m:
			var impact_time := _radius_crossing_time(
				elements, primary.radius_m, CoastEvent.DIRECTION_INBOUND, now, period
			)
			if is_finite(impact_time):
				best = _choose(best, CoastEvent.create(
					CoastEvent.Kind.RADIUS_CROSSING,
					"surface:%s" % vessel.id,
					"%s · Yüzey teması" % vessel.display_name,
					vessel.id,
					primary.id,
					impact_time,
					primary.radius_m,
					CoastEvent.DIRECTION_INBOUND
				))

	for definition in watch_events:
		if definition == null or definition.kind != CoastEvent.Kind.RADIUS_CROSSING:
			continue
		var vessel := _find_vessel(simulation.vessels, definition.vessel_id)
		var body := _find_body_exact(simulation.bodies, definition.body_id)
		if vessel == null or body == null:
			continue
		var relative := ReferenceFrames.to_body_centered(
			FrameState.new(vessel.position, vessel.velocity), body
		)
		var result := OrbitalMechanics.elements_from_state(
			relative.position, relative.velocity, body.standard_gravitational_parameter()
		)
		if not result.is_ok():
			continue
		var elements := result.elements
		if elements.classification != OrbitalElements.Classification.ELLIPTIC:
			continue
		if elements.eccentricity <= 0.0 or not is_finite(elements.orbital_period_s):
			continue
		var time_s := _radius_crossing_time(
			elements, definition.radius_m, definition.direction, now, elements.orbital_period_s
		)
		if not is_finite(time_s):
			continue
		best = _choose(best, CoastEvent.create(
			CoastEvent.Kind.RADIUS_CROSSING,
			definition.event_id,
			definition.label,
			definition.vessel_id,
			definition.body_id,
			time_s,
			definition.radius_m,
			definition.direction
		))
	return best


func _choose(best: CoastEvent, candidate: CoastEvent) -> CoastEvent:
	if candidate == null or not is_finite(candidate.time_s):
		return best
	if best == null:
		return candidate
	if candidate.time_s < best.time_s - TIE_EPSILON_SIM_S:
		return candidate
	if absf(candidate.time_s - best.time_s) <= TIE_EPSILON_SIM_S and candidate.event_id < best.event_id:
		return candidate
	return best


func _mean_anomaly(elements: OrbitalElements, true_anomaly_rad: float) -> float:
	var eccentricity := elements.eccentricity
	var eccentric_anomaly := atan2(
		sqrt(maxf(0.0, 1.0 - eccentricity * eccentricity)) * sin(true_anomaly_rad),
		eccentricity + cos(true_anomaly_rad)
	)
	return fposmod(eccentric_anomaly - eccentricity * sin(eccentric_anomaly), TAU)


func _radius_crossing_time(
	elements: OrbitalElements,
	target_radius_m: float,
	direction: int,
	now_s: float,
	period_s: float
) -> float:
	if not is_finite(target_radius_m) or target_radius_m <= 0.0:
		return INF
	var eccentricity := elements.eccentricity
	if eccentricity <= 0.0:
		return INF
	var periapsis := elements.periapsis_radius_m
	var apoapsis := elements.apoapsis_radius_m
	if not is_finite(apoapsis) or target_radius_m <= periapsis or target_radius_m >= apoapsis:
		return INF
	var cos_nu := clampf(
		(elements.semi_latus_rectum_m / target_radius_m - 1.0) / eccentricity, -1.0, 1.0
	)
	if absf(cos_nu) >= 1.0:
		return INF
	var angle := acos(cos_nu)
	var candidate_anomalies: Array[float] = []
	if direction < 0:
		candidate_anomalies.append(TAU - angle)
	elif direction > 0:
		candidate_anomalies.append(angle)
	else:
		candidate_anomalies.append(angle)
		candidate_anomalies.append(TAU - angle)

	var mean0 := _mean_anomaly(elements, elements.true_anomaly_rad)
	var epsilon_m := TIME_EPSILON_FRACTION * TAU
	var best_delta_m := INF
	for anomaly in candidate_anomalies:
		var delta_m := fposmod(_mean_anomaly(elements, anomaly) - mean0, TAU)
		if delta_m <= epsilon_m:
			delta_m += TAU
		best_delta_m = minf(best_delta_m, delta_m)
	if not is_finite(best_delta_m):
		return INF
	return now_s + best_delta_m / TAU * period_s


func _find_body(
	bodies: Array[CelestialBodyState],
	body_id: String
) -> CelestialBodyState:
	var exact := _find_body_exact(bodies, body_id)
	if exact != null:
		return exact
	return bodies[0] if not bodies.is_empty() else null


func _find_body_exact(
	bodies: Array[CelestialBodyState],
	body_id: String
) -> CelestialBodyState:
	for body in bodies:
		if body.id == body_id:
			return body
	return null


func _find_vessel(vessels: Array[VesselState], vessel_id: String) -> VesselState:
	for vessel in vessels:
		if vessel.id == vessel_id:
			return vessel
	return null
