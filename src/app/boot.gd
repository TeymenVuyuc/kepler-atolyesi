extends Node
## Entry point. Later phases can turn this into a splash/loading scene and menu
## router; in Phase 1 it immediately enters the Gravity Lab.

const GRAVITY_LAB_SCENE := "res://scenes/gravity_lab.tscn"


func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred(GRAVITY_LAB_SCENE)
