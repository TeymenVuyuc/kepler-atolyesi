class_name VesselOrbitDefinition
extends RefCounted
## Declarative starting orbit for a vessel in a scenario file.
##
## circular mode: altitude_m is the circular altitude, phase_rad its phase.
## elliptic mode: altitude_m is the periapsis altitude, eccentricity and
## periapsis_argument_rad define the ellipse; the vessel starts at periapsis.
## retrograde applies to elliptic orbits (true anomaly still increases along
## the direction of motion). All orbits are relative to body_id.

const MODE_CIRCULAR := "circular"
const MODE_ELLIPTIC := "elliptic"

var id: String
var display_name: String
var body_id: String
var altitude_m: float
var phase_rad: float
var mode: String = MODE_CIRCULAR
var eccentricity: float = 0.0
var periapsis_argument_rad: float = 0.0
var retrograde: bool = false


func _init(
	p_id: String = "",
	p_display_name: String = "",
	p_body_id: String = "",
	p_altitude_m: float = 0.0,
	p_phase_rad: float = 0.0
) -> void:
	id = p_id
	display_name = p_display_name
	body_id = p_body_id
	altitude_m = p_altitude_m
	phase_rad = p_phase_rad


func is_elliptic() -> bool:
	return mode == MODE_ELLIPTIC


func periapsis_radius_m(primary_radius_m: float) -> float:
	return primary_radius_m + altitude_m


func characteristic_orbit_radius_m(primary_radius_m: float) -> float:
	## Largest orbital radius needed to frame the whole orbit around the primary.
	var periapsis := primary_radius_m + altitude_m
	if mode == MODE_ELLIPTIC:
		# Apoapsis radius r_a = r_p * (1 + e) / (1 - e) = a * (1 + e).
		return periapsis * (1.0 + eccentricity) / (1.0 - eccentricity)
	return periapsis
