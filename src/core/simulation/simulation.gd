class_name Simulation
extends RefCounted
## Deterministic fixed-step simulation state for massive bodies and vessels.
##
## Massive bodies with is_fixed = false move under mutual Newtonian gravity.
## Vessels are massless test particles that feel the field of every body but
## do not pull the bodies back yet. All mutation happens through step(), so the
## same initial state and step count always produce the same result.

var bodies: Array[CelestialBodyState]
var vessels: Array[VesselState]
var fixed_dt_s: float
var gravity_field: GravityField
var integrator: VelocityVerletIntegrator
var time_s: float = 0.0
var step_count: int = 0

# Diagnostics captured once at initialization for conservation checks.
var initial_center_of_mass_m: Vec2d = Vec2d.zero()
var initial_center_of_mass_velocity_mps: Vec2d = Vec2d.zero()
var initial_total_momentum_ns: Vec2d = Vec2d.zero()
var initial_momentum_scale_ns: float = 0.0
var initial_total_energy_j: float = 0.0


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
	refresh_accelerations()
	_capture_initial_diagnostics()


func step() -> void:
	integrator.step_system(bodies, vessels, fixed_dt_s, gravity_field)
	time_s += fixed_dt_s
	step_count += 1


func advance_steps(count: int) -> void:
	for _index in range(count):
		step()


func specific_energy_of(vessel: VesselState) -> float:
	## Specific mechanical energy of a vessel in the simulation's inertial
	## frame: 1/2 v^2 + total gravitational potential from all bodies (J/kg).
	return 0.5 * vessel.velocity.length_squared() + gravity_field.specific_potential_at(vessel.position, bodies)


func total_mass_kg() -> float:
	var total := 0.0
	for body in bodies:
		total += body.mass_kg
	return total


func center_of_mass() -> Vec2d:
	var total_mass := 0.0
	var weighted := Vec2d.zero()
	for body in bodies:
		total_mass += body.mass_kg
		weighted = weighted.add_scaled(body.position, body.mass_kg)
	if total_mass <= 0.0:
		return Vec2d.zero()
	return weighted.scale(1.0 / total_mass)


func center_of_mass_velocity() -> Vec2d:
	var total_mass := 0.0
	var weighted := Vec2d.zero()
	for body in bodies:
		total_mass += body.mass_kg
		weighted = weighted.add_scaled(body.velocity, body.mass_kg)
	if total_mass <= 0.0:
		return Vec2d.zero()
	return weighted.scale(1.0 / total_mass)


func total_momentum() -> Vec2d:
	var momentum := Vec2d.zero()
	for body in bodies:
		momentum = momentum.add_scaled(body.velocity, body.mass_kg)
	return momentum


func total_kinetic_energy_j() -> float:
	var kinetic := 0.0
	for body in bodies:
		kinetic += 0.5 * body.mass_kg * body.velocity.length_squared()
	return kinetic


func total_potential_energy_j() -> float:
	return gravity_field.pairwise_potential_energy_j(bodies)


func total_energy_j() -> float:
	return total_kinetic_energy_j() + total_potential_energy_j()


func energy_drift_j() -> float:
	return total_energy_j() - initial_total_energy_j


func relative_energy_drift() -> float:
	if absf(initial_total_energy_j) <= 1e-30:
		return 0.0
	return energy_drift_j() / absf(initial_total_energy_j)


func linear_momentum_drift_ns() -> float:
	return total_momentum().sub(initial_total_momentum_ns).length()


func linear_momentum_relative_error() -> float:
	## Momentum drift relative to the initial momentum scale sum(m_i |v_i|).
	## For an initially stationary system the scale is zero and an exact zero
	## drift reports 1.0 only if numerical noise somehow appears.
	if initial_momentum_scale_ns > 0.0:
		return linear_momentum_drift_ns() / initial_momentum_scale_ns
	return 0.0 if linear_momentum_drift_ns() <= 1e-30 else 1.0


func center_of_mass_drift_m() -> float:
	## Distance between the current barycenter and where a freely moving
	## barycenter should be: r_cm(0) + v_cm(0) * t. No external forces means
	## this should stay near zero; a growing value signals floating-point or
	## symmetry errors in the integrator.
	var expected := initial_center_of_mass_m.add_scaled(initial_center_of_mass_velocity_mps, time_s)
	return center_of_mass().distance_to(expected)


func refresh_accelerations() -> void:
	## Recomputes cached body/vessel accelerations at the current positions.
	## Analytic coasting calls this after a jump so a later return to live
	## Velocity Verlet starts with consistent acceleration caches.
	var body_accelerations := gravity_field.accelerations_for_bodies(bodies)
	for body_index in range(bodies.size()):
		var body := bodies[body_index]
		body.acceleration = Vec2d.zero() if body.is_fixed else body_accelerations[body_index]
	for vessel in vessels:
		vessel.acceleration = gravity_field.acceleration_at(vessel.position, bodies)


func _capture_initial_diagnostics() -> void:
	initial_center_of_mass_m = center_of_mass()
	initial_center_of_mass_velocity_mps = center_of_mass_velocity()
	initial_total_momentum_ns = total_momentum()
	initial_momentum_scale_ns = 0.0
	for body in bodies:
		initial_momentum_scale_ns += body.mass_kg * body.velocity.length()
	initial_total_energy_j = total_energy_j()
