class_name UiTokens
extends RefCounted
## Shared visual identity for Kepler Atölyesi's instrument-table look.
##
## Palette: deep petrol ink, warm chart-paper ivory, brass instrument accent,
## and sea-glass telemetry. Typography pairs Instrument Sans for structure with
## IBM Plex Mono for measured values.

const COLOR_INK := Color("07141b")
const COLOR_INK_DEEP := Color("050f15")
const COLOR_PANEL := Color("0a1c24")
const COLOR_PANEL_SOFT := Color("0e242d")
const COLOR_LINE := Color("1b3a43")
const COLOR_LINE_STRONG := Color("2a5661")
const COLOR_TEXT := Color("ece5d3")
const COLOR_TEXT_MUTED := Color("94aaaa")
const COLOR_TEXT_DIM := Color("658287")
const COLOR_ACCENT := Color("e5aa4b")
const COLOR_ACCENT_SOFT := Color("8f6a2f")
const COLOR_TELEMETRY := Color("6fc7bb")
const COLOR_ALERT := Color("e07a5f")

const COLOR_EARTH_DARK := Color("0c2f3a")
const COLOR_EARTH_LIGHT := Color("3d8992")
const COLOR_EARTH_LAND := Color("5f9580")
const COLOR_EARTH_LAND_DARK := Color("427669")

const COLOR_MOON_DARK := Color("343d43")
const COLOR_MOON_LIGHT := Color("b3b0a4")
const COLOR_MOON_CRATER := Color("59636a")
const COLOR_GENERIC_DARK := Color("4a3c2a")
const COLOR_GENERIC_LIGHT := Color("c3914c")

const RAIL_WIDTH := 320.0
const BOTTOM_BAR_HEIGHT := 56.0

const FONT_SANS_PATH := "res://assets/fonts/InstrumentSans-Variable.ttf"
const FONT_MONO_REGULAR_PATH := "res://assets/fonts/IBMPlexMono-Regular.ttf"
const FONT_MONO_MEDIUM_PATH := "res://assets/fonts/IBMPlexMono-Medium.ttf"
const FONT_MONO_SEMIBOLD_PATH := "res://assets/fonts/IBMPlexMono-SemiBold.ttf"


static func sans(weight: int = 500) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = load(FONT_SANS_PATH) as Font
	variation.variation_opentype = {"wght": weight}
	return variation


static func mono_regular() -> Font:
	return load(FONT_MONO_REGULAR_PATH) as Font


static func mono_medium() -> Font:
	return load(FONT_MONO_MEDIUM_PATH) as Font


static func mono_semibold() -> Font:
	return load(FONT_MONO_SEMIBOLD_PATH) as Font
