class_name AreaProgressStore
extends RefCounted
## In-memory area snapshots for one selected level. Callers control when a visit ends.

var _level_key := ""
var _snapshots: Dictionary[StringName, Dictionary] = {}


func select_level(level_key: String, force_reset := false) -> void:
	if force_reset or _level_key != level_key:
		_snapshots.clear()
		_level_key = level_key


func store_area(level_key: String, area_id: StringName, data: Dictionary) -> void:
	if level_key == _level_key:
		_snapshots[area_id] = data.duplicate(true)


func get_area(level_key: String, area_id: StringName) -> Dictionary:
	if level_key != _level_key or not _snapshots.has(area_id):
		return {}
	return _snapshots[area_id].duplicate(true)


## Discard snapshots while keeping the same level selected for a restart.
func forget_level(level_key: String) -> void:
	if level_key == _level_key:
		_snapshots.clear()


func clear() -> void:
	_snapshots.clear()
	_level_key = ""


func is_empty() -> bool:
	return _snapshots.is_empty()
