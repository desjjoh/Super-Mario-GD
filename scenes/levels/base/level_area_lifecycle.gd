class_name LevelAreaLifecycle
extends "res://scripts/levels/area_lifecycle.gd"
## Adapts the portable lifecycle to one level's runtime branches, content and progress.

var _level: BaseLevel


func _init(level: BaseLevel) -> void:
	_level = level


func load_level_area(area: BaseLevelArea, starting_at_halfway: bool) -> void:
	load_area(area, _finish_population.bind(starting_at_halfway))


func _prepare_runtime(area: Node) -> void:
	(area as BaseLevelArea).prepare_runtime()


func _runtime_loaded(area: Node) -> bool:
	return (area as BaseLevelArea).runtime_loaded


func _read_snapshot(area: Node) -> Dictionary:
	return GameHandler.get_area_progress(_level._progress_key, (area as BaseLevelArea).area_id)


func _restore_runtime(area: Node, snapshot: Dictionary) -> void:
	(area as BaseLevelArea).load_runtime(snapshot)


func _populate_content(area: Node, snapshot: Dictionary) -> void:
	_level.area_content.populate(area as BaseLevelArea, snapshot.get("entities", {}))


func _finish_population(area: BaseLevelArea, starting_at_halfway: bool) -> void:
	# The camera is recreated when returning to a streamed-out area.
	if (
		_level.entry_mode == BaseLevel.EntryMode.HALFWAY_RESPAWN
		and area == _level.get_node("Areas/MainArea")
	):
		var camera := area.get_node("Camera2D") as LevelCamera
		camera.halfway_left_limit_active = camera.halfway_check_enabled
		if starting_at_halfway and camera.halfway_left_limit_active:
			var view_width := camera.get_viewport_rect().size.x / camera.zoom.x
			var right_edge := floorf(camera.scroll_left_limit + view_width) - 1.0
			_level.area_content.skip_enemy_spawns_before(area, right_edge)
	if _level.ending_presentation != null:
		_level.ending_presentation.bind_area(area)


func _capture_snapshot(area: Node) -> Dictionary:
	return _level.area_content.capture(area as BaseLevelArea)


func _store_snapshot(area: Node, snapshot: Dictionary) -> void:
	GameHandler.store_area_progress(
		_level._progress_key, (area as BaseLevelArea).area_id, snapshot, _level
	)


func _unload_runtime(area: Node) -> void:
	(area as BaseLevelArea).unload_runtime()
