@abstract
class_name AreaLifecycle
extends RefCounted
## Synchronous ordering for one level's areas. Subclasses supply runtime and storage operations.

var _populated: Dictionary[int, bool] = {}


## Startup discards inactive authored branches without overwriting saved progress.
func prepare_area(area: Node, keep_loaded: bool) -> void:
	_prepare_runtime(area)
	if not keep_loaded:
		_release_area(area)


func is_populated(area: Node) -> bool:
	return _runtime_loaded(area) and _populated.has(area.get_instance_id())


## Optional final setup runs after content exists and before the area counts as populated.
func load_area(area: Node, after_population: Callable = Callable()) -> void:
	if is_populated(area):
		return
	var snapshot := _read_snapshot(area)
	_restore_runtime(area, snapshot)
	_populate_content(area, snapshot)
	if after_population.is_valid():
		after_population.call(area)
	_populated[area.get_instance_id()] = true


func save_area(area: Node) -> void:
	var snapshot := _capture_snapshot(area)
	_store_snapshot(area, snapshot)


func unload_area(area: Node) -> void:
	if area == null or not _runtime_loaded(area):
		return
	save_area(area)
	_release_area(area)


func _release_area(area: Node) -> void:
	var id := area.get_instance_id()
	_unload_runtime(area)
	_populated.erase(id)


@abstract func _prepare_runtime(area: Node) -> void
@abstract func _runtime_loaded(area: Node) -> bool
@abstract func _read_snapshot(area: Node) -> Dictionary
@abstract func _restore_runtime(area: Node, snapshot: Dictionary) -> void
@abstract func _populate_content(area: Node, snapshot: Dictionary) -> void
@abstract func _capture_snapshot(area: Node) -> Dictionary
@abstract func _store_snapshot(area: Node, snapshot: Dictionary) -> void
@abstract func _unload_runtime(area: Node) -> void
