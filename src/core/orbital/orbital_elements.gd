class_name OrbitalElements
extends RefCounted
## Two-body osculating orbital elements in the 2D orbital plane.
##
## Angles are measured in the inertial frame of the relative state vector:
## argument_of_periapsis_rad (omega) is the inertial direction of the periapsis,
## and true_anomaly_rad (nu) is measured from periapsis in the direction of
## motion, so it increases along the trajectory for both prograde and
## retrograde orbits. For a circular orbit omega is canonically 0 and nu is the
## inertial polar angle measured in the direction of motion.

enum Classification { CIRCULAR, ELLIPTIC, PARABOLIC, HYPERBOLIC }

var classification: Classification = Classification.CIRCULAR
var mu_m3_s2: float = 0.0
var specific_energy_j_per_kg: float = 0.0
var specific_angular_momentum_m2_s: float = 0.0
var semi_major_axis_m: float = 0.0
var eccentricity: float = 0.0
var semi_latus_rectum_m: float = 0.0
var argument_of_periapsis_rad: float = 0.0
var true_anomaly_rad: float = 0.0
var radius_m: float = 0.0
var periapsis_radius_m: float = 0.0
var apoapsis_radius_m: float = 0.0
var orbital_period_s: float = 0.0


func is_bound() -> bool:
	return (
		classification == Classification.CIRCULAR
		or classification == Classification.ELLIPTIC
	)


func is_prograde() -> bool:
	return specific_angular_momentum_m2_s > 0.0
