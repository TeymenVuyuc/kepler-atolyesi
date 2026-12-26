extends GutTest

const EARTH_RADIUS := 6_371_000.0
const EARTH_MASS := 5.9722e24
const MU_EARTH := PhysicalConstants.G * EARTH_MASS
const APSIS_MIN_ECCENTRICITY := 0.01


func _earth() -> CelestialBodyState:
	return CelestialBodyState.new("earth", "Dünya", EARTH_MASS, EARTH_RADIUS, Vec2d.zero(), Vec2d.zero(), true)


func _vessel_on_orbit(
	body: CelestialBodyState,
	semi_major_m: float,
	eccentricity: float,
	true_anomaly_rad: float,
	omega_rad: float = 0.0
) -> VesselState:
	var p := semi_major_m * (1.0 - eccentricity * eccentricity)
	var radius := p / (1.0 + eccentricity * cos(true_anomaly_rad))
	var theta := omega_rad + true_anomaly_rad
	var radial_hat := Vec2d.new(cos(theta), sin(theta))
	var tangent_hat := Vec2d.new(-sin(theta), cos(theta))
	var vr := sqrt(body.standard_gravitational_parameter() / p) * eccentricity * sin(true_anomaly_rad)
	var vt := sqrt(body.standard_gravitational_parameter() / p) * (1.0 + eccentricity * cos(true_anomaly_rad))
	return VesselState.new(
		"probe", "Kıyı Sondası",
		body.position.add(radial_hat.scale(radius)),
		body.velocity.add(radial_hat.scale(vr).add(tangent_hat.scale(vt))),
		null, body.id
	)


func _simulation_with_elliptic(eccentricity: float, true_anomaly: float, semi_major: float = 120_000_000.0) -> Simulation:
	var earth := _earth()
	var bodies: Array[CelestialBodyState] = [earth]
	var vessels: Array[VesselState] = [_vessel_on_orbit(earth, semi_major, eccentricity, true_anomaly)]
	return Simulation.new(bodies, vessels, 1.0)


func _period(semi_major: float) -> float:
	return TAU * sqrt(pow(semi_major, 3.0) / MU_EARTH)


func _mean_anomaly(eccentricity: float, true_anomaly: float) -> float:
	var eccentric_anomaly := atan2(
		sqrt(1.0 - eccentricity * eccentricity) * sin(true_anomaly),
		eccentricity + cos(true_anomaly)
	)
	return fposmod(eccentric_anomaly - eccentricity * sin(eccentric_anomaly), TAU)


func _radius_crossing_true_anomaly(
	semi_major: float, eccentricity: float, radius_m: float, inbound: bool
) -> float:
	var p := semi_major * (1.0 - eccentricity * eccentricity)
	var cos_nu := (p / radius_m - 1.0) / eccentricity
	var angle := acos(cos_nu)
	return TAU - angle if inbound else angle


func _watch(id: String, radius_m: float, direction: int, label: String = "Atmosfer sınırı") -> CoastEvent:
	return CoastEvent.create(
		CoastEvent.Kind.RADIUS_CROSSING, id, label, "probe", "earth", 0.0, radius_m, direction
	)


func test_at_periapsis_next_event_is_apoapsis_at_half_period() -> void:
	var simulation := _simulation_with_elliptic(0.6, 0.0)
	var event := CoastEventScheduler.new().next_event(simulation)

	assert_not_null(event)
	assert_eq(event.kind, CoastEvent.Kind.APOAPSIS)
	assert_eq(event.event_id, "apsis:probe:apoapsis")
	assert_string_contains(event.label, "Apoapsis")
	assert_eq(event.vessel_id, "probe")
	assert_eq(event.body_id, "earth")
	assert_almost_eq(event.time_s, 0.5 * _period(120_000_000.0), 1e-6)
	assert_gt(event.time_s, simulation.time_s)


func test_at_apoapsis_next_event_is_periapsis_at_half_period() -> void:
	var simulation := _simulation_with_elliptic(0.6, PI)
	var event := CoastEventScheduler.new().next_event(simulation)

	assert_not_null(event)
	assert_eq(event.kind, CoastEvent.Kind.PERIAPSIS)
	assert_eq(event.event_id, "apsis:probe:periapsis")
	assert_string_contains(event.label, "Periapsis")
	assert_almost_eq(event.time_s, 0.5 * _period(120_000_000.0), 1e-6)


func test_just_past_apoapsis_watch_inbound_crossing_is_next_with_exact_time() -> void:
	var a := 120_000_000.0
	var e := 0.6
	var nu0 := PI + 0.05
	var radius := 60_000_000.0
	var simulation := _simulation_with_elliptic(e, nu0, a)
	var watch := _watch("atmosphere_boundary", radius, -1)
	var event := CoastEventScheduler.new().next_event(simulation, [watch])

	var nu_cross := _radius_crossing_true_anomaly(a, e, radius, true)
	var expected_time := fposmod(_mean_anomaly(e, nu_cross) - _mean_anomaly(e, nu0), TAU) / TAU * _period(a)
	assert_not_null(event)
	assert_eq(event.kind, CoastEvent.Kind.RADIUS_CROSSING)
	assert_eq(event.event_id, "atmosphere_boundary")
	assert_eq(event.label, "Atmosfer sınırı")
	assert_eq(event.radius_m, radius)
	assert_eq(event.direction, -1)
	assert_almost_eq(event.time_s, expected_time, expected_time * 1e-9)


func test_outbound_watch_crossing_comes_before_apoapsis_and_any_matches_earliest() -> void:
	var a := 120_000_000.0
	var e := 0.6
	var radius := 60_000_000.0
	var simulation := _simulation_with_elliptic(e, 0.0, a)
	var outbound := _watch("outbound_watch", radius, 1)
	var any_direction := _watch("any_watch", radius, 0)
	var scheduler := CoastEventScheduler.new()

	var nu_cross := _radius_crossing_true_anomaly(a, e, radius, false)
	var expected_time := _mean_anomaly(e, nu_cross) / TAU * _period(a)
	assert_lt(expected_time, 0.5 * _period(a))

	var outbound_event := scheduler.next_event(simulation, [outbound])
	assert_not_null(outbound_event)
	assert_eq(outbound_event.event_id, "outbound_watch")
	assert_eq(outbound_event.direction, 1)
	assert_almost_eq(outbound_event.time_s, expected_time, expected_time * 1e-9)

	var any_event := scheduler.next_event(simulation, [any_direction])
	assert_not_null(any_event)
	assert_eq(any_event.event_id, "any_watch")
	assert_eq(any_event.direction, 0)
	assert_almost_eq(any_event.time_s, expected_time, expected_time * 1e-9)


func test_watch_threshold_outside_orbit_radii_is_ignored() -> void:
	var scheduler := CoastEventScheduler.new()
	var below := _simulation_with_elliptic(0.6, 0.0)
	assert_eq(scheduler.next_event(below, [_watch("too_low", 30_000_000.0, 0)]).kind, CoastEvent.Kind.APOAPSIS)

	var above := _simulation_with_elliptic(0.6, 0.0)
	assert_eq(scheduler.next_event(above, [_watch("too_high", 250_000_000.0, 0)]).kind, CoastEvent.Kind.APOAPSIS)


func test_orbit_intersecting_primary_schedules_surface_impact_before_periapsis() -> void:
	var a := 20_000_000.0
	var e := 0.7
	var simulation := _simulation_with_elliptic(e, PI, a)
	var event := CoastEventScheduler.new().next_event(simulation)

	var expected_periapsis_time := 0.5 * _period(a)
	var nu_impact := _radius_crossing_true_anomaly(a, e, EARTH_RADIUS, true)
	# Starting at apoapsis: M0 = pi. The inbound crossing lies in (pi, 2*pi).
	var expected_impact_time := fposmod(
		_mean_anomaly(e, nu_impact) - _mean_anomaly(e, PI), TAU
	) / TAU * _period(a)
	assert_not_null(event)
	assert_eq(event.kind, CoastEvent.Kind.RADIUS_CROSSING)
	assert_eq(event.event_id, "surface:probe")
	assert_string_contains(event.label, "Yüzey teması")
	assert_eq(event.radius_m, EARTH_RADIUS)
	assert_eq(event.direction, -1)
	assert_lt(event.time_s, expected_periapsis_time)
	assert_almost_eq(event.time_s, expected_impact_time, expected_impact_time * 1e-9)


func test_simultaneous_watch_events_break_ties_by_event_id_deterministically() -> void:
	var simulation := _simulation_with_elliptic(0.6, 0.0)
	var watch_b := _watch("watch_b", 60_000_000.0, 1)
	var watch_a := _watch("watch_a", 60_000_000.0, 1)
	var scheduler := CoastEventScheduler.new()

	assert_eq(scheduler.next_event(simulation, [watch_b, watch_a]).event_id, "watch_a")
	assert_eq(scheduler.next_event(simulation, [watch_a, watch_b]).event_id, "watch_a")


func test_circular_orbits_produce_no_automatic_events() -> void:
	var earth := _earth()
	var radius := 20_000_000.0
	var speed := sqrt(earth.standard_gravitational_parameter() / radius)
	var vessel := VesselState.new("probe", "Sonda", Vec2d.new(radius, 0.0), Vec2d.new(0.0, speed), null, "earth")
	var bodies: Array[CelestialBodyState] = [earth]
	var vessels: Array[VesselState] = [vessel]
	var simulation := Simulation.new(bodies, vessels, 1.0)
	var scheduler := CoastEventScheduler.new()

	assert_null(scheduler.next_event(simulation))
	assert_null(scheduler.next_event(simulation, [_watch("same_radius", radius, -1)]))


func test_earth_moon_lab_has_no_spurious_events_for_its_circular_orbits() -> void:
	var scenario := ScenarioLoader.load_file("res://data/scenarios/earth_moon_lab.json").scenario
	var simulation := scenario.build_simulation()

	assert_null(CoastEventScheduler.new().next_event(simulation))
