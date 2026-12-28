class_name CountdownTimer
extends RefCounted
## The caller owns the remaining units and decides which ticks count.


class Step:
	var decrement := false
	var warning_started := false
	var expired := false


var ticks_per_unit: int
var warning_threshold: int
var expire_on_zero: bool

var ticks_remaining: int
var has_expired := false
var is_warning := false
var _last_tick := -1


func _init(unit_ticks: int, threshold: int = 0, expire_immediately: bool = true) -> void:
	ticks_per_unit = maxi(1, unit_ticks)
	warning_threshold = maxi(0, threshold)
	expire_on_zero = expire_immediately
	ticks_remaining = ticks_per_unit


## Starting below the threshold sets warning state without a crossing event.
func start(tick: int, remaining: int, timer_enabled: bool = true) -> void:
	ticks_remaining = ticks_per_unit
	_last_tick = tick
	has_expired = false
	is_warning = timer_enabled and remaining > 0 and remaining < warning_threshold


## Skipped tick IDs never cause catch-up. Apply the decrement before notifying listeners.
func advance(tick: int, remaining: int) -> Step:
	var step := Step.new()
	if has_expired or tick == _last_tick:
		return step
	_last_tick = tick
	ticks_remaining -= 1
	if ticks_remaining > 0:
		return step

	ticks_remaining = ticks_per_unit
	step.decrement = remaining > 0
	step.warning_started = step.decrement and not is_warning and remaining == warning_threshold
	is_warning = is_warning or step.warning_started
	step.expired = remaining <= 0 or (expire_on_zero and remaining == 1)
	has_expired = step.expired
	return step
