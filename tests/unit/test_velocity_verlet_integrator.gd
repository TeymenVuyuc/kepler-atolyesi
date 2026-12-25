extends GutTest


class ConstantGravity extends GravityField:
	var constant_acceleration: Vec2d

	func _init(acceleration: Vec2d) -> void:
		constant_acceleration = acceleration

	func acceleration_at(_position: Vec2d, _bodies: Array[CelestialBodyState]) -> Vec2d:
		return constant_acceleration


func test_constant_acceleration_matches_exact_kinematics_over_many_steps() -> void:
	var gravity := ConstantGravity.new(Vec2d.new(0.0, -10.0))
	var bodies: Array[CelestialBodyState] = []
	var vessel := VesselState.new("probe", "Probe", Vec2d.zero(), Vec2d.new(3.0, 4.0), Vec2d.new(0.0, -10.0))
	var integrator := VelocityVerletIntegrator.new()
	var dt := 0.5

	for step_index in range(4):
		integrator.step(vessel, bodies, dt, gravity)

	# Exact solution after t = 2 s: p = p0 + v0*t + 0.5*a*t^2, v = v0 + a*t
	assert_almost_eq(vessel.position.x, 6.0, 1e-12)
	assert_almost_eq(vessel.position.y, -12.0, 1e-12)
	assert_almost_eq(vessel.velocity.x, 3.0, 1e-12)
	assert_almost_eq(vessel.velocity.y, -16.0, 1e-12)
	assert_almost_eq(vessel.acceleration.x, 0.0, 1e-12)
	assert_almost_eq(vessel.acceleration.y, -10.0, 1e-12)


func test_integrator_queries_gravity_at_the_new_position() -> void:
	var gravity := GravityField.new()
	var bodies: Array[CelestialBodyState] = [
		CelestialBodyState.new("earth", "Earth", 5.9722e24, 6.371e6, Vec2d.zero(), Vec2d.zero(), true),
	]
	var radius := 6.371e6 + 1.0e6
	var speed := sqrt(PhysicalConstants.G * bodies[0].mass_kg / radius)
	var vessel := VesselState.new("probe", "Probe", Vec2d.new(radius, 0.0), Vec2d.new(0.0, speed))
	vessel.acceleration = gravity.acceleration_at(vessel.position, bodies)
	var integrator := VelocityVerletIntegrator.new()

	integrator.step(vessel, bodies, 1.0, gravity)
	var expected_acceleration := gravity.acceleration_at(vessel.position, bodies)

	assert_almost_eq(vessel.acceleration.x, expected_acceleration.x, 1e-12)
	assert_almost_eq(vessel.acceleration.y, expected_acceleration.y, 1e-12)
