class_name OrbitalElementsResult
extends RefCounted
## Explicit result for orbital-element extraction (GDScript has no exceptions).
##
## RADIAL means the angular momentum is zero or numerically negligible, so no
## conic elements exist; INVALID covers malformed inputs and bad gravitational
## parameters. In both failure cases error_code is machine-readable and
## elements is null, so callers never see NaN-filled element fields.

enum Status { OK, RADIAL, INVALID }

var status: Status = Status.INVALID
var elements: OrbitalElements = null
var error_code: String = ""
var message: String = ""


static func ok(p_elements: OrbitalElements) -> OrbitalElementsResult:
	var result := OrbitalElementsResult.new()
	result.status = Status.OK
	result.elements = p_elements
	return result


static func failure(
	p_status: Status,
	p_error_code: String,
	p_message: String
) -> OrbitalElementsResult:
	var result := OrbitalElementsResult.new()
	result.status = p_status
	result.error_code = p_error_code
	result.message = p_message
	return result


func is_ok() -> bool:
	return status == Status.OK and elements != null
