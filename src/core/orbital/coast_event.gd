class_name CoastEvent
extends RefCounted
## A scheduled event on a coasting trajectory. The same type is used for
## scenario watch definitions (time_s unused) and for events produced by
## CoastEventScheduler (time_s = absolute simulation time in seconds).

enum Kind { PERIAPSIS, APOAPSIS, RADIUS_CROSSING }

const DIRECTION_ANY := 0
const DIRECTION_INBOUND := -1
const DIRECTION_OUTBOUND := 1

var kind: Kind = Kind.RADIUS_CROSSING
var event_id: String = ""
var label: String = ""
var vessel_id: String = ""
var body_id: String = ""
var time_s: float = 0.0
var radius_m: float = 0.0
var direction: int = DIRECTION_ANY


static func create(
	p_kind: Kind,
	p_event_id: String,
	p_label: String,
	p_vessel_id: String,
	p_body_id: String,
	p_time_s: float = 0.0,
	p_radius_m: float = 0.0,
	p_direction: int = DIRECTION_ANY
) -> CoastEvent:
	var event := CoastEvent.new()
	event.kind = p_kind
	event.event_id = p_event_id
	event.label = p_label
	event.vessel_id = p_vessel_id
	event.body_id = p_body_id
	event.time_s = p_time_s
	event.radius_m = p_radius_m
	event.direction = p_direction
	return event
