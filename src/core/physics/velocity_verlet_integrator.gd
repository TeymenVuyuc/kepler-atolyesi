class_name VelocityVerletIntegrator
extends RefCounted
## Symplectic kick-drift-kick Velocity Verlet integrator.
##
## Bodies and vessels must hold their acceleration at the current position
## before a step. Simulation initializes those caches; each step refreshes them
## at the new positions. step_system() advances massive dynamic bodies and
## massless test vessels together. step() remains available for advancing a
## single vessel in a prescribed (fixed) field. Symplectic integrators keep
## orbital energy error bounded over long coast arcs, unlike forward Euler.

func step_system(
	bodies: Array[CelestialBodyState],
	vessels: Array[VesselState],
	dt_s: float,
	gravity: GravityField
) -> void:
	var half_dt := 0.5 * dt_s
	var half_dt_squared := 0.5 * dt_s * dt_s

	# Drift: positions advance using accelerations at the old positions.
	for body in bodies:
		if body.is_fixed:
			continue
		body.position = (
			body.position
			.add_scaled(body.velocity, dt_s)
			.add_scaled(body.acceleration, half_dt_squared)
		)
	for vessel in vessels:
		vessel.position = (
			vessel.position
			.add_scaled(vessel.velocity, dt_s)
			.add_scaled(vessel.acceleration, half_dt_squared)
		)

	# New forces are evaluated after every position has moved.
	var new_body_accelerations := gravity.accelerations_for_bodies(bodies)

	# Kick: velocities use the average of old and new accelerations.
	for body_index in range(bodies.size()):
		var body := bodies[body_index]
		if body.is_fixed:
			body.acceleration = Vec2d.zero()
			continue
		var new_acceleration := new_body_accelerations[body_index]
		body.velocity = body.velocity.add_scaled(
			body.acceleration.add(new_acceleration),
			half_dt
		)
		body.acceleration = new_acceleration

	for vessel in vessels:
		var new_acceleration := gravity.acceleration_at(vessel.position, bodies)
		vessel.velocity = vessel.velocity.add_scaled(
			vessel.acceleration.add(new_acceleration),
			half_dt
		)
		vessel.acceleration = new_acceleration


func step(
	vessel: VesselState,
	bodies: Array[CelestialBodyState],
	dt_s: float,
	gravity: GravityField
) -> void:
	var half_dt := 0.5 * dt_s
	var half_dt_squared := 0.5 * dt_s * dt_s

	vessel.position = (
		vessel.position
		.add_scaled(vessel.velocity, dt_s)
		.add_scaled(vessel.acceleration, half_dt_squared)
	)

	var new_acceleration := gravity.acceleration_at(vessel.position, bodies)
	vessel.velocity = vessel.velocity.add_scaled(
		vessel.acceleration.add(new_acceleration),
		half_dt
	)
	vessel.acceleration = new_acceleration
