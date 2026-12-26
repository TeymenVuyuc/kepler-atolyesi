extends GutTest


func test_duration_uses_mission_clock_format() -> void:
	assert_eq(TelemetryFormat.format_duration(0.0), "T+ 00:00:00")
	assert_eq(TelemetryFormat.format_duration(3661.0), "T+ 01:01:01")
	assert_eq(TelemetryFormat.format_duration(360000.0), "T+ 100:00:00")
	assert_eq(TelemetryFormat.format_duration(-5.0), "T+ 00:00:00")


func test_integer_grouping_uses_turkish_thousands_separator() -> void:
	assert_eq(TelemetryFormat.format_integer_tr(0), "0")
	assert_eq(TelemetryFormat.format_integer_tr(999), "999")
	assert_eq(TelemetryFormat.format_integer_tr(1000), "1.000")
	assert_eq(TelemetryFormat.format_integer_tr(18371000), "18.371.000")
	assert_eq(TelemetryFormat.format_integer_tr(-1234), "-1.234")


func test_decimal_formatting_uses_turkish_comma_and_normalizes_negative_zero() -> void:
	assert_eq(TelemetryFormat.format_decimal_tr(2.1697, 2), "2,17")
	assert_eq(TelemetryFormat.format_decimal_tr(-10.848, 2), "-10,85")
	assert_eq(TelemetryFormat.format_decimal_tr(0.0, 2), "0,00")
	assert_eq(TelemetryFormat.format_decimal_tr(-0.001, 2), "0,00")
	assert_eq(TelemetryFormat.format_decimal_tr(1234.5, 1), "1234,5")


func test_distance_formatting_rounds_kilometres_and_groups_thousands() -> void:
	assert_eq(TelemetryFormat.format_distance_km(18_371_000.0), "18.371 km")
	assert_eq(TelemetryFormat.format_distance_km(12_345.6, 1), "12,3 km")


func test_speed_gravity_and_energy_units() -> void:
	assert_eq(TelemetryFormat.format_speed_ms(4657.6), "4.658 m/s")
	assert_eq(TelemetryFormat.format_gravity(2.1697), "2,17 m/s²")
	assert_eq(TelemetryFormat.format_specific_energy_mj_per_kg(-10.848e6), "-10,85 MJ/kg")


func test_warp_multiplier_is_grouped_and_uses_multiplication_sign() -> void:
	assert_eq(TelemetryFormat.format_warp(1.0), "1×")
	assert_eq(TelemetryFormat.format_warp(1000.0), "1.000×")
	assert_eq(TelemetryFormat.format_warp(10000.0), "10.000×")


func test_scientific_format_uses_turkish_decimal_and_explicit_exponent() -> void:
	assert_eq(TelemetryFormat.format_scientific(0.0), "0")
	assert_eq(TelemetryFormat.format_scientific(1.2345e-8), "1,23e-8")
	assert_eq(TelemetryFormat.format_scientific(4579.467), "4,58e+3")
	assert_eq(TelemetryFormat.format_scientific(-0.0001234), "-1,23e-4")
	assert_eq(TelemetryFormat.format_scientific(9.996e-3, 2), "1,00e-2")


func test_signed_percent_marks_positive_and_negative_drift() -> void:
	assert_eq(TelemetryFormat.format_signed_percent(0.0, 4), "0,0000 %")
	assert_eq(TelemetryFormat.format_signed_percent(0.01234, 4), "+0,0123 %")
	assert_eq(TelemetryFormat.format_signed_percent(-0.5, 4), "-0,5000 %")
	assert_eq(TelemetryFormat.format_signed_percent(1e-9, 4), "0,0000 %")


func test_compact_distance_switches_units_at_sensible_thresholds() -> void:
	assert_eq(TelemetryFormat.format_compact_distance(0.0), "0,000 m")
	assert_eq(TelemetryFormat.format_compact_distance(0.0004), "0,000 m")
	assert_eq(TelemetryFormat.format_compact_distance(0.0012), "0,001 m")
	assert_eq(TelemetryFormat.format_compact_distance(12.3456), "12,346 m")
	assert_eq(TelemetryFormat.format_compact_distance(1234.0), "1,234 km")
	assert_eq(TelemetryFormat.format_compact_distance(1.5e9), "1,50e+6 km")


func test_orbit_distance_formats_signed_kilometres_and_infinities() -> void:
	assert_eq(TelemetryFormat.format_orbit_distance(19_840_000.0), "19.840 km")
	assert_eq(TelemetryFormat.format_orbit_distance(18_371_000.0), "18.371 km")
	assert_eq(TelemetryFormat.format_orbit_distance(500_000.0), "500,0 km")
	assert_eq(TelemetryFormat.format_orbit_distance(-12_345_000.0), "-12.345 km")
	assert_eq(TelemetryFormat.format_orbit_distance(1.5e12), "1,50e+9 km")
	assert_eq(TelemetryFormat.format_orbit_distance(INF), "Sonsuz")
	assert_eq(TelemetryFormat.format_orbit_distance(-INF), "—")
	assert_eq(TelemetryFormat.format_orbit_distance(NAN), "—")


func test_period_formatting_picks_seconds_minutes_hours_or_days() -> void:
	assert_eq(TelemetryFormat.format_period(45.0), "45,0 sn")
	assert_eq(TelemetryFormat.format_period(1000.0), "16,7 dk")
	assert_eq(TelemetryFormat.format_period(24_780.44), "6 sa 53 dk")
	assert_eq(TelemetryFormat.format_period(3600.0), "1 sa")
	assert_eq(TelemetryFormat.format_period(3660.0), "1 sa 01 dk")
	assert_eq(TelemetryFormat.format_period(2_357_391.0), "27,28 gün")
	assert_eq(TelemetryFormat.format_period(INF), "—")
	assert_eq(TelemetryFormat.format_period(NAN), "—")


func test_nice_scale_bar_length_uses_1_2_5_steps() -> void:
	assert_almost_eq(TelemetryFormat.nice_length_m(150.0), 100.0, 1e-9)
	assert_almost_eq(TelemetryFormat.nice_length_m(3000.0), 2000.0, 1e-9)
	assert_almost_eq(TelemetryFormat.nice_length_m(7000.0), 5000.0, 1e-9)
	assert_almost_eq(TelemetryFormat.nice_length_m(12000.0), 10000.0, 1e-9)
	assert_almost_eq(TelemetryFormat.nice_length_m(5_000_000.0), 5_000_000.0, 1e-6)
	assert_almost_eq(TelemetryFormat.nice_length_m(-10.0), 0.0, 1e-12)
