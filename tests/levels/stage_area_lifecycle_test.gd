extends Node

const UNDERGROUND := preload("res://scenes/levels/worlds/world 1/1-2.tscn")
const OVERWORLD := preload("res://scenes/levels/worlds/world 2/2-1.tscn")


# Observe the actual adapter. Every hook delegates to the production implementation.
class Trace extends "res://scenes/levels/base/level_area_lifecycle.gd":
	var events: Array[String] = []
	var invalidate_arrival := false

	func record(area: BaseLevelArea, operation: String) -> void:
		events.append("%s.%s" % [area.area_id, operation])

	func _prepare_runtime(area: Node) -> void:
		super(area)
		record(area, "prepare")

	func _read_snapshot(area: Node) -> Dictionary:
		var snapshot := super(area)
		record(area, "read")
		return snapshot

	func _restore_runtime(area: Node, snapshot: Dictionary) -> void:
		super(area, snapshot)
		assert(area.has_node("Layouts") and area.has_node("WorldObjects"))
		record(area, "restore")

	func _populate_content(area: Node, snapshot: Dictionary) -> void:
		super(area, snapshot)
		record(area, "populate")

	func _finish_population(area: BaseLevelArea, starting_at_halfway: bool) -> void:
		super(area, starting_at_halfway)
		assert(not is_populated(area))
		record(area, "setup")

	func load_level_area(area: BaseLevelArea, starting_at_halfway: bool) -> void:
		super(area, starting_at_halfway)
		if invalidate_arrival:
			# Simulate a marker disappearing between validation and arrival resolution.
			area.get_node("Arrival").endpoint_id = &"unavailable"
			invalidate_arrival = false

	func _capture_snapshot(area: Node) -> Dictionary:
		var source := area as BaseLevelArea
		assert(source.runtime_loaded and is_populated(source))
		if _level.is_shutdown:
			assert(not source.is_active and not _level.area_transport.pending)
		elif source.is_active:
			assert(_level.active_area != source and not _level.active_area.is_active)
			assert(is_populated(_level.active_area))
			assert(_level.active_area.get_node("Camera2D").is_current())
		var snapshot := super(area)
		record(area, "capture")
		return snapshot

	func _store_snapshot(area: Node, snapshot: Dictionary) -> void:
		super(area, snapshot)
		var key := (area as BaseLevelArea).area_id
		assert(GameHandler.get_area_progress(_level._progress_key, key) == snapshot)
		record(area, "store")

	func _unload_runtime(area: Node) -> void:
		super(area)
		assert(not area.has_node("Layouts") and not area.has_node("WorldObjects"))
		record(area, "unload")

	func expect(expected: Array) -> void:
		assert(events == expected, "Expected %s, got %s" % [expected, events])
		events.clear()


func _ready() -> void:
	await _check_opening()
	await _check_transfers()
	print("PASS: 1-2 and 2-1 lifecycle order, cancelled transfers, rollback and shutdown.")
	await preload("res://tests/fixtures/finish_test.gd").finish(get_tree())


func _check_opening() -> void:
	var level := UNDERGROUND.instantiate() as BaseLevel
	var trace := Trace.new(level)
	level._area_lifecycle = trace
	add_child(level)
	trace.expect([
		"intro.read", "intro.restore", "intro.populate", "intro.setup",
		"main.prepare", "main.unload", "bonus.prepare", "bonus.unload",
		"intro.prepare", "surface.prepare", "surface.unload"
	])
	for tick in range(420):
		if level.active_area.area_id == &"main":
			break
		await get_tree().physics_frame
	assert(level.active_area.area_id == &"main" and level.active_area.is_active)
	trace.expect([
		"main.read", "main.restore", "main.populate", "main.setup",
		"intro.capture", "intro.store", "intro.unload"
	])
	level.shutdown()
	trace.expect(["main.capture", "main.store"])
	level.free()
	trace.expect([])


func _check_transfers() -> void:
	var level := OVERWORLD.instantiate() as BaseLevel
	var trace := Trace.new(level)
	level._area_lifecycle = trace
	add_child(level)
	trace.expect([
		"main.prepare", "coin_heaven.prepare", "coin_heaven.unload",
		"underground_secret.prepare", "underground_secret.unload",
		"main.read", "main.restore", "main.populate", "main.setup"
	])
	# Exercise deferred transport callbacks without live contacts between scripted placements.
	level.process_mode = Node.PROCESS_MODE_DISABLED
	var main := level.active_area
	var secret := level.get_node("Areas/UndergroundSecret") as BaseLevelArea
	var original := main.get_node("WorldObjects")
	level._load_area(main)
	assert(level.request_area_transfer(&"underground_secret"))
	level.area_transport.cancel(true)
	await get_tree().process_frame
	trace.expect([])
	assert(not level.area_transport.pending and not secret.runtime_loaded)

	trace.invalidate_arrival = true
	assert(level.request_area_transfer(&"underground_secret"))
	await get_tree().process_frame
	trace.expect([
		"underground_secret.read", "underground_secret.restore",
		"underground_secret.populate", "underground_secret.setup",
		"underground_secret.capture", "underground_secret.store", "underground_secret.unload"
	])
	assert(not level.area_transport.pending and not secret.runtime_loaded)
	assert(level.active_area == main and main.is_active and main.get_node("WorldObjects") == original)
	secret.get_node("Arrival").endpoint_id = &"arrival"

	# A failed arrival must leave a previously loaded destination intact.
	level._load_area(secret)
	trace.expect([
		"underground_secret.read", "underground_secret.restore",
		"underground_secret.populate", "underground_secret.setup"
	])
	var existing := secret.get_node("WorldObjects")
	trace.invalidate_arrival = true
	assert(level.request_area_transfer(&"underground_secret"))
	await get_tree().process_frame
	trace.expect([])
	assert(not trace.invalidate_arrival and not level.area_transport.pending)
	assert(level.active_area == main and main.is_active and not secret.is_active)
	assert(trace.is_populated(secret) and secret.get_node("WorldObjects") == existing)
	secret.get_node("Arrival").endpoint_id = &"arrival"
	level._unload_area(secret)
	trace.expect(["underground_secret.capture", "underground_secret.store", "underground_secret.unload"])

	assert(level.request_area_transfer(&"underground_secret"))
	await get_tree().process_frame
	trace.expect([
		"underground_secret.read", "underground_secret.restore",
		"underground_secret.populate", "underground_secret.setup",
		"main.capture", "main.store", "main.unload"
	])
	assert(level.active_area == secret and secret.is_active and not main.runtime_loaded)
	assert(level.request_area_transfer(&"main", &"secret_exit"))
	await get_tree().process_frame
	trace.expect([
		"main.read", "main.restore", "main.populate", "main.setup",
		"underground_secret.capture", "underground_secret.store", "underground_secret.unload"
	])
	assert(level.active_area == main and main.is_active)
	# Shutdown must invalidate the queued transfer before saving the active area once.
	assert(level.request_area_transfer(&"coin_heaven"))
	level.shutdown()
	await get_tree().process_frame
	trace.expect(["main.capture", "main.store"])
	assert(main.runtime_loaded and not main.is_active and not level.area_transport.pending)
	level.shutdown()
	level.free()
	trace.expect([])
