extends GutTest

const M1 := 1.0e20
const M2 := 2.0e20
const DISTANCE := 50_000.0


func _make_binary(
	common_velocity: Vec2d = null,
	dt_s: float = 1.0,
	body1_fixed: bool = false,
	body2_fixed: bool = false
) -> Simulation:
	var drift := Vec2d.zero() if common_velocity == null else common_velocity
	var total_mass := M1 + M2
	var relative_speed := sqrt(PhysicalConstants.G * total_mass / DISTANCE)
	var radius1 := DISTANCE * M2 / total_mass
	var radius2 := DISTANCE * M1 / total_mass
	var body1 := CelestialBodyState.new(
		"primary", "Primary", M1, 1_000.0,
		Vec2d.new(-radius1, 0.0),
		drift.add(Vec2d.new(0.0, -relative_speed * M2 / total_mass)),
		body1_fixed
	)
	var body2 := CelestialBodyState.new(
		"secondary", "Secondary", M2, 1_000.0,
		Vec2d.new(radius2, 0.0),
		drift.add(Vec2d.new(0.0, relative_speed * M1 / total_mass)),
		body2_fixed
	)
	var bodies: Array[CelestialBodyState] = [body1, body2]
	var vessels: Array[VesselState] = []
	return Simulation.new(bodies, vessels, dt_s)


func test_dynamic_bodies_move_under_mutual_gravity() -> void:
	var simulation := _make_binary()
	var initial_position_1 := simulation.bodies[0].position
	var initial_position_2 := simulation.bodies[1].position

	simulation.advance_steps(200)

	assert_gt(simulation.bodies[0].position.distance_to(initial_position_1), 1.0)
	assert_gt(simulation.bodies[1].position.distance_to(initial_position_2), 1.0)
	assert_gt(simulation.bodies[0].acceleration.length(), 0.0)
	assert_gt(simulation.bodies[1].acceleration.length(), 0.0)


func test_fixed_body_stays_put_while_dynamic_body_falls_toward_it() -> void:
	var anchor := CelestialBodyState.new("anchor", "Anchor", 5.0e20, 1_000.0, Vec2d.zero(), Vec2d.zero(), true)
	var faller := CelestialBodyState.new("faller", "Faller", 2.0e20, 1_000.0, Vec2d.new(100_000.0, 0.0), Vec2d.zero(), false)
	var bodies: Array[CelestialBodyState] = [anchor, faller]
	var vessels: Array[VesselState] = []
	var simulation := Simulation.new(bodies, vessels, 1.0)

	simulation.advance_steps(50)

	assert_true(anchor.position.is_zero_approx(), "fixed body must not drift")
	assert_true(anchor.acceleration.is_zero_approx(), "fixed body must not store acceleration")
	assert_lt(faller.position.x, 100_000.0, "dynamic body must be pulled toward the fixed body")
	assert_lt(faller.velocity.x, 0.0)


func test_momentum_relative_error_is_below_1e_10_after_10000_steps() -> void:
	var simulation := _make_binary()

	simulation.advance_steps(10_000)

	assert_lt(simulation.linear_momentum_relative_error(), 1e-10)
	assert_lt(simulation.linear_momentum_drift_ns(), 1e-10 * simulation.initial_momentum_scale_ns)


func test_barycenter_moves_uniformly_when_total_momentum_is_nonzero() -> void:
	var drift_velocity := Vec2d.new(3.0, -2.0)
	var simulation := _make_binary(drift_velocity, 1.0)
	var initial_com := simulation.center_of_mass()
	var initial_com_velocity := simulation.center_of_mass_velocity()

	simulation.advance_steps(5_000)

	var expected_com := initial_com.add_scaled(initial_com_velocity, simulation.time_s)
	assert_lt(simulation.center_of_mass().distance_to(expected_com), 1e-3)
	assert_lt(simulation.center_of_mass_drift_m(), 1e-3)
	assert_lt(simulation.linear_momentum_relative_error(), 1e-10)


func test_initial_diagnostics_match_circular_binary_analytic_values() -> void:
	var simulation := _make_binary()
	var expected_energy := -PhysicalConstants.G * M1 * M2 / (2.0 * DISTANCE)

	assert_almost_eq(simulation.total_mass_kg(), M1 + M2, 1e-6)
	assert_lt(simulation.center_of_mass().length(), 1e-6)
	assert_lt(simulation.center_of_mass_velocity().length(), 1e-12)
	assert_lt(simulation.total_momentum().length(), 1e-3)
	assert_almost_eq(simulation.total_energy_j(), expected_energy, absf(expected_energy) * 1e-9)
	assert_almost_eq(simulation.initial_total_energy_j, expected_energy, absf(expected_energy) * 1e-9)
	assert_almost_eq(simulation.relative_energy_drift(), 0.0, 1e-15)


func test_total_energy_is_kinetic_plus_pairwise_potential() -> void:
	var simulation := _make_binary()
	var kinetic := 0.0
	for body in simulation.bodies:
		kinetic += 0.5 * body.mass_kg * body.velocity.length_squared()

	assert_almost_eq(simulation.total_kinetic_energy_j(), kinetic, absf(kinetic) * 1e-12)
	assert_lt(simulation.total_potential_energy_j(), 0.0)
	assert_almost_eq(
		simulation.total_energy_j(),
		simulation.total_kinetic_energy_j() + simulation.total_potential_energy_j(),
		absf(simulation.total_energy_j()) * 1e-12
	)


func test_relative_energy_drift_method_reports_fractional_change() -> void:
	var simulation := _make_binary()
	var initial_energy := simulation.total_energy_j()
	simulation.advance_steps(500)
	var expected := (simulation.total_energy_j() - initial_energy) / absf(initial_energy)

	assert_almost_eq(simulation.relative_energy_drift(), expected, 1e-15)
	assert_almost_eq(simulation.energy_drift_j(), simulation.total_energy_j() - initial_energy, 1e-6)
