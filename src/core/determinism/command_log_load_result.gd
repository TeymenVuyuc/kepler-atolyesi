class_name CommandLogLoadResult
extends RefCounted

var log: CommandLog = null
var error_code: String = ""
var error: String = ""


static func ok(p_log: CommandLog) -> CommandLogLoadResult:
	var result := CommandLogLoadResult.new()
	result.log = p_log
	return result


static func failure(p_error_code: String, p_error: String) -> CommandLogLoadResult:
	var result := CommandLogLoadResult.new()
	result.error_code = p_error_code
	result.error = p_error
	return result


func is_ok() -> bool:
	return log != null and error_code.is_empty()
