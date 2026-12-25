class_name GravityField
extends RefCounted
## Newtonian point-mass gravity. Phase 1 treats all bodies as fixed primaries.
##
## Contributions from bodies closer than MIN_DISTANCE_M are skipped so that a
## coincident position can never produce NaN or infinity. Collision handling is
## introduced in a later phase.

const MIN_DISTANCE_M: float = 1.0


func acceleration_at(position: Vec2d, bodies: Array[CelestialBodyState]) -> Vec2d:
	var acceleration := Vec2d.zero()
	for body in bodies:
		var toward_body := body.position.sub(position)
		var distance_squared := toward_body.length_squared()
		if distance_squared < MIN_DISTANCE_M * MIN_DISTANCE_M:
			continue
		var inverse_distance := 1.0 / sqrt(distance_squared)
		var inverse_cube := inverse_distance / distance_squared
		acceleration = acceleration.add(
			toward_body.scale(PhysicalConstants.G * body.mass_kg * inverse_cube)
		)
	return acceleration


func specific_potential_at(position: Vec2d, bodies: Array[CelestialBodyState]) -> float:
	## Gravitational potential energy per unit mass (J/kg). Zero at infinity.
	var potential := 0.0
	for body in bodies:
		var distance := position.distance_to(body.position)
		if distance < MIN_DISTANCE_M:
			continue
		potential -= PhysicalConstants.G * body.mass_kg / distance
	return potential
