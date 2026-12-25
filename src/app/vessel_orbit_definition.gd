class_name VesselOrbitDefinition
extends RefCounted
## Declarative starting orbit for a vessel in a scenario file.

var id: String
var display_name: String
var body_id: String
var altitude_m: float
var phase_rad: float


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
