class_name GravityLabHud
extends CanvasLayer
## Programmatic HUD for the simulation labs: chart header, telemetry rail,
## conservation diagnostics, legend, pause banner, and key-hint strip. Pure
## presentation: it formats values passed in by the scene coordinator.

const HEADER_POS := Vector2(32.0, 22.0)
const SIDE_MARGIN := 28.0

var title_label: Label
var summary_label: Label
var warp_label: Label
var flow_label: Label
var frame_info_label: Label
var pause_banner: PanelContainer
var telemetry_labels: Dictionary = {}
var orbit_labels: Dictionary = {}
var system_labels: Dictionary = {}

var _root: Control
var _header: VBoxContainer
var _annotation: Label
var _rail: PanelContainer
var _bottom_panel: PanelContainer
var _flow_dot: ColorRect
var _legend_box: GridContainer
var _footer_note: Label
var _time_mode_label: Label
var _event_info_label: Label
var _live_annotation: String = ""
var _coast_annotation: String = "Kepler kıyısı  /  Evrensel değişken yayılım"
var _view_size: Vector2 = Vector2(1280.0, 720.0)

var _sans_400: Font
var _sans_500: Font
var _sans_600: Font
var _sans_700: Font
var _mono_regular: Font
var _mono_medium: Font
var _mono_semibold: Font


func _ready() -> void:
	_load_fonts()
	_build()
	_view_size = get_viewport().get_visible_rect().size
	_layout()
	get_viewport().size_changed.connect(_on_viewport_resized)


func set_scenario(scenario: ScenarioData) -> void:
	title_label.text = scenario.title
	summary_label.text = scenario.summary
	var has_dynamic_bodies := false
	for body in scenario.bodies:
		if not body.is_fixed:
			has_dynamic_bodies = true
			break
	var prefix := "N-cisim · " if has_dynamic_bodies else ""
	_live_annotation = "%sSabit adım %s s  /  Velocity Verlet" % [
		prefix, TelemetryFormat.format_decimal_tr(scenario.fixed_dt_s, 1)
	]
	_annotation.text = _live_annotation
	_footer_note.text = (
		"N-cisim çekimi / kütle merkezi korunumu"
		if has_dynamic_bodies
		else "Newton çekimi / sabit birincil gövdeler"
	)
	_rebuild_legend(scenario)


func update_telemetry(snapshot: Dictionary) -> void:
	telemetry_labels["mission_time"].text = TelemetryFormat.format_duration(
		float(snapshot.get("time_s", 0.0))
	)
	telemetry_labels["altitude"].text = TelemetryFormat.format_integer_tr(
		roundi(float(snapshot.get("altitude_m", 0.0)) / 1000.0)
	)
	telemetry_labels["orbit_radius"].text = TelemetryFormat.format_integer_tr(
		roundi(float(snapshot.get("radius_m", 0.0)) / 1000.0)
	)
	telemetry_labels["speed"].text = TelemetryFormat.format_integer_tr(
		roundi(float(snapshot.get("speed_ms", 0.0)))
	)
	telemetry_labels["gravity"].text = TelemetryFormat.format_decimal_tr(
		float(snapshot.get("gravity_mps2", 0.0)), 2
	)
	telemetry_labels["specific_energy"].text = TelemetryFormat.format_decimal_tr(
		float(snapshot.get("specific_energy_j_per_kg", 0.0)) / 1_000_000.0, 2
	)


func update_system_diagnostics(snapshot: Dictionary) -> void:
	system_labels["com_drift"].text = TelemetryFormat.format_compact_distance(
		float(snapshot.get("com_drift_m", 0.0))
	)
	system_labels["momentum_drift"].text = "%s %%" % TelemetryFormat.format_scientific(
		float(snapshot.get("momentum_relative_error", 0.0)) * 100.0
	)
	system_labels["energy_drift"].text = TelemetryFormat.format_signed_percent(
		float(snapshot.get("energy_drift_fraction", 0.0)) * 100.0, 4
	)


func update_orbit_summary(result: OrbitalElementsResult) -> void:
	if result != null and result.is_ok():
		var elements := result.elements
		orbit_labels["classification"].text = _orbit_classification_label(elements.classification)
		orbit_labels["apoapsis"].text = TelemetryFormat.format_orbit_distance(elements.apoapsis_radius_m)
		orbit_labels["periapsis"].text = TelemetryFormat.format_orbit_distance(elements.periapsis_radius_m)
		orbit_labels["period"].text = TelemetryFormat.format_period(elements.orbital_period_s)
		orbit_labels["eccentricity"].text = TelemetryFormat.format_decimal_tr(elements.eccentricity, 6)
		orbit_labels["semi_major_axis"].text = TelemetryFormat.format_orbit_distance(
			elements.semi_major_axis_m
		)
		return
	var classification_text := "Geçersiz"
	if result != null and result.status == OrbitalElementsResult.Status.RADIAL:
		classification_text = "Radyal"
	orbit_labels["classification"].text = classification_text
	for key in ["apoapsis", "periapsis", "period", "eccentricity", "semi_major_axis"]:
		orbit_labels[key].text = "—"


func set_warp(multiplier: float) -> void:
	warp_label.text = TelemetryFormat.format_warp(multiplier)


func set_frame_label(label_text: String) -> void:
	frame_info_label.text = "Görünüm: %s  /  T ile değiştir" % label_text


func set_time_mode(mode_text: String, accent: bool = false, coast: bool = false) -> void:
	_time_mode_label.text = mode_text
	var color := UiTokens.COLOR_TEXT_MUTED
	if accent:
		color = UiTokens.COLOR_ACCENT
	elif coast:
		color = UiTokens.COLOR_TELEMETRY
	_time_mode_label.add_theme_color_override("font_color", color)


func set_coast_mode(active: bool) -> void:
	_annotation.text = _coast_annotation if active else _live_annotation


func set_event_info(info_text: String, urgent: bool = false) -> void:
	_event_info_label.text = info_text
	_event_info_label.visible = not info_text.is_empty()
	_event_info_label.add_theme_color_override(
		"font_color", UiTokens.COLOR_ACCENT if urgent else UiTokens.COLOR_TEXT_MUTED
	)


func set_paused(paused: bool) -> void:
	pause_banner.visible = paused
	if paused:
		flow_label.text = "Duraklatıldı"
		flow_label.add_theme_color_override("font_color", UiTokens.COLOR_ACCENT)
		_flow_dot.color = UiTokens.COLOR_ACCENT
		warp_label.add_theme_color_override("font_color", UiTokens.COLOR_ACCENT_SOFT)
	else:
		flow_label.text = "Akışta"
		flow_label.add_theme_color_override("font_color", UiTokens.COLOR_TELEMETRY)
		_flow_dot.color = UiTokens.COLOR_TELEMETRY
		warp_label.add_theme_color_override("font_color", UiTokens.COLOR_ACCENT)


func _orbit_classification_label(classification: OrbitalElements.Classification) -> String:
	match classification:
		OrbitalElements.Classification.CIRCULAR:
			return "Dairesel"
		OrbitalElements.Classification.ELLIPTIC:
			return "Elips"
		OrbitalElements.Classification.PARABOLIC:
			return "Parabol"
		OrbitalElements.Classification.HYPERBOLIC:
			return "Hiperbol"
	return "—"


func _load_fonts() -> void:
	_sans_400 = UiTokens.sans(400)
	_sans_500 = UiTokens.sans(500)
	_sans_600 = UiTokens.sans(600)
	_sans_700 = UiTokens.sans(700)
	_mono_regular = UiTokens.mono_regular()
	_mono_medium = UiTokens.mono_medium()
	_mono_semibold = UiTokens.mono_semibold()


func _on_viewport_resized() -> void:
	_view_size = get_viewport().get_visible_rect().size
	_layout()


func _layout() -> void:
	if _root == null:
		return
	_root.position = Vector2.ZERO
	_root.size = _view_size
	var chart_width := maxf(320.0, _view_size.x - UiTokens.RAIL_WIDTH)
	_header.position = HEADER_POS
	_header.size = Vector2(minf(560.0, chart_width - 64.0), 90.0)
	_annotation.position = Vector2(maxf(0.0, chart_width - SIDE_MARGIN - 330.0), 32.0)
	_annotation.size = Vector2(minf(330.0, chart_width - SIDE_MARGIN), 20.0)
	frame_info_label.position = Vector2(maxf(0.0, chart_width - SIDE_MARGIN - 380.0), 50.0)
	frame_info_label.size = Vector2(minf(380.0, chart_width - SIDE_MARGIN), 18.0)
	_event_info_label.position = Vector2(maxf(0.0, chart_width - SIDE_MARGIN - 440.0), 66.0)
	_event_info_label.size = Vector2(minf(440.0, chart_width - SIDE_MARGIN), 16.0)
	_rail.position = Vector2(_view_size.x - UiTokens.RAIL_WIDTH, 0.0)
	_rail.size = Vector2(UiTokens.RAIL_WIDTH, _view_size.y)
	_bottom_panel.position = Vector2(0.0, _view_size.y - UiTokens.BOTTOM_BAR_HEIGHT)
	_bottom_panel.size = Vector2(chart_width, UiTokens.BOTTOM_BAR_HEIGHT)
	pause_banner.position = Vector2(
		maxf(SIDE_MARGIN, chart_width - SIDE_MARGIN - pause_banner.custom_minimum_size.x),
		58.0
	)
	pause_banner.size = pause_banner.custom_minimum_size


func _build() -> void:
	_root = Control.new()
	_root.name = "HudRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_header()
	_build_rail()
	_build_bottom_bar()
	_build_pause_banner()


func _build_header() -> void:
	_header = VBoxContainer.new()
	_header.name = "Header"
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_theme_constant_override("separation", 1)
	_root.add_child(_header)

	var brand_row := HBoxContainer.new()
	brand_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_row.add_theme_constant_override("separation", 8)
	_header.add_child(brand_row)

	var mark := ColorRect.new()
	mark.color = UiTokens.COLOR_ACCENT
	mark.custom_minimum_size = Vector2(9.0, 9.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_row.add_child(mark)

	var brand := _make_label("Kepler Atölyesi", _sans_600, 14, UiTokens.COLOR_TELEMETRY)
	brand_row.add_child(brand)

	title_label = _make_label("Yerçekimi Laboratuvarı", _sans_700, 32, UiTokens.COLOR_TEXT)
	_header.add_child(title_label)

	summary_label = _make_label("", _sans_400, 15, UiTokens.COLOR_TEXT_MUTED)
	_header.add_child(summary_label)

	_annotation = _make_label("", _mono_regular, 11, UiTokens.COLOR_TEXT_DIM)
	_annotation.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_annotation)

	frame_info_label = _make_label("", _mono_regular, 11, UiTokens.COLOR_TEXT_MUTED)
	frame_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(frame_info_label)

	_event_info_label = _make_label("", _mono_regular, 10, UiTokens.COLOR_TEXT_MUTED)
	_event_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_event_info_label.visible = false
	_root.add_child(_event_info_label)


func _build_rail() -> void:
	_rail = PanelContainer.new()
	_rail.name = "TelemetryRail"
	_rail.mouse_filter = Control.MOUSE_FILTER_STOP
	var rail_style := _make_panel_style(UiTokens.COLOR_PANEL, UiTokens.COLOR_LINE, 1, 0)
	_rail.add_theme_stylebox_override("panel", rail_style)
	_root.add_child(_rail)

	var margin := _make_margin(26, 22, 24, 18)
	_rail.add_child(margin)

	var rail_box := VBoxContainer.new()
	rail_box.add_theme_constant_override("separation", 0)
	rail_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(rail_box)

	# Top row: section title + live flow indicator.
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail_box.add_child(top_row)

	top_row.add_child(_make_label("Telemetri", _sans_600, 16, UiTokens.COLOR_TEXT))
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_spacer)

	_flow_dot = ColorRect.new()
	_flow_dot.color = UiTokens.COLOR_TELEMETRY
	_flow_dot.custom_minimum_size = Vector2(7.0, 7.0)
	_flow_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_flow_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(_flow_dot)

	flow_label = _make_label("Akışta", _mono_medium, 11, UiTokens.COLOR_TELEMETRY)
	flow_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(flow_label)

	rail_box.add_child(_make_spacer(6))

	# Time-warp readout. The big number uses 32 px so even "1.000.000×" (192 px)
	# leaves room for the static "zaman hızı" caption inside the 269 px rail
	# content; the propagation/auto-slow state lives on its own line below.
	var warp_row := HBoxContainer.new()
	warp_row.add_theme_constant_override("separation", 10)
	warp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail_box.add_child(warp_row)

	warp_label = _make_label("1.000×", _mono_semibold, 32, UiTokens.COLOR_ACCENT)
	warp_row.add_child(warp_label)

	var warp_caption := _make_label("zaman hızı", _sans_500, 13, UiTokens.COLOR_TEXT_MUTED)
	warp_caption.size_flags_vertical = Control.SIZE_SHRINK_END
	warp_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	warp_row.add_child(warp_caption)

	rail_box.add_child(_make_spacer(1))
	_time_mode_label = _make_label("Canlı N-cisim · sabit adım", _mono_regular, 11, UiTokens.COLOR_TEXT_MUTED)
	rail_box.add_child(_time_mode_label)

	rail_box.add_child(_make_spacer(4))
	rail_box.add_child(_make_hairline(UiTokens.COLOR_LINE))

	# Vessel telemetry rows, measured relative to the vessel's primary body.
	var definitions := [
		["mission_time", "Görev süresi", ""],
		["altitude", "İrtifa", "km"],
		["orbit_radius", "Yörünge yarıçapı", "km"],
		["speed", "Hız", "m/s"],
		["gravity", "Yerçekimi ivmesi", "m/s²"],
		["specific_energy", "Özgül enerji", "MJ/kg"],
	]
	for definition_index in range(definitions.size()):
		var definition: Array = definitions[definition_index]
		_add_telemetry_row(rail_box, definition[0], definition[1], definition[2])
		if definition_index < definitions.size() - 1:
			rail_box.add_child(_make_hairline(Color(UiTokens.COLOR_LINE, 0.62)))

	_build_orbit_panel(rail_box)
	_build_system_diagnostics(rail_box)

	var growing_spacer := Control.new()
	growing_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	growing_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail_box.add_child(growing_spacer)

	var legend_grid := GridContainer.new()
	legend_grid.columns = 2
	legend_grid.add_theme_constant_override("h_separation", 10)
	legend_grid.add_theme_constant_override("v_separation", 4)
	legend_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail_box.add_child(legend_grid)
	_legend_box = legend_grid

	rail_box.add_child(_make_spacer(6))
	# Keep this label single-line: autowrap inside a no-width container reports a
	# huge minimum height before layout and pushes the rail past the viewport.
	_footer_note = _make_label("", _sans_400, 12, UiTokens.COLOR_TEXT_DIM)
	rail_box.add_child(_footer_note)


func _build_orbit_panel(rail_box: VBoxContainer) -> void:
	rail_box.add_child(_make_hairline(Color(UiTokens.COLOR_LINE, 0.62)))
	var orbit_margin := _make_margin(0, 5, 0, 0)
	rail_box.add_child(orbit_margin)

	var orbit_box := VBoxContainer.new()
	orbit_box.name = "OrbitPanel"
	orbit_box.add_theme_constant_override("separation", 2)
	orbit_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orbit_margin.add_child(orbit_box)

	orbit_box.add_child(_make_label("Yörünge", _sans_600, 11, UiTokens.COLOR_TEXT_MUTED))
	_add_compact_row(orbit_box, orbit_labels, "classification", "Sınıf", UiTokens.COLOR_TEXT)
	_add_compact_row(orbit_box, orbit_labels, "apoapsis", "Apoapsis")
	_add_compact_row(orbit_box, orbit_labels, "periapsis", "Periapsis")
	_add_compact_row(orbit_box, orbit_labels, "period", "Periyot")
	_add_compact_row(orbit_box, orbit_labels, "eccentricity", "Dış merkezlik")
	_add_compact_row(orbit_box, orbit_labels, "semi_major_axis", "Yarı-büyük eksen")


func _build_system_diagnostics(rail_box: VBoxContainer) -> void:
	rail_box.add_child(_make_hairline(Color(UiTokens.COLOR_LINE, 0.62)))
	var system_margin := _make_margin(0, 5, 0, 0)
	rail_box.add_child(system_margin)

	var system_box := VBoxContainer.new()
	system_box.name = "SystemDiagnostics"
	system_box.add_theme_constant_override("separation", 2)
	system_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	system_margin.add_child(system_box)

	system_box.add_child(_make_label("Sistem", _sans_600, 11, UiTokens.COLOR_TEXT_MUTED))
	_add_compact_row(system_box, system_labels, "com_drift", "Kütle merkezi sapması")
	_add_compact_row(system_box, system_labels, "momentum_drift", "Σp sapması")
	_add_compact_row(system_box, system_labels, "energy_drift", "Enerji sapması")


func _add_compact_row(
	parent: VBoxContainer,
	target_labels: Dictionary,
	key: String,
	caption: String,
	value_color: Color = UiTokens.COLOR_TEXT_MUTED
) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)

	var caption_label := _make_label(caption, _sans_400, 11, UiTokens.COLOR_TEXT_DIM)
	row.add_child(caption_label)

	var value_label := _make_label("—", _mono_regular, 11, value_color)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(value_label)
	target_labels[key] = value_label


func _rebuild_legend(scenario: ScenarioData) -> void:
	for child in _legend_box.get_children():
		_legend_box.remove_child(child)
		child.queue_free()

	for body in scenario.bodies:
		var swatch := ColorRect.new()
		swatch.color = _legend_color_for_style(scenario.visual_style_for_body(body.id))
		swatch.custom_minimum_size = Vector2(9.0, 9.0)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_make_legend_row(_legend_box, swatch, body.display_name)

	for orbit in scenario.vessel_orbits:
		var swatch := ColorRect.new()
		swatch.color = UiTokens.COLOR_TELEMETRY
		swatch.custom_minimum_size = Vector2(9.0, 9.0)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_make_legend_row(_legend_box, swatch, orbit.display_name)

	var trail_swatch := ColorRect.new()
	trail_swatch.color = UiTokens.COLOR_ACCENT
	trail_swatch.custom_minimum_size = Vector2(15.0, 2.0)
	trail_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trail_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_legend_row(_legend_box, trail_swatch, "Yörünge izi")


func _legend_color_for_style(style: String) -> Color:
	match style:
		"earth":
			return UiTokens.COLOR_EARTH_LIGHT
		"moon":
			return UiTokens.COLOR_MOON_LIGHT
		_:
			return UiTokens.COLOR_GENERIC_LIGHT


func _add_telemetry_row(parent: VBoxContainer, key: String, caption: String, unit: String) -> void:
	var row_margin := MarginContainer.new()
	row_margin.add_theme_constant_override("margin_top", 5)
	row_margin.add_theme_constant_override("margin_bottom", 5)
	row_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row_margin)

	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", -1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_margin.add_child(row)

	row.add_child(_make_label(caption, _sans_500, 12, UiTokens.COLOR_TEXT_MUTED))

	var value_row := HBoxContainer.new()
	value_row.add_theme_constant_override("separation", 6)
	value_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(value_row)

	var value_label := _make_label("0", _mono_medium, 21, UiTokens.COLOR_TEXT)
	value_row.add_child(value_label)
	telemetry_labels[key] = value_label

	if not unit.is_empty():
		var unit_label := _make_label(unit, _mono_regular, 11, UiTokens.COLOR_TEXT_DIM)
		unit_label.size_flags_vertical = Control.SIZE_SHRINK_END
		value_row.add_child(unit_label)


func _make_legend_row(parent: Container, swatch: Control, caption: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)

	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)

	var label := _make_label(caption, _sans_500, 12, UiTokens.COLOR_TEXT_MUTED)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return label


func _build_bottom_bar() -> void:
	_bottom_panel = PanelContainer.new()
	_bottom_panel.name = "ControlBar"
	_bottom_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := _make_panel_style(UiTokens.COLOR_PANEL, UiTokens.COLOR_LINE, 0, 1)
	_bottom_panel.add_theme_stylebox_override("panel", style)
	_root.add_child(_bottom_panel)

	var margin := _make_margin(24, 0, 20, 0)
	_bottom_panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	row.add_child(_make_key_hint("Boşluk", "Duraklat"))
	row.add_child(_make_key_hint("1–7", "Zaman hızı"))
	row.add_child(_make_key_hint("Tekerlek", "Yakınlaştır"))
	row.add_child(_make_key_hint("Sağ tık", "Kaydır"))
	row.add_child(_make_key_hint("T", "Çerçeve"))
	row.add_child(_make_key_hint("F / R", "Sığdır / Sıfırla"))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)


func _make_key_hint(key_text: String, action_text: String) -> HBoxContainer:
	var hint := HBoxContainer.new()
	hint.add_theme_constant_override("separation", 7)
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var keycap := PanelContainer.new()
	keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key_style := _make_panel_style(
		UiTokens.COLOR_PANEL_SOFT, UiTokens.COLOR_LINE_STRONG, 1, 1, 4
	)
	key_style.border_width_right = 1
	key_style.border_width_bottom = 1
	key_style.content_margin_left = 8.0
	key_style.content_margin_right = 8.0
	key_style.content_margin_top = 3.0
	key_style.content_margin_bottom = 3.0
	keycap.add_theme_stylebox_override("panel", key_style)
	keycap.add_child(_make_label(key_text, _mono_medium, 11, UiTokens.COLOR_TEXT))
	hint.add_child(keycap)

	var action := _make_label(action_text, _sans_500, 12, UiTokens.COLOR_TEXT_MUTED)
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.add_child(action)
	return hint


func _build_pause_banner() -> void:
	pause_banner = PanelContainer.new()
	pause_banner.name = "PauseBanner"
	pause_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_banner.custom_minimum_size = Vector2(286.0, 34.0)
	var banner_style := _make_panel_style(
		Color(0.18, 0.13, 0.05, 0.95), UiTokens.COLOR_ACCENT, 1, 1, 6
	)
	banner_style.border_width_right = 1
	banner_style.border_width_bottom = 1
	pause_banner.add_theme_stylebox_override("panel", banner_style)
	pause_banner.visible = false
	_root.add_child(pause_banner)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_banner.add_child(center)
	var label := _make_label(
		"Duraklatıldı / Devam etmek için Boşluk", _mono_medium, 11, UiTokens.COLOR_ACCENT
	)
	center.add_child(label)


func _make_label(text: String, font: Font, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_margin(left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return margin


func _make_spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


func _make_hairline(color: Color) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _make_panel_style(
	background: Color,
	border: Color,
	border_left: int,
	border_top: int,
	corner_radius: int = 0
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.border_width_left = border_left
	style.border_width_top = border_top
	style.corner_radius_top_left = corner_radius
	style.corner_radius_top_right = corner_radius
	style.corner_radius_bottom_right = corner_radius
	style.corner_radius_bottom_left = corner_radius
	style.anti_aliasing = true
	return style
