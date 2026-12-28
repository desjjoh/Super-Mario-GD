extends Node
## Portable room fixture. Only the lifecycle and snapshot store are needed.

const Store = preload("res://scripts/levels/area_progress_store.gd")


class Rooms extends "res://scripts/levels/area_lifecycle.gd":
	var store := Store.new()
	var events: Array[String] = []

	func _prepare_runtime(_area: Node) -> void:
		events.append("prepare")

	func _runtime_loaded(area: Node) -> bool:
		return area.has_meta("loaded")

	func _read_snapshot(area: Node) -> Dictionary:
		events.append("read")
		return store.get_area("house", area.name)

	func _restore_runtime(area: Node, snapshot: Dictionary) -> void:
		events.append("restore")
		area.set_meta("loaded", true)
		area.set_meta("floor", snapshot.get("floor", 0))

	func _populate_content(area: Node, snapshot: Dictionary) -> void:
		events.append("populate")
		assert(_runtime_loaded(area) and not is_populated(area))
		area.set_meta("items", snapshot.get("items", []))

	func finish_setup(area: Node) -> void:
		assert(area.has_meta("items") and not is_populated(area))
		events.append("setup")

	func _capture_snapshot(area: Node) -> Dictionary:
		assert(_runtime_loaded(area))
		events.append("capture")
		return {"floor": area.get_meta("floor"), "items": area.get_meta("items")}

	func _store_snapshot(area: Node, snapshot: Dictionary) -> void:
		assert(_runtime_loaded(area))
		events.append("store")
		store.store_area("house", area.name, snapshot)

	func _unload_runtime(area: Node) -> void:
		events.append("unload")
		area.remove_meta("loaded")
		area.remove_meta("floor")
		area.remove_meta("items")

	func expect(expected: Array) -> void:
		assert(events == expected, "Expected %s, got %s" % [expected, events])
		events.clear()


func _ready() -> void:
	var rooms := Rooms.new()
	rooms.store.select_level("house")
	var hall := Node.new()
	hall.name = "hall"
	hall.set_meta("loaded", true)
	var attic := Node.new()
	attic.name = "attic"
	attic.set_meta("loaded", true)
	rooms.store.store_area("house", attic.name, {"floor": 2, "items": ["book"]})

	rooms.prepare_area(hall, true)
	rooms.prepare_area(attic, false)
	rooms.expect(["prepare", "prepare", "unload"])
	assert(not rooms.is_populated(hall) and not rooms.is_populated(attic))
	rooms.load_area(hall, rooms.finish_setup)
	rooms.expect(["read", "restore", "populate", "setup"])
	assert(rooms.is_populated(hall))
	rooms.load_area(hall, rooms.finish_setup)
	rooms.expect([])

	hall.set_meta("items", ["lamp"])
	rooms.save_area(hall)
	rooms.expect(["capture", "store"])
	assert(rooms.is_populated(hall))
	hall.set_meta("items", ["key"])
	assert(rooms.store.get_area("house", hall.name).items == ["lamp"])

	# Load the destination while the previous room still exists.
	rooms.load_area(attic)
	rooms.expect(["read", "restore", "populate"])
	assert(attic.get_meta("floor") == 2 and attic.get_meta("items") == ["book"])
	assert(rooms.is_populated(hall) and rooms.is_populated(attic))
	rooms.unload_area(hall)
	rooms.expect(["capture", "store", "unload"])
	assert(not rooms.is_populated(hall) and rooms.is_populated(attic))
	rooms.unload_area(hall)
	rooms.unload_area(null)
	rooms.expect([])

	# Even if runtime branches already exist again, content needs repopulation.
	hall.set_meta("loaded", true)
	assert(not rooms.is_populated(hall))
	rooms.load_area(hall, rooms.finish_setup)
	rooms.expect(["read", "restore", "populate", "setup"])
	assert(hall.get_meta("items") == ["key"])
	assert(attic.get_meta("items") == ["book"])
	rooms.unload_area(attic)
	rooms.unload_area(hall)
	rooms.expect(["capture", "store", "unload", "capture", "store", "unload"])
	attic.free()
	hall.free()
	print("PASS: Area preparation, load, save, unload, duplicate guards and room restoration.")
	get_tree().quit()
