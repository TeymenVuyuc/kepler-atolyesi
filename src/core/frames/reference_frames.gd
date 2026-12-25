class_name ReferenceFrames
extends RefCounted
## Pure transformations between the simulation's inertial frame and other
## non-rotating inertial frames.
##
## Two derived frames are supported in Phase 2:
## - body-centered: origin at a body's centre, same inertial axes.
## - barycentric: origin at the mass-weighted centre of mass of the bodies,
##   same inertial axes.
## Rotating surface frames arrive with launch sites in a later phase.

static func barycenter(bodies: Array[CelestialBodyState]) -> FrameState:
	var total_mass := 0.0
	var weighted_position := Vec2d.zero()
	var weighted_velocity := Vec2d.zero()
	for body in bodies:
		total_mass += body.mass_kg
		weighted_position = weighted_position.add_scaled(body.position, body.mass_kg)
		weighted_velocity = weighted_velocity.add_scaled(body.velocity, body.mass_kg)
	if total_mass <= 0.0:
		return FrameState.new()
	return FrameState.new(
		weighted_position.scale(1.0 / total_mass),
		weighted_velocity.scale(1.0 / total_mass)
	)


static func at_body(body: CelestialBodyState) -> FrameState:
	return FrameState.new(body.position, body.velocity)


static func relative_to(inertial: FrameState, origin: FrameState) -> FrameState:
	return FrameState.new(
		inertial.position.sub(origin.position),
		inertial.velocity.sub(origin.velocity)
	)


static func to_inertial(relative: FrameState, origin: FrameState) -> FrameState:
	return FrameState.new(
		relative.position.add(origin.position),
		relative.velocity.add(origin.velocity)
	)


static func to_body_centered(inertial: FrameState, body: CelestialBodyState) -> FrameState:
	return relative_to(inertial, at_body(body))


static func from_body_centered(relative: FrameState, body: CelestialBodyState) -> FrameState:
	return to_inertial(relative, at_body(body))


static func to_barycentric(
	inertial: FrameState,
	bodies: Array[CelestialBodyState]
) -> FrameState:
	return relative_to(inertial, barycenter(bodies))


static func from_barycentric(
	relative: FrameState,
	bodies: Array[CelestialBodyState]
) -> FrameState:
	return to_inertial(relative, barycenter(bodies))
