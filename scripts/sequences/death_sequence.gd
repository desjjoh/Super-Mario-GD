class_name DeathSequence
extends RefCounted
## Manually advanced in seconds. The owner supplies presentation and audio callbacks.

signal presentation_finished
signal finished

const NO_AUDIO := -1.0

var elapsed := 0.0
var _active := false
var _presentation_done := false
var _audio_done := false
var _has_audio := false
var _audio_limit := 0.0
var _presentation_limit := 0.0


## Omit audio_duration for a silent sequence. A zero-length cue still has a callback.
func begin(fallback_delay: float, presentation_timeout: float, audio_duration := NO_AUDIO) -> void:
	_active = true
	elapsed = 0.0
	_presentation_done = false
	_audio_done = false
	_has_audio = audio_duration != NO_AUDIO
	_audio_limit = maxf(fallback_delay, audio_duration + 1.0) if _has_audio else fallback_delay
	_presentation_limit = maxf(presentation_timeout, _audio_limit)


func complete_presentation() -> void:
	if not _active or _presentation_done:
		return
	_presentation_done = true
	presentation_finished.emit()


func complete_audio() -> void:
	if _active and _has_audio:
		_audio_done = true


func advance(delta: float, presentation_available: bool = true) -> void:
	if not _active:
		return
	elapsed += delta
	if not presentation_available or elapsed >= _presentation_limit:
		complete_presentation()
	# A presentation listener may have cancelled the sequence synchronously.
	if not _active or not _presentation_done:
		return
	if not _audio_done and elapsed < _audio_limit:
		return
	_active = false
	finished.emit()


func cancel() -> void:
	_active = false
