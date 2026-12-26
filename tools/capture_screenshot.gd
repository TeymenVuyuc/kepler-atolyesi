extends SceneTree
## QA capture tool. Launches a lab scene, fast-forwards the simulation in
## chunks so trails stay dense, then saves one or two PNG screenshots.
##
## Usage:
##   godot --path . --resolution 1280x720 -s res://tools/capture_screenshot.gd -- \
##     --scene=res://scenes/nbody_lab.tscn --output=res://docs/screenshots/out.png \
##     --calls=720 --steps=300 --second-output=res://docs/screenshots/second.png
##
## Options after "--":
##   scene, output, calls, steps, final-warp-index,
##   second-output, second-cycles, second-calls, second-steps

const FAST_FORWARD_WARP_INDEX := 4  # 10000x; real_delta = steps / 10000

var _options: Dictionary = {}


func _initialize() -> void:
	_options = _parse_options(OS.get_cmdline_user_args())
	call_deferred("_capture")


func _parse_options(user_args: PackedStringArray) -> Dictionary:
	var options := {
		"scene": "res://scenes/kepler_coast_lab.tscn",
		"output": "res://docs/screenshots/phase-04-coast-high-warp.png",
		"calls": "300",
		"steps": "300",
		"final-warp-index": "6",
		"second-output": "res://docs/screenshots/phase-04-auto-slow.png",
		"second-mode": "auto-slow",
		"second-frames": "900",
		"second-cycles": "0",
		"second-calls": "0",
		"second-steps": "0",
	}
	for argument in user_args:
		if not argument.begins_with("--") or not argument.contains("="):
			continue
		var separator := argument.find("=")
		var key := argument.substr(2, separator - 2)
		var value := argument.substr(separator + 1)
		options[key] = value
	return options


func _capture() -> void:
	var scene: Node = load(String(_options["scene"])).instantiate()
	root.add_child(scene)
	await process_frame

	var host: SimulationHost = scene.get_node("SimulationHost")
	host.auto_step_enabled = false
	host.reset_scenario()

	await _fast_forward(host, int(_options["calls"]), int(_options["steps"]))
	host.set_warp_index(int(_options["final-warp-index"]))
	await process_frame
	if not await _save_image(String(_options["output"]), "primary", host):
		quit(1)
		return

	var second_output := String(_options["second-output"])
	if not second_output.is_empty():
		if String(_options["second-mode"]) == "auto-slow":
			# Advance real frames at the selected coast warp until auto-slow has
			# engaged before the upcoming event, then step a few slowed frames.
			host.set_warp_index(int(_options["final-warp-index"]))
			var max_frames := int(_options["second-frames"])
			var frames := 0
			while frames < max_frames and not host.is_auto_slowing():
				host.advance_real_time(1.0 / 60.0)
				frames += 1
			for _slowed_frame in range(6):
				if host.next_event() == null:
					break
				var frame_sim := (1.0 / 60.0) * host.effective_warp_multiplier()
				if host.simulation.time_s + frame_sim >= host.next_event().time_s - 1.0:
					break
				host.advance_real_time(1.0 / 60.0)
			await process_frame
			if not await _save_image(second_output, "secondary", host):
				quit(1)
				return
		else:
			for _cycle in range(int(_options["second-cycles"])):
				scene.cycle_view_frame()
			await _fast_forward(host, int(_options["second-calls"]), int(_options["second-steps"]))
			host.set_warp_index(int(_options["final-warp-index"]))
			await process_frame
			if not await _save_image(second_output, "secondary", host):
				quit(1)
				return

	quit(0)


func _fast_forward(host: SimulationHost, calls: int, steps_per_call: int) -> void:
	host.set_warp_index(FAST_FORWARD_WARP_INDEX)
	var capped_steps := mini(maxi(steps_per_call, 1), SimulationHost.MAX_STEPS_PER_ADVANCE)
	var warp := SimulationHost.WARP_LEVELS[FAST_FORWARD_WARP_INDEX]
	var real_delta := float(capped_steps) / warp
	for _call_index in range(maxi(calls, 0)):
		host.advance_real_time(real_delta)


func _save_image(output_path: String, label: String, host: SimulationHost) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image == null:
		push_error("Capture failed (%s): viewport texture is null" % label)
		return false
	var absolute_path := ProjectSettings.globalize_path(output_path)
	var save_error := image.save_png(absolute_path)
	if save_error != OK:
		push_error("Capture failed (%s): could not save %s (error %d)" % [label, absolute_path, save_error])
		return false
	print("Saved %s capture to %s (sim time %.0f s, steps %d)" % [
		label, absolute_path, host.simulation.time_s, host.simulation.step_count
	])
	return true
