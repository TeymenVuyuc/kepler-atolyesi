extends GutTest
## Long-horizon check of the combined gravity + Velocity Verlet simulation.

const EARTH_MASS_KG := 5.9722e24
const EARTH_RADIUS_M := 6.371e6
const START_ALTITUDE_M := 12_000_000.0
const FIXED_DT_S := 1.0
const ORBIT_COUNT := 10

const MAX_RELATIVE_ENERGY_DRIFT := 1e-4
const MAX_RELATIVE_POSITION_ERROR := 1e-3


func _build_circular_orbit_simulation() -> Simulation:
	var bodies: Array[CelestialBodyState] = [
		CelestialBodyState.new("earth", "Earth", EARTH_MASS_KG, EARTH_RADIUS_M, Vec2d.zero(), Vec2d.zero(), true),
	]
	var radius := EARTH_RADIUS_M + START_ALTITUDE_M
	var speed := sqrt(PhysicalConstants.G * EARTH_MASS_KG / radius)
	var vessels: Array[VesselState] = [
		VesselState.new("satellite", "Test Satellite", Vec2d.new(radius, 0.0), Vec2d.new(0.0, speed)),
	]
	return Simulation.new(bodies, vessels, FIXED_DT_S)


func test_ten_circular_orbits_conserve_energy_and_stay_on_orbit() -> void:
	var simulation := _build_circular_orbit_simulation()
	var vessel := simulation.vessels[0]
	var initial_radius := vessel.position.length()
	var initial_energy := simulation.specific_energy_of(vessel)
	var orbital_period_s := TAU * initial_radius / vessel.velocity.length()
	var steps_for_ten_orbits := int(round(ORBIT_COUNT * orbital_period_s / FIXED_DT_S))

	simulation.advance_steps(steps_for_ten_orbits)

	var final_energy := simulation.specific_energy_of(vessel)
	var relative_energy_drift := absf((final_energy - initial_energy) / initial_energy)
	var relative_radius_error := absf(vessel.position.length() - initial_radius) / initial_radius
	var relative_position_error := vessel.position.distance_to(Vec2d.new(initial_radius, 0.0)) / initial_radius

	assert_lt(relative_energy_drift, MAX_RELATIVE_ENERGY_DRIFT, "relative specific-energy drift")
	assert_lt(relative_radius_error, MAX_RELATIVE_POSITION_ERROR, "relative orbital radius error")
	assert_lt(relative_position_error, MAX_RELATIVE_POSITION_ERROR, "relative position error after 10 orbits")
