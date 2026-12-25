class_name GravityField
extends RefCounted
## Newtonian point-mass gravity for test particles and massive bodies.
##
## acceleration_at() evaluates the field of all bodies at an arbitrary point
## (a massless vessel). accelerations_for_bodies() evaluates the mutual
## pairwise acceleration of the massive bodies themselves. Contributions
## closer than MIN_DISTANCE_M are skipped so coincident positions can never
## produce NaN or infinity; collision handling arrives in Phase 21.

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


func accelerations_for_bodies(bodies: Array[CelestialBodyState]) -> Array[Vec2d]:
	## Mutual accelerations aligned with bodies. Fixed bodies always receive
	## zero acceleration, but their mass still attracts dynamic bodies.
	var accelerations: Array[Vec2d] = []
	accelerations.resize(bodies.size())
	for index in range(bodies.size()):
		accelerations[index] = Vec2d.zero()

	for first_index in range(bodies.size()):
		for second_index in range(first_index + 1, bodies.size()):
			var first := bodies[first_index]
			var second := bodies[second_index]
			var separation := second.position.sub(first.position)
			var distance_squared := separation.length_squared()
			if distance_squared < MIN_DISTANCE_M * MIN_DISTANCE_M:
				continue
			var inverse_distance := 1.0 / sqrt(distance_squared)
			var inverse_cube := inverse_distance / distance_squared
			var pair_factor := PhysicalConstants.G * inverse_cube
			if not first.is_fixed:
				accelerations[first_index] = accelerations[first_index].add(
					separation.scale(pair_factor * second.mass_kg)
				)
			if not second.is_fixed:
				accelerations[second_index] = accelerations[second_index].sub(
					separation.scale(pair_factor * first.mass_kg)
				)
	return accelerations


func specific_potential_at(position: Vec2d, bodies: Array[CelestialBodyState]) -> float:
	## Gravitational potential energy per unit mass (J/kg). Zero at infinity.
	var potential := 0.0
	for body in bodies:
		var distance := position.distance_to(body.position)
		if distance < MIN_DISTANCE_M:
			continue
		potential -= PhysicalConstants.G * body.mass_kg / distance
	return potential


func pairwise_potential_energy_j(bodies: Array[CelestialBodyState]) -> float:
	## Total gravitational potential energy of the massive bodies (J).
	## Each unordered pair is counted exactly once.
	var energy := 0.0
	for first_index in range(bodies.size()):
		for second_index in range(first_index + 1, bodies.size()):
			var distance := bodies[first_index].position.distance_to(bodies[second_index].position)
			if distance < MIN_DISTANCE_M:
				continue
			energy -= (
				PhysicalConstants.G
				* bodies[first_index].mass_kg
				* bodies[second_index].mass_kg
				/ distance
			)
	return energy
