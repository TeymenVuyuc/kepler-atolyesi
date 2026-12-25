extends SceneTree
## QA capture tool. Launches the Gravity Lab, runs roughly 1.2 orbits in
## presentation-friendly chunks so the trail stays dense, then saves a PNG.
##
## Usage:
##   godot --path . --resolution 1280x720 --script res://tools/capture_screenshot.gd

const DEFAULT_OUTPUT := "res://docs/screenshots/phase-01-gravity-lab.png"
const FAST_STEPS_PER_CALL := 30
const FAST_ADVANCE_CALLS := 1000


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var output_path := DEFAULT_OUTPUT
	var user_args := OS.get_cmdline_user_args()
	if not user_args.is_empty():
		output_path = user_args[0]

	var scene: Node = load("res://scenes/gravity_lab.tscn").instantiate()
	root.add_child(scene)
	await process_frame

	var host: SimulationHost = scene.get_node("SimulationHost")
	host.auto_step_enabled = false
	host.reset_scenario()
	host.set_warp_index(4)  # 10000x: 0.003 s * 10000 = 30 fixed steps per call.
	for _index in range(FAST_ADVANCE_CALLS):
		host.advance_real_time(float(FAST_STEPS_PER_CALL) / 10000.0)
	host.set_warp_index(3)  # Leave the HUD showing 1.000x and flowing.

	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image == null:
		push_error("Capture failed: viewport texture is null")
		quit(1)
		return
	var absolute_path := ProjectSettings.globalize_path(output_path)
	var save_error := image.save_png(absolute_path)
	if save_error != OK:
		push_error("Capture failed: could not save %s (error %d)" % [absolute_path, save_error])
		quit(1)
		return
	print("Saved Gravity Lab capture to %s (sim time %.0f s, steps %d)"
		% [absolute_path, host.simulation.time_s, host.simulation.step_count])
	quit(0)
