extends Node

const Sequence = preload("res://scripts/sequences/death_sequence.gd")

var sequence := Sequence.new()
var events: Array[String] = []


func _ready() -> void:
	sequence.presentation_finished.connect(func(): events.append("presentation"))
	sequence.finished.connect(func(): events.append("finished"))
	_check_callbacks()
	_check_limits()
	_check_cancellation()
	print("PASS: death sequence callback order, timeouts, cancellation and reuse")
	get_tree().quit()


func _check_callbacks() -> void:
	for audio_first in [true, false]:
		events.clear()
		sequence.begin(1.0, 10.0, 0.5)
		if audio_first:
			sequence.complete_audio()
		else:
			sequence.complete_presentation()
		sequence.advance(0.125)
		assert(events == ([] if audio_first else ["presentation"]))
		sequence.complete_presentation()
		sequence.complete_audio()
		assert(events == ["presentation"])
		sequence.advance(0.125)
		assert(events == ["presentation", "finished"])
		sequence.complete_presentation()
		sequence.complete_audio()
		sequence.advance(5.0)
		assert(sequence.elapsed == 0.25 and events.size() == 2)


func _check_limits() -> void:
	events.clear()
	sequence.begin(0.5, 2.0)
	sequence.complete_presentation()
	sequence.complete_audio()
	sequence.advance(0.375)
	assert(events == ["presentation"])
	sequence.advance(0.125)
	assert(events == ["presentation", "finished"])

	events.clear()
	sequence.begin(0.25, 3.0, 0.5)
	sequence.advance(0.125, false)
	assert(events == ["presentation"])
	sequence.advance(1.25)
	assert(events.size() == 1)
	sequence.advance(0.125)
	assert(events == ["presentation", "finished"])

	events.clear()
	sequence.begin(0.5, 0.25, 1.0)
	sequence.advance(1.875)
	assert(events.is_empty())
	sequence.advance(0.125)
	assert(events == ["presentation", "finished"])


func _check_cancellation() -> void:
	events.clear()
	sequence.begin(0.0, 1.0, 0.5)
	sequence.cancel()
	sequence.complete_audio()
	sequence.complete_presentation()
	sequence.advance(5.0)
	assert(events.is_empty() and sequence.elapsed == 0.0)

	sequence.begin(0.0, 1.0)
	sequence.presentation_finished.connect(sequence.cancel, CONNECT_ONE_SHOT)
	sequence.advance(1.0)
	sequence.advance(1.0)
	assert(events == ["presentation"] and sequence.elapsed == 1.0)

	events.clear()
	sequence.begin(0.0, 1.0)
	sequence.complete_presentation()
	assert(events == ["presentation"])
	sequence.advance(0.0)
	assert(events == ["presentation", "finished"])
