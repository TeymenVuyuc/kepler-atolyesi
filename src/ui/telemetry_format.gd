class_name TelemetryFormat
extends RefCounted
## Presentation-only formatting helpers. Physics stays in SI units; this class
## turns those values into concise Turkish-locale strings for the HUD.


static func format_duration(seconds: float) -> String:
	var total_seconds := int(floor(maxf(seconds, 0.0) + 1e-9))
	var hours := total_seconds / 3600
	var minutes := (total_seconds % 3600) / 60
	var secs := total_seconds % 60
	return "T+ %02d:%02d:%02d" % [hours, minutes, secs]


static func format_integer_tr(value: int) -> String:
	var negative := value < 0
	var digits := str(absi(value))
	var grouped := ""
	while digits.length() > 3:
		var cut := digits.length() - 3
		grouped = "." + digits.substr(cut, 3) + grouped
		digits = digits.substr(0, cut)
	return ("-" if negative else "") + digits + grouped


static func format_decimal_tr(value: float, decimals: int = 2) -> String:
	var places := maxi(decimals, 0)
	var zero_threshold := 0.5 * pow(10.0, -places)
	var normalized := 0.0 if absf(value) < zero_threshold else value
	var format_string := "%." + str(places) + "f"
	return (format_string % normalized).replace(".", ",")


static func format_distance_km(meters: float, decimals: int = 0) -> String:
	var kilometres := meters / 1000.0
	if decimals <= 0:
		return "%s km" % format_integer_tr(roundi(kilometres))
	return "%s km" % format_decimal_tr(kilometres, decimals)


static func format_speed_ms(meters_per_second: float) -> String:
	return "%s m/s" % format_integer_tr(roundi(meters_per_second))


static func format_gravity(acceleration_mps2: float) -> String:
	return "%s m/s²" % format_decimal_tr(acceleration_mps2, 2)


static func format_specific_energy_mj_per_kg(joules_per_kg: float) -> String:
	return "%s MJ/kg" % format_decimal_tr(joules_per_kg / 1_000_000.0, 2)


static func format_warp(multiplier: float) -> String:
	return "%s×" % format_integer_tr(roundi(multiplier))


static func format_scientific(value: float, decimals: int = 2) -> String:
	if not is_finite(value):
		return "—"
	if value == 0.0:
		return "0"
	var places := maxi(decimals, 0)
	var negative := value < 0.0
	var magnitude := absf(value)
	var exponent := int(floor(log(magnitude) / log(10.0)))
	var mantissa: float = magnitude / pow(10.0, exponent)
	var rounding_scale: float = pow(10.0, places)
	var rounded: float = round(mantissa * rounding_scale) / rounding_scale
	if rounded >= 10.0:
		rounded /= 10.0
		exponent += 1
	var format_string := "%." + str(places) + "f"
	var mantissa_text := (format_string % rounded).replace(".", ",")
	var exponent_sign := "+" if exponent >= 0 else ""
	return "%s%se%s%d" % [("-" if negative else ""), mantissa_text, exponent_sign, exponent]


static func format_signed_percent(value_percent: float, decimals: int = 4) -> String:
	var places := maxi(decimals, 0)
	var text := format_decimal_tr(value_percent, places)
	var threshold := 0.5 * pow(10.0, -places)
	if value_percent > 0.0 and absf(value_percent) >= threshold:
		text = "+" + text
	return "%s %%" % text


static func format_compact_distance(meters: float) -> String:
	if not is_finite(meters):
		return "—"
	var magnitude := absf(meters)
	if magnitude < 0.001:
		return "0,000 m"
	if magnitude < 1000.0:
		return "%s m" % format_decimal_tr(meters, 3)
	if magnitude < 1.0e9:
		return "%s km" % format_decimal_tr(meters / 1000.0, 3)
	return "%s km" % format_scientific(meters / 1000.0)


static func format_orbit_distance(meters: float) -> String:
	if is_nan(meters) or is_inf(meters) and meters < 0.0:
		return "—"
	if is_inf(meters):
		return "Sonsuz"
	var kilometres := meters / 1000.0
	var magnitude := absf(kilometres)
	if magnitude >= 1.0e9:
		return "%s km" % format_scientific(kilometres)
	if magnitude >= 1000.0:
		return "%s km" % format_integer_tr(roundi(kilometres))
	return "%s km" % format_decimal_tr(kilometres, 1)


static func format_period(seconds: float) -> String:
	if not is_finite(seconds) or seconds < 0.0:
		return "—"
	if seconds < 60.0:
		return "%s sn" % format_decimal_tr(seconds, 1)
	if seconds < 3600.0:
		return "%s dk" % format_decimal_tr(seconds / 60.0, 1)
	if seconds < 86400.0:
		var total_seconds := int(floor(seconds + 1e-9))
		var hours := total_seconds / 3600
		var minutes := (total_seconds % 3600) / 60
		if minutes == 0:
			return "%d sa" % hours
		return "%d sa %02d dk" % [hours, minutes]
	return "%s gün" % format_decimal_tr(seconds / 86400.0, 2)


static func nice_length_m(target_meters: float) -> float:
	## Largest 1/2/5 * 10^n value not exceeding target_meters (for a scale bar).
	if target_meters <= 0.0 or not is_finite(target_meters):
		return 0.0
	var exponent := int(floor(log(target_meters) / log(10.0)))
	var base := pow(10.0, exponent)
	var fraction := target_meters / base
	var nice := 1.0
	if fraction >= 5.0 - 1e-9:
		nice = 5.0
	elif fraction >= 2.0 - 1e-9:
		nice = 2.0
	return nice * base
