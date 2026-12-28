class_name LevelTimer
extends Node
## Advances only when the owning level permits gameplay ticks.

signal expired
signal hurry_started

const COUNTDOWN = preload("res://scripts/timing/countdown_timer.gd")
const TICKS_PER_UNIT := 24
const HURRY_THRESHOLD := 100

# Zero stays on the HUD for one full unit before timeout.
var _countdown := COUNTDOWN.new(TICKS_PER_UNIT, HURRY_THRESHOLD, false)

var ticks_remaining: int:
	get:
		return _countdown.ticks_remaining
	set(value):
		_countdown.ticks_remaining = value

var has_expired: bool:
	get:
		return _countdown.has_expired
	set(value):
		_countdown.has_expired = value

var is_hurry: bool:
	get:
		return _countdown.is_warning
	set(value):
		_countdown.is_warning = value


func start(tick: int, timer_enabled: bool = true) -> void:
	_countdown.start(tick, GameHandler.time_remaining, timer_enabled)


func advance(tick: int) -> void:
	var step := _countdown.advance(tick, GameHandler.time_remaining)
	# Session observers see the new hurry state before the warning cue.
	if step.decrement:
		GameHandler.time_remaining -= 1
	if step.warning_started:
		hurry_started.emit()
	if step.expired:
		expired.emit()
