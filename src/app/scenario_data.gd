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
var default_frame: String = "barycenter"
var bodies: Array[CelestialBodyState] = []
var vessel_orbits: Array[VesselOrbitDefinition] = []
var body_styles: Dictionary = {}


func focus_body() -> CelestialBodyState:
	return bodies[0]


func frame_options() -> Array[String]:
	## "barycenter" first, then every body in declaration order.
	var options: Array[String] = ["barycenter"]
	for body in bodies:
		options.append(body.id)
	return options


func visual_style_for_body(body_id: String) -> String:
	return String(body_styles.get(body_id, "generic"))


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
			primary.velocity.add(tangent.scale(circular_speed)),
			null,
			primary.id
		))

	return Simulation.new(body_states, vessel_states, fixed_dt_s)
