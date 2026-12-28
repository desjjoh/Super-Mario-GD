extends Node
## Exercise the real stages, player death state, level-owned audio and restart director.

signal stepped

var events: Array[StringName] = []


func _physics_process(_delta: float) -> void:
	stepped.emit()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 200
	# Fit three deaths in the runner's frame budget. Keep the actual death, TIME UP
	# and Game Over durations and shorten only the level introduction card.
	var card := GameHandler.transitions.get_definition(&"level").stages[0] as TransitionStage
	var card_frames := card.minimum_frames
	card.minimum_frames = 8
	var game := preload("res://scenes/main/game.tscn").instantiate()
	game.start_stage_override = null
	game.start_with_title = false
	game.starting_lives = 4
	add_child(game)
	var level := await _wait_for_start("1-1")
	GameHandler.transitions.started.connect(_on_transition)
	await _check_pit(level)
	var loaded := GameHandler.load_level(game.stages[2], true)
	assert(loaded)
	level = await _wait_for_start("1-3")
	await _check_checkpoint(level)
	await _check_replacement(GameHandler.current_level, game.stages[3])
	await _check_game_over(GameHandler.current_level)
	GameHandler.transitions.started.disconnect(_on_transition)
	card.minimum_frames = card_frames
	game.free()
	await stepped
	print("PASS: 1-1 pit, 1-3 timeout checkpoint, cancelled death and 1-4 TIME UP to Game Over.")
	await preload("res://tests/fixtures/finish_test.gd").finish(get_tree())


func _on_transition(_id: int, kind: StringName) -> void:
	events.append(kind)


func _observe(level: BaseLevel) -> void:
	events.clear()
	level.death_started.connect(func(): events.append(&"accepted"))
	level.death_sequence.presentation_finished.connect(_on_retired)
	level.death_sequence.finished.connect(_on_finished)


func _on_retired(victim: BasePlayer) -> void:
	assert(victim.is_shutdown and victim.is_queued_for_deletion())
	assert(GameHandler.current_level.player == null and GameHandler.current_player == null)
	events.append(&"retired")


func _on_finished() -> void:
	assert(GameHandler.current_level.death_in_progress and not GameHandler.transitions.busy)
	assert(events.has(&"retired"))
	events.append(&"finished")


func _wait_for_start(label: String) -> BaseLevel:
	for tick in range(900):
		var level := GameHandler.current_level
		if is_instance_valid(level) and level.has_started and not level.death_in_progress:
			if not GameHandler.transitions.busy:
				assert(level.stage_label == label and GameHandler.current_player == level.player)
				assert(level.player.can_read_controller_input())
				return level
		await stepped
	assert(false, "Stage did not start: " + label)
	return null


func _check_pit(level: BaseLevel) -> void:
	_observe(level)
	var player := level.player
	# Start above the first two-tile gap and let normal physics cross the fall boundary.
	player.body.global_position = Vector2(1120, 180)
	player.body.velocity = Vector2.ZERO
	var camera := get_viewport().get_camera_2d() as LevelCamera
	camera.snap_to_arrival(player.body)
	for tick in range(90):
		await stepped
		if level.death_in_progress:
			break
	assert(level.death_reason == BaseLevel.DeathReason.NORMAL)
	assert(events == [&"retired", &"accepted"])
	assert(level.death_sequence._audio.playing)
	assert(GameHandler.player_status.lives == 2)
	var restarted := await _wait_for_start("1-1")
	assert(restarted != level and restarted.entry_mode == BaseLevel.EntryMode.RESPAWN)
	assert(restarted.player.body.global_position.x == 48.0)
	assert(events == [&"retired", &"accepted", &"finished", &"level"])
	assert(GameHandler.player_status.lives == 2)


func _expire_timer(level: BaseLevel) -> void:
	_observe(level)
	GameHandler.time_remaining = 0
	var phase := level.level_timer.ticks_remaining
	for tick in range(phase):
		assert(not level.death_in_progress)
		await stepped
	assert(level.timer_expired and level.death_reason == BaseLevel.DeathReason.TIMEOUT)
	assert(events == [&"accepted"] and level.death_sequence._audio.playing)
	assert(level.player.state_machine.current_state is MarioDeadState)
	var duplicate := level.on_death(level.player)
	assert(not duplicate)


func _check_checkpoint(level: BaseLevel) -> void:
	level.player.body.global_position = level.halfway_spawn.global_position
	var camera := get_viewport().get_camera_2d() as LevelCamera
	var half_width := camera.get_viewport_rect().size.x / (2.0 * camera.zoom.x)
	camera.global_position.x = camera.world_halfway_camera_left + half_width
	camera.force_update_scroll()
	await _expire_timer(level)
	assert(level.death_restart_entry == BaseLevel.EntryMode.HALFWAY_RESPAWN)
	assert(GameHandler.player_status.lives == 1)
	var restarted := await _wait_for_start("1-3")
	assert(restarted != level and restarted.entry_mode == BaseLevel.EntryMode.HALFWAY_RESPAWN)
	assert(restarted.player.body.global_position == restarted.halfway_spawn.global_position)
	camera = get_viewport().get_camera_2d() as LevelCamera
	assert(camera.scroll_left_limit == 1024.0)
	assert(GameHandler.time_remaining == restarted.starting_time)
	assert(events == [&"accepted", &"retired", &"finished", &"time_up", &"level"])
	assert(GameHandler.player_status.lives == 1)


func _check_replacement(level: BaseLevel, next_stage: PackedScene) -> void:
	_observe(level)
	var victim := level.player
	var accepted := level.on_death(victim, true)
	assert(accepted and events == [&"accepted"] and level.death_sequence._audio.playing)
	var old_sequence := level.death_sequence
	var loaded := GameHandler.load_level(next_stage, true)
	assert(loaded and level.is_shutdown and old_sequence._audio == null)
	# The old nodes still exist until the end of the frame. Late callbacks must be inert.
	victim.death_presentation_finished.emit()
	old_sequence.advance(20.0)
	await stepped
	var replacement := await _wait_for_start("1-4")
	assert(replacement.entry_mode == BaseLevel.EntryMode.STAGE_START)
	assert(events == [&"accepted"] and GameHandler.player_status.lives == 0)


func _check_game_over(level: BaseLevel) -> void:
	await _expire_timer(level)
	assert(GameHandler.player_status.lives == -1)
	for tick in range(1200):
		await stepped
		if GameHandler.flow == GameHandler.GameFlow.TITLE and not GameHandler.transitions.busy:
			break
	assert(GameHandler.flow == GameHandler.GameFlow.TITLE)
	assert(events == [&"accepted", &"retired", &"finished", &"time_up", &"game_over"])
	assert(GameHandler.player_status.lives == 3)
