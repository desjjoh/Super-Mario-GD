extends Node

const Completion = preload("res://scripts/sequences/level_completion.gd")

var completion := Completion.new()


func _ready() -> void:
	_check_direct()
	_check_presentation()
	_check_stale_callbacks()
	_check_freed_presentation()
	print("PASS: direct and presented completion, dispatch guards, cancellation and reuse")
	get_tree().quit()


func _check_idle() -> void:
	assert(not completion.is_active and not completion.has_presentation)
	assert(not completion.is_dispatched and not completion.can_dispatch(0))


func _check_direct() -> void:
	_check_idle()
	var ticket := completion.begin_direct()
	assert(ticket > 0 and completion.is_active and not completion.has_presentation)
	var duplicate := completion.begin_direct()
	assert(duplicate == 0 and completion.can_dispatch(ticket))
	var rejected := completion.begin_presentation(self)
	assert(rejected == 0)
	var early_reset := completion.reset(ticket)
	assert(not early_reset)
	var wrong_route := completion.mark_dispatched(ticket, self)
	assert(not wrong_route)
	var accepted := completion.mark_dispatched(ticket)
	assert(accepted and completion.is_dispatched and completion.is_active)
	var repeated := completion.mark_dispatched(ticket)
	assert(not repeated)
	var blocked := completion.begin_direct()
	assert(blocked == 0)
	var released := completion.reset(ticket)
	assert(released)
	_check_idle()


func _check_presentation() -> void:
	var invalid := completion.begin_presentation(null)
	assert(invalid == 0)
	_check_idle()
	var ticket := completion.begin_presentation(self)
	assert(ticket > 0 and completion.has_presentation)
	var other := RefCounted.new()
	var duplicate := completion.begin_presentation(other)
	assert(duplicate == 0 and completion.can_dispatch(ticket, self))
	var missing := completion.mark_dispatched(ticket)
	var wrong := completion.mark_dispatched(ticket, other)
	assert(not missing and not wrong)
	var accepted := completion.mark_dispatched(ticket, self)
	assert(accepted and completion.is_dispatched and completion.has_presentation)
	var repeated := completion.mark_dispatched(ticket, self)
	assert(not repeated)
	var cancelled := completion.cancel(ticket)
	assert(cancelled)
	_check_idle()


func _check_stale_callbacks() -> void:
	var first := completion.begin_presentation(self)
	var late_dispatch := completion.mark_dispatched.bind(first, self)
	var cancelled := completion.cancel(first)
	assert(cancelled)
	var repeated := completion.cancel(first)
	assert(not repeated)
	var retry := completion.begin_presentation(self)
	assert(retry > first)
	var dispatched: bool = late_dispatch.call()
	var stale_cancel := completion.cancel(first)
	assert(not dispatched and not stale_cancel and completion.can_dispatch(retry, self))
	var accepted := completion.mark_dispatched(retry, self)
	assert(accepted)
	var stale_reset := completion.reset(first)
	assert(not stale_reset and completion.is_dispatched and completion.has_presentation)
	var released := completion.reset(retry)
	assert(released)
	var direct := completion.begin_direct()
	assert(direct > retry and not completion.has_presentation)
	var aborted := completion.cancel(direct)
	assert(aborted)
	_check_idle()


func _check_freed_presentation() -> void:
	var owner_object := RefCounted.new()
	var reference := weakref(owner_object) as WeakRef
	var ticket := completion.begin_presentation(owner_object)
	owner_object = null
	assert(reference.get_ref() == null)
	assert(completion.has_presentation and not completion.can_dispatch(ticket))
	var wrong_route := completion.mark_dispatched(ticket)
	assert(not wrong_route)
	var released := completion.cancel(ticket)
	assert(released)
	_check_idle()
