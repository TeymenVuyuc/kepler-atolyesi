class_name ScenarioLoadResult
extends RefCounted
## Explicit result type for scenario loading (GDScript has no exceptions).

var scenario: ScenarioData = null
var error: String = ""


static func ok(p_scenario: ScenarioData) -> ScenarioLoadResult:
	var result := ScenarioLoadResult.new()
	result.scenario = p_scenario
	return result


static func fail(p_error: String) -> ScenarioLoadResult:
	var result := ScenarioLoadResult.new()
	result.error = p_error
	return result


func is_ok() -> bool:
	return scenario != null and error.is_empty()
