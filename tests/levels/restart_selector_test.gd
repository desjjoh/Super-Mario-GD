extends Node
## No level, camera, markers or autoloads are required.

const Selector = preload("res://scripts/levels/restart_selector.gd")


func _ready() -> void:
	var selector := Selector.new()
	assert(selector.select(false, true, 1408.0) == Selector.Destination.RESPAWN)
	selector.checkpoint_threshold = 1280.0
	assert(selector.select(false, true) == Selector.Destination.RESPAWN)
	assert(selector.select(false, false, 1408.0) == Selector.Destination.RESPAWN)
	assert(selector.select(false, true, 1279.99) == Selector.Destination.RESPAWN)
	assert(selector.select(false, true, 1280.0) == Selector.Destination.CHECKPOINT)
	assert(selector.select(false, true, 1408.0) == Selector.Destination.CHECKPOINT)
	assert(selector.select(false, true, 896.0) == Selector.Destination.RESPAWN)
	assert(selector.select(true, true, 1408.0) == Selector.Destination.START)
	assert(selector.select(true, false) == Selector.Destination.START)

	var other := Selector.new()
	other.checkpoint_threshold = -32.5
	assert(other.select(false, true, -32.5) == Selector.Destination.CHECKPOINT)
	assert(selector.select(false, true, -32.5) == Selector.Destination.RESPAWN)
	print("PASS: restart priority, optional checkpoint, threshold and independent decisions")
	get_tree().quit()
