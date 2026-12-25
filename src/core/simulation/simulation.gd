class_name Simulation
extends RefCounted
## Deterministic fixed-step simulation state for a set of bodies and vessels.
##
## Phase 1 keeps celestial bodies fixed and integrates massless vessels. All
## mutation happens through step(), so the same initial state and step count
## always produce the same result.

var bodies: Array[CelestialBodyState]
var vessels: Array[VesselState]
var fixed_dt_s: float
var gravity_field: GravityField
var integrator: VelocityVerletIntegrator
var time_s: float = 0.0
var step_count: int = 0


func _init(
	p_bodies: Array[CelestialBodyState],
	p_vessels: Array[VesselState],
	p_fixed_dt_s: float = 1.0,
	p_gravity_field: GravityField = null,
	p_integrator: VelocityVerletIntegrator = null
) -> void:
	bodies = p_bodies
	vessels = p_vessels
	fixed_dt_s = maxf(p_fixed_dt_s, 1e-6)
	gravity_field = p_gravity_field if p_gravity_field != null else GravityField.new()
	integrator = p_integrator if p_integrator != null else VelocityVerletIntegrator.new()
	_refresh_accelerations()


func step() -> void:
	for vessel in vessels:
		integrator.step(vessel, bodies, fixed_dt_s, gravity_field)
	time_s += fixed_dt_s
	step_count += 1


func advance_steps(count: int) -> void:
	for _index in range(count):
		step()


func specific_energy_of(vessel: VesselState) -> float:
	## Specific mechanical orbital energy in J/kg (kinetic + gravitational).
	return 0.5 * vessel.velocity.length_squared() + gravity_field.specific_potential_at(vessel.position, bodies)


func _refresh_accelerations() -> void:
	for vessel in vessels:
		vessel.acceleration = gravity_field.acceleration_at(vessel.position, bodies)
