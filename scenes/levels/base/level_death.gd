class_name LevelDeath
extends Node
## Runs an accepted death until the presentation and jingle have finished.

signal presentation_finished(victim: BasePlayer)
signal finished

const SEQUENCE = preload("res://scripts/sequences/death_sequence.gd")

var _sequence := SEQUENCE.new()
var _victim: BasePlayer
var _audio: AudioStreamPlayer
var elapsed: float:
	get:
		return _sequence.elapsed


func _init() -> void:
	_sequence.presentation_finished.connect(_finish_presentation)
	_sequence.finished.connect(finished.emit)


func begin(
	world: Node,
	victim: BasePlayer,
	present: bool,
	sound: AudioStream,
	fallback_delay: float,
	presentation_timeout: float
) -> void:
	_victim = victim
	var duration := sound.get_length() if sound != null else SEQUENCE.NO_AUDIO
	_sequence.begin(fallback_delay, presentation_timeout, duration)
	# Gameplay callbacks stop while cosmetic animations keep advancing.
	for entity in world.find_children("*", "BaseEntity", true, false):
		if entity != victim:
			(entity as BaseEntity).set_gameplay_suspended(true)
	if sound != null:
		_audio = AudioStreamPlayer.new()
		_audio.bus = SoundHandler.NES_MIX_BUS
		_audio.stream = SoundHandler.one_shot_copy(sound)
		add_child(_audio)
		_audio.finished.connect(_sequence.complete_audio)
		_audio.play()
	victim.death_presentation_finished.connect(_sequence.complete_presentation, CONNECT_ONE_SHOT)
	victim.begin_death(present)


func advance(delta: float) -> void:
	_sequence.advance(delta, is_instance_valid(_victim))


func cancel() -> void:
	_sequence.cancel()
	_disconnect_victim()
	_victim = null
	if is_instance_valid(_audio):
		_audio.stop()
		_audio.queue_free()
		_audio = null


func _finish_presentation() -> void:
	_disconnect_victim()
	var victim := _victim if is_instance_valid(_victim) else null
	_victim = null
	presentation_finished.emit(victim)


func _disconnect_victim() -> void:
	if (
		is_instance_valid(_victim)
		and _victim.death_presentation_finished.is_connected(_sequence.complete_presentation)
	):
		_victim.death_presentation_finished.disconnect(_sequence.complete_presentation)


func _exit_tree() -> void:
	cancel()
