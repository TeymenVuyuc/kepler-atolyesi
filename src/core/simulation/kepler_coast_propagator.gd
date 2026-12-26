class_name KeplerCoastPropagator
extends RefCounted
## Analytic coast propagation for Phase 4.
##
## Supported systems have one or two massive bodies:
## - One body: a fixed body stays put; a free dynamic body moves uniformly.
## - Two bodies: their relative motion is propagated with universal-variable
##   Kepler propagation. A fixed primary uses mu = G*m_primary; two dynamic
##   bodies use mu = G*(m1+m2) and keep their barycenter moving uniformly.
## Vessels are massless and coast on osculating conics around their primary
## body using mu = G*M_primary, added to the primary's propagated state. In a
## two-body binary this intentionally ignores third-body perturbations while on
## rails (the "coast" approximation documented in docs/architecture.md);
## Phase 7 will replace it with patched-conic SOI transitions.
##
## advance() is atomic: if any propagation fails, neither bodies, vessels nor
## time are modified. It does not touch Simulation.step_count, which counts
## fixed live steps only. After committing it refreshes acceleration caches.

const MAX_SUPPORTED_BODIES := 2


func supports(simulation: Simulation) -> bool:
	return (
		simulation != null
		and simulation.bodies.size() >= 1
		and simulation.bodies.size() <= MAX_SUPPORTED_BODIES
	)


func advance(simulation: Simulation, delta_time_s: float) -> bool:
	if not supports(simulation) or not is_finite(delta_time_s):
		return false
	if delta_time_s == 0.0:
		return true

	var bodies := simulation.bodies
	var new_body_positions: Array[Vec2d] = []
	var new_body_velocities: Array[Vec2d] = []
	for body in bodies:
		new_body_positions.append(body.position)
		new_body_velocities.append(body.velocity)

	if bodies.size() == 1:
		var only_body := bodies[0]
		if not only_body.is_fixed:
			new_body_positions[0] = only_body.position.add_scaled(only_body.velocity, delta_time_s)
	elif bodies.size() == 2:
		if not _propagate_body_pair(bodies, delta_time_s, new_body_positions, new_body_velocities):
			return false

	var new_vessel_positions: Array[Vec2d] = []
	var new_vessel_velocities: Array[Vec2d] = []
	for vessel in simulation.vessels:
		var primary_index := _primary_index_for_vessel(bodies, vessel)
		var primary := bodies[primary_index]
		var primary_old := FrameState.new(primary.position, primary.velocity)
		var primary_new := FrameState.new(
			new_body_positions[primary_index], new_body_velocities[primary_index]
		)
		var relative_old := ReferenceFrames.relative_to(
			FrameState.new(vessel.position, vessel.velocity), primary_old
		)
		var result := KeplerPropagator.propagate(
			relative_old.position,
			relative_old.velocity,
			PhysicalConstants.G * primary.mass_kg,
			delta_time_s
		)
		if not result.is_ok():
			return false
		var propagated := ReferenceFrames.to_inertial(result.state, primary_new)
		new_vessel_positions.append(propagated.position)
		new_vessel_velocities.append(propagated.velocity)

	# Commit only after every body and vessel succeeded.
	for body_index in range(bodies.size()):
		bodies[body_index].position = new_body_positions[body_index]
		bodies[body_index].velocity = new_body_velocities[body_index]
	for vessel_index in range(simulation.vessels.size()):
		simulation.vessels[vessel_index].position = new_vessel_positions[vessel_index]
		simulation.vessels[vessel_index].velocity = new_vessel_velocities[vessel_index]
	simulation.time_s += delta_time_s
	simulation.refresh_accelerations()
	return true


func _propagate_body_pair(
	bodies: Array[CelestialBodyState],
	delta_time_s: float,
	new_positions: Array[Vec2d],
	new_velocities: Array[Vec2d]
) -> bool:
	var first := bodies[0]
	var second := bodies[1]
	if first.is_fixed and second.is_fixed:
		return true
	if first.is_fixed:
		return _propagate_moving_relative_to_fixed(
			first, second, delta_time_s, 1, new_positions, new_velocities
		)
	if second.is_fixed:
		return _propagate_moving_relative_to_fixed(
			second, first, delta_time_s, 0, new_positions, new_velocities
		)

	var total_mass := first.mass_kg + second.mass_kg
	if total_mass <= 0.0:
		return false
	var relative := FrameState.new(
		second.position.sub(first.position),
		second.velocity.sub(first.velocity)
	)
	var barycenter := ReferenceFrames.barycenter(bodies)
	var result := KeplerPropagator.propagate(
		relative.position,
		relative.velocity,
		PhysicalConstants.G * total_mass,
		delta_time_s
	)
	if not result.is_ok():
		return false
	var new_barycenter_position := barycenter.position.add_scaled(barycenter.velocity, delta_time_s)
	var first_fraction := second.mass_kg / total_mass
	var second_fraction := first.mass_kg / total_mass
	new_positions[0] = new_barycenter_position.sub(result.state.position.scale(first_fraction))
	new_positions[1] = new_barycenter_position.add(result.state.position.scale(second_fraction))
	new_velocities[0] = barycenter.velocity.sub(result.state.velocity.scale(first_fraction))
	new_velocities[1] = barycenter.velocity.add(result.state.velocity.scale(second_fraction))
	return true


func _propagate_moving_relative_to_fixed(
	fixed_body: CelestialBodyState,
	moving_body: CelestialBodyState,
	delta_time_s: float,
	moving_index: int,
	new_positions: Array[Vec2d],
	new_velocities: Array[Vec2d]
) -> bool:
	var relative := FrameState.new(
		moving_body.position.sub(fixed_body.position),
		moving_body.velocity.sub(fixed_body.velocity)
	)
	var result := KeplerPropagator.propagate(
		relative.position,
		relative.velocity,
		PhysicalConstants.G * fixed_body.mass_kg,
		delta_time_s
	)
	if not result.is_ok():
		return false
	new_positions[moving_index] = fixed_body.position.add(result.state.position)
	new_velocities[moving_index] = fixed_body.velocity.add(result.state.velocity)
	return true


func _primary_index_for_vessel(
	bodies: Array[CelestialBodyState],
	vessel: VesselState
) -> int:
	for index in range(bodies.size()):
		if bodies[index].id == vessel.primary_body_id:
			return index
	return 0
