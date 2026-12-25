extends GutTest

var accumulator: FixedStepAccumulator


func before_each() -> void:
	accumulator = FixedStepAccumulator.new(1.0, 5000)


func test_accumulates_real_time_into_fixed_steps() -> void:
	assert_eq(accumulator.advance(0.4, 1.0), 0)
	assert_almost_eq(accumulator.pending_time_s(), 0.4, 1e-12)
	assert_eq(accumulator.advance(0.6, 1.0), 1)
	assert_almost_eq(accumulator.pending_time_s(), 0.0, 1e-12)


func test_time_warp_multiplies_simulated_time() -> void:
	var steps := accumulator.advance(0.25, 1000.0)

	assert_eq(steps, 250)
	assert_almost_eq(accumulator.pending_time_s(), 0.0, 1e-12)


func test_fractional_remainder_is_preserved() -> void:
	assert_eq(accumulator.advance(0.25, 10.0), 2)
	assert_almost_eq(accumulator.pending_time_s(), 0.5, 1e-12)
	assert_eq(accumulator.advance(0.05, 10.0), 1)
	assert_almost_eq(accumulator.pending_time_s(), 0.0, 1e-12)


func test_ten_tenths_of_a_second_produce_one_step_without_float_drift() -> void:
	var total_steps := 0

	for index in range(10):
		total_steps += accumulator.advance(0.1, 1.0)

	assert_eq(total_steps, 1)
	assert_almost_eq(accumulator.pending_time_s(), 0.0, 1e-9)


func test_step_cap_prevents_spiral_of_death_and_drops_backlog() -> void:
	var capped := FixedStepAccumulator.new(1.0, 5)

	assert_eq(capped.advance(0.5, 100.0), 5)
	assert_almost_eq(capped.pending_time_s(), 0.0, 1e-12)
	assert_eq(capped.advance(0.01, 1.0), 0)
	assert_almost_eq(capped.pending_time_s(), 0.01, 1e-12)


func test_negative_and_zero_inputs_do_not_step_or_rewind_time() -> void:
	assert_eq(accumulator.advance(-2.0, 10.0), 0)
	assert_eq(accumulator.advance(1.0, -10.0), 0)
	assert_eq(accumulator.advance(0.0, 1000.0), 0)
	assert_almost_eq(accumulator.pending_time_s(), 0.0, 1e-12)


func test_reset_discards_pending_fraction() -> void:
	assert_eq(accumulator.advance(0.7, 1.0), 0)
	accumulator.reset()

	assert_almost_eq(accumulator.pending_time_s(), 0.0, 1e-12)
	assert_eq(accumulator.advance(0.2, 1.0), 0)
