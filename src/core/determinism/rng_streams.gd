class_name RngStreams
extends RefCounted
## Named deterministic random streams derived from one master seed.
##
## Each stream name hashes independently to a 64-bit seed (SHA-256 of
## "<master_seed>:<stream_name>"), so drawing from one stream never advances
## another, and creating a new stream never changes existing streams. The
## snapshot stores each created stream's seed and internal state as lossless
## 64-bit hex values.

const FORMAT_VERSION := 1

var master_seed: int = 0
var _streams: Dictionary = {}


func _init(p_master_seed: int = 0) -> void:
	master_seed = p_master_seed


func stream(stream_name: String) -> RandomNumberGenerator:
	if not _streams.has(stream_name):
		var rng := RandomNumberGenerator.new()
		rng.seed = _derive_seed(stream_name)
		_streams[stream_name] = rng
	return _streams[stream_name]


func snapshot() -> Dictionary:
	var encoded_streams := {}
	for stream_name in _streams.keys():
		var rng: RandomNumberGenerator = _streams[stream_name]
		encoded_streams[stream_name] = {
			"seed": BitCodec.encode_int64(rng.seed),
			"state": BitCodec.encode_int64(rng.state),
		}
	return {
		"format_version": FORMAT_VERSION,
		"master_seed": BitCodec.encode_int64(master_seed),
		"streams": encoded_streams,
	}


static func from_snapshot(data: Dictionary) -> RngStreams:
	if typeof(data) != TYPE_DICTIONARY:
		return RngStreams.new(0)
	var master := 0
	var master_text: Variant = data.get("master_seed")
	if BitCodec.is_valid_int64_text(master_text):
		master = BitCodec.decode_int64(String(master_text))
	var restored := RngStreams.new(master)
	var streams_data: Variant = data.get("streams")
	if typeof(streams_data) == TYPE_DICTIONARY:
		for stream_name in (streams_data as Dictionary).keys():
			var entry: Variant = streams_data[stream_name]
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var seed_text: Variant = (entry as Dictionary).get("seed")
			var state_text: Variant = (entry as Dictionary).get("state")
			if not BitCodec.is_valid_int64_text(seed_text) or not BitCodec.is_valid_int64_text(state_text):
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = BitCodec.decode_int64(String(seed_text))
			rng.state = BitCodec.decode_int64(String(state_text))
			restored._streams[String(stream_name)] = rng
	return restored


func _derive_seed(stream_name: String) -> int:
	var digest := BitCodec.sha256_hex("%d:%s" % [master_seed, stream_name])
	return BitCodec.decode_int64(digest.substr(0, 16))
