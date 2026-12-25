class_name VelocityVerletIntegrator
extends RefCounted
## Symplectic kick-drift-kick Velocity Verlet integrator for point masses.
##
## vessel.acceleration must hold the acceleration at the current position before
## step() is called. Simulation initializes it; each step refreshes it at the
## new position. Symplectic integrators keep orbital energy error bounded over
## long coast arcs, unlike naive forward Euler.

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
