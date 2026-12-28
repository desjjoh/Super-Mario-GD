extends Node

const Countdown = preload("res://scripts/timing/countdown_timer.gd")


func _ready() -> void:
	_check_warning()
	_check_expiration()
	_check_custom_timer()
	print("PASS: countdown phase, duplicate ticks, warnings, restarts and expiration modes")
	get_tree().quit()


func _check_warning() -> void:
	var timer := Countdown.new(24, 100, false)
	timer.start(10, 101)
	var time := 101
	for tick in range(10, 59):
		var step := timer.advance(tick, time)
		assert(step.decrement == (tick == 34 or tick == 58))
		assert(step.warning_started == (tick == 58))
		assert(not step.expired)
		if step.decrement:
			time -= 1
		assert(timer.is_warning == (time < 100))
		var phase := timer.ticks_remaining
		var duplicate := timer.advance(tick, time)
		assert(not duplicate.decrement and not duplicate.warning_started and not duplicate.expired)
		assert(timer.ticks_remaining == phase)
	assert(time == 99)
	# An external time change cannot trigger the same warning twice.
	for tick in range(59, 83):
		var step := timer.advance(tick, 100)
		assert(not step.warning_started)
	timer.start(100, 75)
	assert(timer.is_warning and timer.ticks_remaining == 24)
	timer.start(100, 75, false)
	assert(not timer.is_warning)
	timer.start(100, 0)
	assert(not timer.is_warning)


func _check_expiration() -> void:
	var timer := Countdown.new(24, 100, false)
	timer.start(0, 1)
	var time := 1
	for tick in range(1, 73):
		var step := timer.advance(tick, time)
		assert(step.decrement == (tick == 24))
		if step.decrement:
			time -= 1
		assert(step.expired == (tick == 48))
		assert(timer.has_expired == (tick >= 48))
	timer.start(73, 100)
	assert(not timer.has_expired and not timer.is_warning)
	var resumed := timer.advance(900, 100)
	assert(not resumed.decrement and timer.ticks_remaining == 23)


func _check_custom_timer() -> void:
	var timer := Countdown.new(2)
	timer.start(0, 1)
	var first := timer.advance(1, 1)
	assert(not first.decrement and not timer.is_warning)
	var last := timer.advance(2, 1)
	assert(last.decrement and last.expired and not last.warning_started)
	var after := timer.advance(3, 0)
	assert(not after.decrement and not after.expired and not after.warning_started)

	var short_timer := Countdown.new(1, 3)
	short_timer.start(20, 3)
	var warning := short_timer.advance(21, 3)
	assert(warning.decrement and warning.warning_started and not warning.expired)
