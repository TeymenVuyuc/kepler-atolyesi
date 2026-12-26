class_name SnapshotLoadResult
extends RefCounted
## Explicit result for snapshot decoding/loading and payload validation.

var snapshot: SimulationSnapshot = null
var simulation: Simulation = null
var error_code: String = ""
var error: String = ""


static func ok(p_snapshot: SimulationSnapshot, p_simulation: Simulation) -> SnapshotLoadResult:
	var result := SnapshotLoadResult.new()
	result.snapshot = p_snapshot
	result.simulation = p_simulation
	return result


static func failure(p_error_code: String, p_error: String) -> SnapshotLoadResult:
	var result := SnapshotLoadResult.new()
	result.error_code = p_error_code
	result.error = p_error
	return result


func is_ok() -> bool:
	return snapshot != null and simulation != null and error_code.is_empty()
