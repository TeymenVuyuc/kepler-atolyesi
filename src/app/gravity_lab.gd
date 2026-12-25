extends Node
## Scene coordinator for the Phase 1 Gravity Lab. Wires scenario loading, the
## SimulationHost, the map renderer, HUD, and player input together.

const SCENARIO_PATH := "res://data/scenarios/gravity_lab.json"
const WHEEL_ZOOM_FACTOR := 1.16

@onready var host: SimulationHost = $SimulationHost
@onready var canvas: WorldCanvas = $WorldCanvas
@onready var hud: GravityLabHud = $HudLayer

var _dragging: bool = false


func _ready() -> void:
	var result := ScenarioLoader.load_file(SCENARIO_PATH)
	if not result.is_ok():
		_show_fatal_error(result.error)
		return

	host.simulation_reset.connect(_on_simulation_reset)
	host.steps_executed.connect(_on_steps_executed)
	host.pause_changed.connect(_on_pause_changed)
	host.warp_changed.connect(_on_warp_changed)

	hud.set_scenario(result.scenario)
	host.setup_scenario(result.scenario)
	hud.set_warp(host.warp_multiplier)
	hud.set_paused(host.paused)


func _input(event: InputEvent) -> void:
	if host.simulation == null:
		return

	if event.is_action_pressed("sim_toggle_pause"):
		host.toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("sim_reset"):
		_dragging = false
		host.reset_scenario()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_fit"):
		canvas.fit_camera()
		get_viewport().set_input_as_handled()
		return
	for warp_index in range(SimulationHost.WARP_LEVELS.size()):
		if event.is_action_pressed("sim_warp_%d" % (warp_index + 1)):
			host.set_warp_index(warp_index)
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion and _dragging:
		canvas.pan_by_pixels((event as InputEventMouseMotion).relative)
		get_viewport().set_input_as_handled()


func _handle_mouse_button(mouse: InputEventMouseButton) -> void:
	var is_pan_button := (
		mouse.button_index == MOUSE_BUTTON_RIGHT
		or mouse.button_index == MOUSE_BUTTON_MIDDLE
	)
	if not mouse.pressed:
		if is_pan_button and _dragging:
			_dragging = false
			get_viewport().set_input_as_handled()
		return
	if not canvas.is_in_chart(mouse.position):
		return

	if mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
		canvas.zoom_at(mouse.position, WHEEL_ZOOM_FACTOR)
		get_viewport().set_input_as_handled()
	elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		canvas.zoom_at(mouse.position, 1.0 / WHEEL_ZOOM_FACTOR)
		get_viewport().set_input_as_handled()
	elif is_pan_button:
		_dragging = true
		get_viewport().set_input_as_handled()


func _on_simulation_reset(simulation: Simulation) -> void:
	_dragging = false
	canvas.bind_scenario(host.current_scenario(), simulation)
	_refresh_telemetry()


func _on_steps_executed(step_count: int) -> void:
	canvas.on_steps_executed(step_count)
	_refresh_telemetry()


func _on_pause_changed(paused: bool) -> void:
	hud.set_paused(paused)


func _on_warp_changed(multiplier: float) -> void:
	hud.set_warp(multiplier)


func _refresh_telemetry() -> void:
	var simulation := host.simulation
	if simulation == null or simulation.vessels.is_empty() or simulation.bodies.is_empty():
		return
	var primary := simulation.bodies[0]
	var vessel := simulation.vessels[0]
	hud.update_telemetry({
		"time_s": simulation.time_s,
		"altitude_m": vessel.altitude_above(primary),
		"radius_m": vessel.position.distance_to(primary.position),
		"speed_ms": vessel.speed(),
		"gravity_mps2": vessel.acceleration.length(),
		"specific_energy_j_per_kg": simulation.specific_energy_of(vessel),
	})


func _show_fatal_error(message: String) -> void:
	push_error("Gravity Lab failed to start: %s" % message)
	var layer := CanvasLayer.new()
	add_child(layer)
	var backdrop := ColorRect.new()
	backdrop.color = UiTokens.COLOR_INK
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(backdrop)
	var label := Label.new()
	label.text = "Senaryo yüklenemedi\n%s" % message
	label.position = Vector2(40.0, 40.0)
	label.size = Vector2(1100.0, 220.0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", UiTokens.COLOR_TEXT)
	layer.add_child(label)
