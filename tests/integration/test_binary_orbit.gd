extends GutTest
## Long-horizon N-body check: a compact circular binary integrated with
## Velocity Verlet for 100 orbits. Parameters are chosen so T/dt is about 450:
## the symplectic energy error and the O(dt^2) phase error stay comfortably
## below the test thresholds while 100 orbits remain fast to test.

const M1 := 1.0e20
const M2 := 2.0e20
const DISTANCE := 50_000.0
const FIXED_DT_S := 1.1
const ORBIT_COUNT := 100

const MAX_RELATIVE_ENERGY_DRIFT := 5e-4
const MAX_RELATIVE_ORBIT_PERIOD_ERROR := 1e-4
const MAX_RELATIVE_RADIUS_ERROR := 1e-3
const MAX_MOMENTUM_RELATIVE_ERROR := 1e-10


func _make_binary() -> Simulation:
	var total_mass := M1 + M2
	var relative_speed := sqrt(PhysicalConstants.G * total_mass / DISTANCE)
	var radius1 := DISTANCE * M2 / total_mass
	var radius2 := DISTANCE * M1 / total_mass
	var body1 := CelestialBodyState.new(
		"primary", "Primary", M1, 1_000.0,
		Vec2d.new(-radius1, 0.0),
		Vec2d.new(0.0, -relative_speed * M2 / total_mass),
		false
	)
	var body2 := CelestialBodyState.new(
		"secondary", "Secondary", M2, 1_000.0,
		Vec2d.new(radius2, 0.0),
		Vec2d.new(0.0, relative_speed * M1 / total_mass),
		false
	)
	var bodies: Array[CelestialBodyState] = [body1, body2]
	var vessels: Array[VesselState] = []
	return Simulation.new(bodies, vessels, FIXED_DT_S)


func _relative_angle(simulation: Simulation) -> float:
	var delta := simulation.bodies[1].position.sub(simulation.bodies[0].position)
	return atan2(delta.y, delta.x)


func test_hundred_circular_orbits_conserve_energy_momentum_and_kepler_period() -> void:
	var simulation := _make_binary()
	var analytic_period_s := TAU * sqrt(DISTANCE * DISTANCE * DISTANCE / (
		PhysicalConstants.G * (M1 + M2)
	))
	var target_angle := ORBIT_COUNT * TAU
	var max_relative_energy_drift := 0.0
	var max_relative_radius_error := 0.0

	var previous_angle := _relative_angle(simulation)
	var unwrapped_angle := 0.0
	var previous_time := 0.0
	var crossing_time := -1.0
	var safety_step_limit := int(ceil(ORBIT_COUNT * analytic_period_s / FIXED_DT_S * 1.2))

	for _step_index in range(safety_step_limit):
		simulation.step()
		var current_angle := _relative_angle(simulation)
		var angle_delta := current_angle - previous_angle
		while angle_delta <= -PI:
			angle_delta += TAU
		while angle_delta > PI:
			angle_delta -= TAU

		if unwrapped_angle + angle_delta >= target_angle and angle_delta > 0.0:
			var fraction := (target_angle - unwrapped_angle) / angle_delta
			crossing_time = previous_time + fraction * FIXED_DT_S
			break

		unwrapped_angle += angle_delta
		previous_angle = current_angle
		previous_time = simulation.time_s

		var relative_radius := simulation.bodies[1].position.distance_to(simulation.bodies[0].position)
		max_relative_radius_error = maxf(
			max_relative_radius_error, absf(relative_radius - DISTANCE) / DISTANCE
		)
		max_relative_energy_drift = maxf(
			max_relative_energy_drift, absf(simulation.relative_energy_drift())
		)

	assert_gt(crossing_time, 0.0, "the relative orbit must complete 100 turns within the step budget")

	var measured_period_s := crossing_time / float(ORBIT_COUNT)
	var relative_period_error := absf(measured_period_s - analytic_period_s) / analytic_period_s

	assert_lt(relative_period_error, MAX_RELATIVE_ORBIT_PERIOD_ERROR,
		"measured period %.9f s vs analytic %.9f s" % [measured_period_s, analytic_period_s])
	assert_lt(max_relative_energy_drift, MAX_RELATIVE_ENERGY_DRIFT,
		"max relative energy drift over 100 orbits")
	assert_lt(absf(simulation.relative_energy_drift()), MAX_RELATIVE_ENERGY_DRIFT)
	assert_lt(max_relative_radius_error, MAX_RELATIVE_RADIUS_ERROR,
		"max relative separation error over 100 orbits")
	assert_lt(simulation.linear_momentum_relative_error(), MAX_MOMENTUM_RELATIVE_ERROR)
	assert_lt(simulation.center_of_mass_drift_m(), 1e-3)
