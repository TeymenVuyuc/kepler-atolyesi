class_name SimulationStore
extends RefCounted
## Saves and loads simulation snapshots as checksummed JSON envelopes.
##
## Envelope layout:
##   {
##     "format": "kepler_simulation_snapshot",
##     "schema_version": 1,
##     "checksum_sha256": "<sha256 of payload_json exactly as stored>",
##     "payload_json": "<snapshot payload JSON string with hex floats>"
##   }
## The checksum is computed over payload_json before embedding, so verifying
## it never depends on JSON key ordering or number re-formatting.

const FORMAT_NAME := "kepler_simulation_snapshot"
const SCHEMA_VERSION := 1


static func encode(snapshot: SimulationSnapshot) -> String:
	var payload_json := JSON.stringify(snapshot.to_payload())
	var envelope := {
		"format": FORMAT_NAME,
		"schema_version": SCHEMA_VERSION,
		"checksum_sha256": BitCodec.sha256_hex(payload_json),
		"payload_json": payload_json,
	}
	return JSON.stringify(envelope, "\t")


static func decode(text: String) -> SnapshotLoadResult:
	var parser := JSON.new()
	var parse_error := parser.parse(text)
	if parse_error != OK:
		return SnapshotLoadResult.failure(
			"invalid_json",
			"Snapshot is not valid JSON (line %d): %s" % [parser.get_error_line(), parser.get_error_message()]
		)
	if typeof(parser.data) != TYPE_DICTIONARY:
		return SnapshotLoadResult.failure("invalid_envelope", "Snapshot envelope must be a JSON object.")
	var envelope: Dictionary = parser.data
	if typeof(envelope.get("format")) != TYPE_STRING or String(envelope["format"]) != FORMAT_NAME:
		return SnapshotLoadResult.failure("invalid_envelope", "Snapshot envelope has an unknown format.")
	var version_value: Variant = envelope.get("schema_version")
	if typeof(version_value) != TYPE_FLOAT and typeof(version_value) != TYPE_INT:
		return SnapshotLoadResult.failure("invalid_envelope", "Snapshot envelope has no numeric schema_version.")
	var version_number := float(version_value)
	if floor(version_number) != version_number:
		return SnapshotLoadResult.failure("invalid_envelope", "Snapshot envelope schema_version must be an integer.")
	if int(version_number) != SCHEMA_VERSION:
		return SnapshotLoadResult.failure(
			"unsupported_version",
			"Snapshot envelope schema_version %d is not supported (expected %d)."
			% [int(version_number), SCHEMA_VERSION]
		)
	var payload_json_value: Variant = envelope.get("payload_json")
	var checksum_value: Variant = envelope.get("checksum_sha256")
	if typeof(payload_json_value) != TYPE_STRING or typeof(checksum_value) != TYPE_STRING:
		return SnapshotLoadResult.failure(
			"invalid_envelope", "Snapshot envelope must contain payload_json and checksum_sha256 strings."
		)
	var payload_json := String(payload_json_value)
	var stored_checksum := String(checksum_value).to_lower()
	if BitCodec.sha256_hex(payload_json) != stored_checksum:
		return SnapshotLoadResult.failure(
			"checksum_mismatch", "Snapshot payload checksum does not match; the save is corrupted or was modified."
		)

	var payload_parser := JSON.new()
	var payload_error := payload_parser.parse(payload_json)
	if payload_error != OK:
		return SnapshotLoadResult.failure(
			"invalid_payload",
			"Snapshot payload is not valid JSON (line %d): %s"
			% [payload_parser.get_error_line(), payload_parser.get_error_message()]
		)
	if typeof(payload_parser.data) != TYPE_DICTIONARY:
		return SnapshotLoadResult.failure("invalid_payload", "Snapshot payload must be a JSON object.")
	return SimulationSnapshot.from_payload(payload_parser.data)


static func save_file(path: String, snapshot: SimulationSnapshot) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(encode(snapshot))
	file.close()
	return true


static func load_file(path: String) -> SnapshotLoadResult:
	if not FileAccess.file_exists(path):
		return SnapshotLoadResult.failure("file_not_found", "Snapshot file not found: %s" % path)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return SnapshotLoadResult.failure(
			"file_read_error", "Cannot open snapshot file %s (error %d)." % [path, FileAccess.get_open_error()]
		)
	var text := file.get_as_text()
	file.close()
	return decode(text)
