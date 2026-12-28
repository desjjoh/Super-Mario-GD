class_name LevelCompletion
extends RefCounted
## One attempt per level. Bind its ticket to callbacks before starting external work.

enum Phase { IDLE, ACTIVE, DISPATCHED }

var _phase := Phase.IDLE
var _ticket := 0
var _presentation: WeakRef

var is_active: bool:
	get:
		return _phase != Phase.IDLE

## Keep the route known through dispatch even if the presentation is freed.
var has_presentation: bool:
	get:
		return _presentation != null

var is_dispatched: bool:
	get:
		return _phase == Phase.DISPATCHED


func begin_direct() -> int:
	return _begin(null)


func begin_presentation(presentation: Object) -> int:
	if not is_instance_valid(presentation):
		return 0
	return _begin(presentation)


func _begin(presentation: Object) -> int:
	if is_active:
		return 0
	_ticket += 1
	_phase = Phase.ACTIVE
	if presentation != null:
		_presentation = weakref(presentation)
	return _ticket


## The owner checks gameplay eligibility and presentation readiness.
func can_dispatch(ticket: int, presentation: Object = null) -> bool:
	if ticket != _ticket or _phase != Phase.ACTIVE:
		return false
	if not has_presentation:
		return presentation == null
	return is_instance_valid(presentation) and _presentation.get_ref() == presentation


## Claim dispatch before calling anything that could synchronously re-enter the level.
func mark_dispatched(ticket: int, presentation: Object = null) -> bool:
	if not can_dispatch(ticket, presentation):
		return false
	_phase = Phase.DISPATCHED
	return true


## Release a successful handoff only after dispatch.
func reset(ticket: int) -> bool:
	if not is_dispatched:
		return false
	return _release(ticket)


## A rejected or interrupted handoff may be cancelled before or after dispatch.
func cancel(ticket: int) -> bool:
	return _release(ticket)


func _release(ticket: int) -> bool:
	if not is_active or ticket != _ticket:
		return false
	_phase = Phase.IDLE
	_presentation = null
	return true
