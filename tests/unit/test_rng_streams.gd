extends GutTest


func _draw(rng: RandomNumberGenerator, count: int) -> Array[int]:
	var values: Array[int] = []
	for _index in range(count):
		values.append(rng.randi())
	return values


func test_same_seed_and_stream_name_reproduce_the_same_sequence() -> void:
	var first := RngStreams.new(123456)
	var second := RngStreams.new(123456)

	var first_values := _draw(first.stream("contracts"), 20)
	var second_values := _draw(second.stream("contracts"), 20)

	assert_eq(first_values, second_values)
	var different_master := RngStreams.new(123457)
	assert_ne(_draw(different_master.stream("contracts"), 20), first_values)


func test_streams_from_the_same_seed_are_independent() -> void:
	var staged := RngStreams.new(777)
	_draw(staged.stream("weather"), 150)
	var weather_then_failures := _draw(staged.stream("failures"), 10)

	var fresh := RngStreams.new(777)
	var failures_only := _draw(fresh.stream("failures"), 10)

	assert_eq(weather_then_failures, failures_only,
		"drawing from one stream must not change another stream")
	assert_ne(_draw(fresh.stream("weather"), 10), failures_only,
		"different stream names must derive different sequences")


func test_creating_a_new_stream_does_not_disturb_an_existing_one() -> void:
	var streams := RngStreams.new(42)
	var first := _draw(streams.stream("a"), 5)
	_draw(streams.stream("brand_new_stream"), 50)
	var second := _draw(streams.stream("a"), 5)

	var reference := RngStreams.new(42)
	_draw(reference.stream("a"), 5)
	assert_eq(second, _draw(reference.stream("a"), 5))
	assert_eq(first.size(), 5)


func test_snapshot_and_restore_resume_exact_sequences_through_json() -> void:
	var streams := RngStreams.new(20261226)
	_draw(streams.stream("contracts"), 17)
	_draw(streams.stream("failures"), 3)
	var snapshot := streams.snapshot()
	var serialized := JSON.stringify(snapshot)
	var restored := RngStreams.from_snapshot(JSON.parse_string(serialized))

	var original_continuation := _draw(streams.stream("contracts"), 15)
	var restored_continuation := _draw(restored.stream("contracts"), 15)
	assert_eq(restored_continuation, original_continuation)
	assert_eq(_draw(streams.stream("failures"), 8), _draw(restored.stream("failures"), 8))
	assert_eq(_draw(streams.stream("never_used_before"), 5), _draw(restored.stream("never_used_before"), 5),
		"not-yet-created streams must still derive the same seed after restore")
