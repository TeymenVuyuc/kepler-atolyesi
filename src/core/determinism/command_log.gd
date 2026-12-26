class_name CommandLog
extends RefCounted
## Ordered log of SimulationCommands for deterministic replay.
##
## Format (also the JSON on-disk shape):
##   { "format_version": 1, "commands": [
##       {"kind": "advance_steps", "steps": 3},
##       {"kind": "advance_coast", "delta_time_hex": "<16 hex digits>"} ] }

const FORMAT_VERSION := 1

var commands: Array[SimulationCommand] = []


func record_steps(count: int) -> void:
	append_command(SimulationCommand.advance_steps(count))


func record_coast(delta_time_s: float) -> void:
	append_command(SimulationCommand.advance_coast(delta_time_s))


func append_command(command: SimulationCommand) -> bool:
	if command == null or not command.is_valid():
		return false
	commands.append(command)
	return true


func size() -> int:
	return commands.size()


func apply_range(
	simulation: Simulation,
	coast_propagator: KeplerCoastPropagator,
	start_index: int = 0,
	count: int = -1
) -> bool:
	if simulation == null or start_index < 0 or start_index > commands.size():
		return false
	var end_index := commands.size()
	if count >= 0:
		end_index = start_index + count
	if end_index > commands.size():
		return false
	if start_index == end_index:
		return true
	for index in range(start_index, end_index):
		if not commands[index].apply(simulation, coast_propagator):
			return false
	return true


func to_dict() -> Dictionary:
	var encoded_commands: Array = []
	for command in commands:
		encoded_commands.append(command.to_dict())
	return {"format_version": FORMAT_VERSION, "commands": encoded_commands}


func to_json_text() -> String:
	return JSON.stringify(to_dict(), "\t")


static func from_json_text(text: String) -> CommandLogLoadResult:
	var parser := JSON.new()
	var parse_error := parser.parse(text)
	if parse_error != OK:
		return CommandLogLoadResult.failure(
			"invalid_json",
			"Command log is not valid JSON (line %d): %s" % [parser.get_error_line(), parser.get_error_message()]
		)
	if typeof(parser.data) != TYPE_DICTIONARY:
		return CommandLogLoadResult.failure("invalid_format", "Command log root must be a JSON object.")
	return from_dict(parser.data)


static func from_dict(data: Dictionary) -> CommandLogLoadResult:
	if typeof(data) != TYPE_DICTIONARY:
		return CommandLogLoadResult.failure("invalid_format", "Command log must be an object.")
	var version_value: Variant = data.get("format_version")
	if typeof(version_value) != TYPE_FLOAT and typeof(version_value) != TYPE_INT:
		return CommandLogLoadResult.failure("invalid_format", "Command log has no numeric format_version.")
	var version_number := float(version_value)
	if floor(version_number) != version_number:
		return CommandLogLoadResult.failure("invalid_format", "Command log format_version must be an integer.")
	if int(version_number) != FORMAT_VERSION:
		return CommandLogLoadResult.failure(
			"unsupported_version",
			"Command log format_version %d is not supported (expected %d)."
			% [int(version_number), FORMAT_VERSION]
		)
	var raw_commands: Variant = data.get("commands")
	if typeof(raw_commands) != TYPE_ARRAY:
		return CommandLogLoadResult.failure("invalid_format", "Command log 'commands' must be an array.")
	var log := CommandLog.new()
	var index := 0
	for raw_command in raw_commands:
		if typeof(raw_command) != TYPE_DICTIONARY:
			return CommandLogLoadResult.failure("invalid_command", "Command at index %d must be an object." % index)
		var command := SimulationCommand.from_dict(raw_command)
		if command == null:
			return CommandLogLoadResult.failure("invalid_command", "Command at index %d is invalid." % index)
		log.commands.append(command)
		index += 1
	return CommandLogLoadResult.ok(log)
