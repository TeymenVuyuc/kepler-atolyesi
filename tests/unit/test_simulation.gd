extends GutTest

const EARTH_MASS_KG := 5.9722e24
const EARTH_RADIUS_M := 6.371e6
const START_ALTITUDE_M := 12_000_000.0
const FIXED_DT_S := 1.0


func _make_simulation() -> Simulation:
	var bodies: Array[CelestialBodyState] = [
		CelestialBodyState.new("earth", "Earth", EARTH_MASS_KG, EARTH_RADIUS_M, Vec2d.zero(), Vec2d.zero(), true),
	]
	var radius := EARTH_RADIUS_M + START_ALTITUDE_M
	var speed := sqrt(PhysicalConstants.G * EARTH_MASS_KG / radius)
	var vessels: Array[VesselState] = [
		VesselState.new("satellite", "Test Satellite", Vec2d.new(radius, 0.0), Vec2d.new(0.0, speed)),
	]
	return Simulation.new(bodies, vessels, FIXED_DT_S)


func test_initialization_computes_gravity_acceleration_for_every_vessel() -> void:
	var simulation := _make_simulation()
	var vessel := simulation.vessels[0]

	assert_lt(vessel.acceleration.x, 0.0)
	assert_almost_eq(vessel.acceleration.y, 0.0, 1e-9)
	assert_almost_eq(vessel.acceleration.length(), vessel.velocity.length_squared() / vessel.position.length(), 1e-9)


func test_fixed_steps_advance_clock_and_step_counter() -> void:
	var simulation := _make_simulation()

	simulation.step()
	simulation.advance_steps(9)

	assert_eq(simulation.step_count, 10)
	assert_almost_eq(simulation.time_s, 10.0, 1e-12)
	assert_almost_eq(simulation.vessels[0].position.length(), EARTH_RADIUS_M + START_ALTITUDE_M, 50_000.0)


func test_circular_orbit_specific_energy_is_minus_v_squared_over_two() -> void:
	var simulation := _make_simulation()
	var vessel := simulation.vessels[0]

	var energy := simulation.specific_energy_of(vessel)

	assert_almost_eq(energy, -0.5 * vessel.velocity.length_squared(), 1e-3)
	assert_lt(energy, 0.0, "a bound orbit has negative specific energy")


func test_negative_step_count_is_ignored() -> void:
	var simulation := _make_simulation()

	simulation.advance_steps(-5)

	assert_eq(simulation.step_count, 0)
	assert_almost_eq(simulation.time_s, 0.0, 1e-12)


func test_two_identical_runs_are_bit_for_bit_deterministic() -> void:
	var first := _make_simulation()
	var second := _make_simulation()

	first.advance_steps(3000)
	second.advance_steps(3000)

	assert_true(first.vessels[0].position.equals(second.vessels[0].position))
	assert_true(first.vessels[0].velocity.equals(second.vessels[0].velocity))
	assert_eq(first.step_count, second.step_count)
	assert_almost_eq(first.time_s, second.time_s, 1e-12)
