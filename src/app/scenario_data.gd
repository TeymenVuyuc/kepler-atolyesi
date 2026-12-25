class_name ScenarioData
extends RefCounted
## Validated, immutable-by-convention scenario definition.
##
## build_simulation() creates fresh runtime objects every time, so resetting a
## scenario can never leak mutated state from a previous run.

var schema_version: int = 1
var id: String = ""
var title: String = ""
var summary: String = ""
var fixed_dt_s: float = 1.0
var default_warp: float = 1.0
var trail_sample_interval_s: float = 30.0
var fit_radius_m: float = 1.0
var bodies: Array[CelestialBodyState] = []
var vessel_orbits: Array[VesselOrbitDefinition] = []


func focus_body() -> CelestialBodyState:
	return bodies[0]


func build_simulation() -> Simulation:
	var body_states: Array[CelestialBodyState] = []
	var bodies_by_id: Dictionary = {}
	for prototype in bodies:
		var state := prototype.clone()
		body_states.append(state)
		bodies_by_id[state.id] = state

	var vessel_states: Array[VesselState] = []
	for orbit in vessel_orbits:
		var primary: CelestialBodyState = bodies_by_id[orbit.body_id]
		var orbit_radius := primary.radius_m + orbit.altitude_m
		var circular_speed := sqrt(primary.standard_gravitational_parameter() / orbit_radius)
		var radial := Vec2d.from_polar(orbit_radius, orbit.phase_rad)
		var tangent := Vec2d.from_polar(1.0, orbit.phase_rad + PI * 0.5)
		vessel_states.append(VesselState.new(
			orbit.id,
			orbit.display_name,
			primary.position.add(radial),
			primary.velocity.add(tangent.scale(circular_speed))
		))

	return Simulation.new(body_states, vessel_states, fixed_dt_s)
