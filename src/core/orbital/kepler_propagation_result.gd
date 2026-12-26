class_name KeplerPropagationResult
extends RefCounted
## Explicit result for analytic two-body propagation.

enum Status { OK, INVALID_INPUT, NOT_CONVERGED }

var status: Status = Status.INVALID_INPUT
var state: FrameState = null
var error_code: String = ""
var message: String = ""
var iterations: int = 0


static func ok(p_state: FrameState, p_iterations: int) -> KeplerPropagationResult:
	var result := KeplerPropagationResult.new()
	result.status = Status.OK
	result.state = p_state
	result.iterations = p_iterations
	return result


static func failure(p_error_code: String, p_message: String) -> KeplerPropagationResult:
	var result := KeplerPropagationResult.new()
	result.error_code = p_error_code
	result.message = p_message
	return result


func is_ok() -> bool:
	return status == Status.OK and state != null
