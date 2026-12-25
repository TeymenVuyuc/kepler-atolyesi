extends Node
## Entry point. Later phases can turn this into a splash/loading scene and menu
## router. Phase 2 boots into the Earth-Moon N-body lab; the Phase 1 single-body
## lab remains available as scenes/gravity_lab.tscn.

const DEFAULT_LAB_SCENE := "res://scenes/nbody_lab.tscn"


func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred(DEFAULT_LAB_SCENE)
