extends Node
## Scene coordinator for the simulation labs. The same script drives the
## Phase 1 single-body Gravity Lab and the Phase 2 Earth-Moon N-body lab; the
## exported scenario_path selects which JSON scenario is loaded.

const WHEEL_ZOOM_FACTOR := 1.16

@export_file("*.json") var scenario_path: String = "res://data/scenarios/gravity_lab.json"

@onready var host: SimulationHost = $SimulationHost
@onready var canvas: WorldCanvas = $WorldCanvas
@onready var hud: GravityLabHud = $HudLayer

var _dragging: bool = false


func _ready() -> void:
	var result := ScenarioLoader.load_file(scenario_path)
	if not result.is_ok():
		_show_fatal_error(result.error)
		return

	host.simulation_reset.connect(_on_simulation_reset)
	host.steps_executed.connect(_on_steps_executed)
	host.coast_advanced.connect(_on_coast_advanced)
	host.event_triggered.connect(_on_event_triggered)
	host.pause_changed.connect(_on_pause_changed)
	host.warp_changed.connect(_on_warp_changed)

	hud.set_scenario(result.scenario)
	host.setup_scenario(result.scenario)
	_update_time_hud()
	hud.set_paused(host.paused)


func cycle_view_frame() -> String:
	if host.simulation == null or canvas.scenario == null:
		return ""
	canvas.cycle_frame()
	_update_frame_label()
	return canvas.current_frame()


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
	if event.is_action_pressed("sim_cycle_frame"):
		cycle_view_frame()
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
	_update_frame_label()
	_refresh_telemetry()


func _on_steps_executed(step_count: int) -> void:
	canvas.on_steps_executed(step_count)
	_refresh_telemetry()


func _on_coast_advanced(_advanced_time_s: float) -> void:
	canvas.on_simulation_advanced()
	_refresh_telemetry()


func _on_event_triggered(_event: CoastEvent) -> void:
	_update_time_hud()


func _on_pause_changed(paused: bool) -> void:
	hud.set_paused(paused)
	_update_time_hud()


func _on_warp_changed(_multiplier: float) -> void:
	_update_time_hud()


func _update_time_hud() -> void:
	if host.simulation == null:
		return
	hud.set_warp(host.effective_warp_multiplier())
	hud.set_coast_mode(host.is_analytic_coasting())
	if host.is_auto_slowing():
		hud.set_time_mode("Otomatik yavaşlama", true, false)
	elif host.is_analytic_coasting():
		hud.set_time_mode("Kepler kıyısı · analitik yayılım", false, true)
	else:
		hud.set_time_mode("Canlı N-cisim · sabit adım", false, false)
	var upcoming := host.next_event()
	if upcoming == null:
		hud.set_event_info("")
		return
	var remaining := maxf(upcoming.time_s - host.simulation.time_s, 0.0)
	var clock_text := TelemetryFormat.format_duration(remaining).trim_prefix("T+ ")
	hud.set_event_info(
		"Sonraki olay: %s · %s" % [upcoming.label, clock_text],
		host.is_auto_slowing()
	)


func _update_frame_label() -> void:
	hud.set_frame_label(canvas.frame_label())


func _find_primary_body(simulation: Simulation, vessel: VesselState) -> CelestialBodyState:
	for body in simulation.bodies:
		if body.id == vessel.primary_body_id:
			return body
	return simulation.bodies[0]


func _refresh_telemetry() -> void:
	var simulation := host.simulation
	if simulation == null or simulation.vessels.is_empty() or simulation.bodies.is_empty():
		return
	var vessel := simulation.vessels[0]
	var primary := _find_primary_body(simulation, vessel)
	var relative := ReferenceFrames.to_body_centered(
		FrameState.new(vessel.position, vessel.velocity), primary
	)
	var radius_m := relative.position.length()
	var relative_speed_squared := relative.velocity.length_squared()
	# HUD telemetry is intentionally expressed relative to the vessel's primary
	# body: a clean two-body energy that the player can reason about even while
	# the full N-body simulation integrates every body and perturbation.
	var primary_relative_energy := (
		0.5 * relative_speed_squared
		- PhysicalConstants.G * primary.mass_kg / maxf(radius_m, 1.0)
	)
	hud.update_telemetry({
		"time_s": simulation.time_s,
		"altitude_m": radius_m - primary.radius_m,
		"radius_m": radius_m,
		"speed_ms": sqrt(relative_speed_squared),
		"gravity_mps2": vessel.acceleration.length(),
		"specific_energy_j_per_kg": primary_relative_energy,
	})
	hud.update_system_diagnostics({
		"com_drift_m": simulation.center_of_mass_drift_m(),
		"momentum_relative_error": simulation.linear_momentum_relative_error(),
		"energy_drift_fraction": simulation.relative_energy_drift(),
	})
	hud.update_orbit_summary(OrbitalMechanics.elements_from_state(
		relative.position,
		relative.velocity,
		primary.standard_gravitational_parameter()
	))
	_update_time_hud()


func _show_fatal_error(message: String) -> void:
	push_error("Simulation lab failed to start: %s" % message)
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
