extends GutTest


func _earth_fixed() -> CelestialBodyState:
	return CelestialBodyState.new(
		"earth", "Dünya", 5.9722e24, 6_371_000.0, Vec2d.zero(), Vec2d.zero(), true
	)


func _circular_vessel(body: CelestialBodyState, altitude_m: float, phase: float = 0.0) -> VesselState:
	var radius := body.radius_m + altitude_m
	var speed := sqrt(body.standard_gravitational_parameter() / radius)
	return VesselState.new(
		"probe", "Sonda",
		body.position.add(Vec2d.from_polar(radius, phase)),
		body.velocity.add(Vec2d.from_polar(speed, phase + PI * 0.5)),
		null,
		body.id
	)


func test_fixed_primary_propagates_vessel_for_100_orbits() -> void:
	var earth := _earth_fixed()
	var vessel := _circular_vessel(earth, 13_629_000.0)
	var bodies: Array[CelestialBodyState] = [earth]
	var vessels: Array[VesselState] = [vessel]
	var simulation := Simulation.new(bodies, vessels, 1.0)
	var radius := vessel.position.length()
	var period := TAU * radius / vessel.velocity.length()
	var initial_position := vessel.position
	var propagator := KeplerCoastPropagator.new()

	assert_true(propagator.supports(simulation))
	var ok := propagator.advance(simulation, 100.0 * period)

	assert_true(ok)
	assert_almost_eq(simulation.time_s, 100.0 * period, 1e-6)
	assert_eq(simulation.step_count, 0, "analytic coast must not consume fixed steps")
	assert_true(earth.position.is_zero_approx(), "fixed body must not move")
	assert_lt(vessel.position.distance_to(initial_position) / radius, 1e-6)
	assert_lt(simulation.relative_energy_drift(), 1e-9)
	assert_almost_eq(
		vessel.acceleration.length(),
		earth.standard_gravitational_parameter() / (radius * radius),
		radius * 1e-12
	)


func test_dynamic_binary_propagates_exactly_for_100_orbits_with_moving_barycenter() -> void:
	var m1 := 1.0e20
	var m2 := 2.0e20
	var distance := 50_000.0
	var total_mass := m1 + m2
	var mu := PhysicalConstants.G * total_mass
	var period := TAU * sqrt(distance * distance * distance / mu)
	var relative_speed := sqrt(mu / distance)
	var drift := Vec2d.new(3.0, -2.0)
	var body1 := CelestialBodyState.new(
		"a", "A", m1, 1_000.0,
		Vec2d.new(-distance * m2 / total_mass, 0.0),
		drift.add(Vec2d.new(0.0, -relative_speed * m2 / total_mass)),
		false
	)
	var body2 := CelestialBodyState.new(
		"b", "B", m2, 1_000.0,
		Vec2d.new(distance * m1 / total_mass, 0.0),
		drift.add(Vec2d.new(0.0, relative_speed * m1 / total_mass)),
		false
	)
	var bodies: Array[CelestialBodyState] = [body1, body2]
	var vessels: Array[VesselState] = []
	var simulation := Simulation.new(bodies, vessels, 1.0)
	var initial_separation := body2.position.sub(body1.position)
	var initial_relative_velocity := body2.velocity.sub(body1.velocity)
	var initial_com := simulation.center_of_mass()
	var initial_com_velocity := simulation.center_of_mass_velocity()
	var propagator := KeplerCoastPropagator.new()

	assert_true(propagator.supports(simulation))
	assert_true(propagator.advance(simulation, 100.0 * period))

	var final_separation := body2.position.sub(body1.position)
	var final_relative_velocity := body2.velocity.sub(body1.velocity)
	assert_lt(final_separation.distance_to(initial_separation) / distance, 1e-6)
	assert_lt(final_relative_velocity.distance_to(initial_relative_velocity) / relative_speed, 1e-6)
	var expected_com := initial_com.add_scaled(initial_com_velocity, simulation.time_s)
	assert_lt(simulation.center_of_mass().distance_to(expected_com), 1e-3)
	assert_lt(simulation.center_of_mass_drift_m(), 1e-3)
	assert_lt(simulation.linear_momentum_relative_error(), 1e-10)
	assert_lt(simulation.relative_energy_drift(), 1e-9)


func test_vessel_is_propagated_on_rails_around_moving_primary_in_earth_moon_binary() -> void:
	var scenario := ScenarioLoader.load_file("res://data/scenarios/earth_moon_lab.json").scenario
	var simulation := scenario.build_simulation()
	var dt := 60_000.0
	var earth := simulation.bodies[0]
	var moon := simulation.bodies[1]
	var satellite := simulation.vessels[0]
	var earth_initial := FrameState.new(earth.position, earth.velocity)
	var moon_initial := FrameState.new(moon.position, moon.velocity)
	var satellite_initial_relative := ReferenceFrames.to_body_centered(
		FrameState.new(satellite.position, satellite.velocity), earth
	)
	var moon_initial_relative := ReferenceFrames.to_body_centered(moon_initial, earth)
	var propagator := KeplerCoastPropagator.new()

	assert_true(propagator.advance(simulation, dt))

	var expected_binary := KeplerPropagator.propagate(
		moon_initial_relative.position,
		moon_initial_relative.velocity,
		PhysicalConstants.G * (earth.mass_kg + moon.mass_kg),
		dt
	)
	var expected_satellite := KeplerPropagator.propagate(
		satellite_initial_relative.position,
		satellite_initial_relative.velocity,
		earth.standard_gravitational_parameter(),
		dt
	)
	assert_true(expected_binary.is_ok() and expected_satellite.is_ok())

	var actual_moon_relative := ReferenceFrames.relative_to(
		FrameState.new(moon.position, moon.velocity), FrameState.new(earth.position, earth.velocity)
	)
	assert_lt(
		actual_moon_relative.position.distance_to(expected_binary.state.position) / moon_initial_relative.position.length(),
		1e-9
	)
	var actual_satellite_relative := ReferenceFrames.to_body_centered(
		FrameState.new(satellite.position, satellite.velocity), earth
	)
	assert_lt(
		actual_satellite_relative.position.distance_to(expected_satellite.state.position) / satellite_initial_relative.position.length(),
		1e-9
	)
	var fresh_acceleration := simulation.gravity_field.acceleration_at(satellite.position, simulation.bodies)
	assert_lt(satellite.acceleration.distance_to(fresh_acceleration), 1e-12,
		"acceleration cache must be refreshed before a possible return to live stepping")
	assert_almost_eq(simulation.time_s, dt, 1e-9)


func test_fixed_primary_with_dynamic_second_body_uses_only_fixed_primary_mu() -> void:
	var primary := CelestialBodyState.new(
		"anchor", "Anchor", 5.0e20, 1_000.0, Vec2d.zero(), Vec2d.zero(), true
	)
	var distance := 100_000.0
	var fixed_mu := PhysicalConstants.G * primary.mass_kg
	var speed := sqrt(fixed_mu / distance)
	var companion := CelestialBodyState.new(
		"companion", "Companion", 2.0e20, 1_000.0,
		Vec2d.new(distance, 0.0), Vec2d.new(0.0, speed), false
	)
	var bodies: Array[CelestialBodyState] = [primary, companion]
	var vessels: Array[VesselState] = []
	var simulation := Simulation.new(bodies, vessels, 1.0)
	var half_period := PI * sqrt(distance * distance * distance / fixed_mu)
	var propagator := KeplerCoastPropagator.new()

	assert_true(propagator.advance(simulation, half_period))

	assert_true(primary.position.is_zero_approx())
	assert_lt(companion.position.distance_to(Vec2d.new(-distance, 0.0)), distance * 1e-6)
	assert_lt(companion.velocity.distance_to(Vec2d.new(0.0, -speed)), speed * 1e-6)


func test_three_body_system_is_not_supported_and_state_stays_unchanged() -> void:
	var earth := _earth_fixed()
	var bodies: Array[CelestialBodyState] = [
		earth,
		CelestialBodyState.new("moon", "Ay", 7.342e22, 1_737_400.0, Vec2d.new(384_400_000.0, 0.0), Vec2d.zero(), true),
		CelestialBodyState.new("sun", "Güneş", 1.9885e30, 696_340_000.0, Vec2d.new(1.0e11, 0.0), Vec2d.zero(), true),
	]
	var vessels: Array[VesselState] = [_circular_vessel(earth, 13_629_000.0)]
	var simulation := Simulation.new(bodies, vessels, 1.0)
	var time_before := simulation.time_s
	var position_before := simulation.vessels[0].position
	var propagator := KeplerCoastPropagator.new()

	assert_false(propagator.supports(simulation))
	assert_false(propagator.advance(simulation, 1000.0))
	assert_almost_eq(simulation.time_s, time_before, 1e-12)
	assert_true(simulation.vessels[0].position.equals(position_before))


func test_negative_delta_time_reverses_the_analytic_advance() -> void:
	var earth := _earth_fixed()
	var bodies: Array[CelestialBodyState] = [earth]
	var vessels: Array[VesselState] = [_circular_vessel(earth, 13_629_000.0, 0.7)]
	var simulation := Simulation.new(bodies, vessels, 1.0)
	var initial_position := simulation.vessels[0].position
	var initial_velocity := simulation.vessels[0].velocity
	var propagator := KeplerCoastPropagator.new()

	assert_true(propagator.advance(simulation, 123_456.0))
	assert_true(propagator.advance(simulation, -123_456.0))

	assert_almost_eq(simulation.time_s, 0.0, 1e-6)
	assert_lt(simulation.vessels[0].position.distance_to(initial_position) / initial_position.length(), 1e-6)
	assert_lt(simulation.vessels[0].velocity.distance_to(initial_velocity) / initial_velocity.length(), 1e-6)


func test_failed_vessel_propagation_is_atomic_and_does_not_mutate_state() -> void:
	var earth := _earth_fixed()
	var valid_vessel := _circular_vessel(earth, 13_629_000.0)
	var invalid_vessel := VesselState.new("broken", "Broken", earth.position, Vec2d.new(1.0, 0.0), null, "earth")
	var bodies: Array[CelestialBodyState] = [earth]
	var vessels: Array[VesselState] = [valid_vessel, invalid_vessel]
	var simulation := Simulation.new(bodies, vessels, 1.0)
	var valid_before := valid_vessel.position
	var propagator := KeplerCoastPropagator.new()

	assert_false(propagator.advance(simulation, 60.0))
	assert_almost_eq(simulation.time_s, 0.0, 1e-12)
	assert_true(valid_vessel.position.equals(valid_before))
