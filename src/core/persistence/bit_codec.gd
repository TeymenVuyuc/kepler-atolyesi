class_name BitCodec
extends RefCounted
## Lossless text encoding for 64-bit values.
##
## Floats and 64-bit integers are stored as 16 lowercase hex digits of their
## raw IEEE-754 / two's-complement bytes. Unlike decimal JSON numbers, this
## preserves every bit (including -0.0, NaN payloads and large 64-bit RNG
## states), which is required for bit-exact snapshots and replay.


static func encode_float(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return bytes.hex_encode()


static func decode_float(text: String) -> float:
	if not is_valid_float_text(text):
		return NAN
	var bytes := text.hex_decode()
	if bytes.size() != 8:
		return NAN
	return bytes.decode_double(0)


static func is_valid_float_text(value: Variant) -> bool:
	return _is_valid_hex16(value)


static func encode_int64(value: int) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_s64(0, value)
	return bytes.hex_encode()


static func decode_int64(text: String) -> int:
	if not is_valid_int64_text(text):
		return 0
	var bytes := text.hex_decode()
	if bytes.size() != 8:
		return 0
	return bytes.decode_s64(0)


static func is_valid_int64_text(value: Variant) -> bool:
	return _is_valid_hex16(value)


static func sha256_hex(text: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(text.to_utf8_buffer())
	return context.finish().hex_encode()


static func _is_valid_hex16(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var text := String(value)
	if text.length() != 16:
		return false
	for index in range(text.length()):
		var code := text.unicode_at(index)
		var is_digit := code >= 48 and code <= 57
		var is_lower := code >= 97 and code <= 102
		var is_upper := code >= 65 and code <= 70
		if not (is_digit or is_lower or is_upper):
			return false
	return true
