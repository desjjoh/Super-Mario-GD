extends Node
## This scene also runs in an empty project with only the two portable scripts.

const Trip = preload("res://scripts/levels/transport/transport_trip.gd")
const Arrival = preload("res://scripts/levels/transport/transport_arrival.gd")


func _ready() -> void:
	var trip := Trip.new()
	assert(trip.stage == null and trip.use_cover and not trip.animate)
	var target := RefCounted.new()
	trip.definition = weakref(target)
	trip.area_id = &"room"
	trip.target_id = &"door"
	var retained := trip
	trip = null
	assert(retained.area_id == &"room" and retained.target_id == &"door")
	assert(retained.definition.get_ref() == target)
	target = null
	assert(retained.definition.get_ref() == null)

	var warp := Trip.new()
	warp.stage = PackedScene.new()
	assert(warp.area == null and warp.definition == null and retained.stage == null)
	var arrival := Arrival.new()
	assert(arrival.position == Vector2.ZERO and arrival.direction == Vector2.ZERO)
	assert(arrival.distance == 0.0 and arrival.camera_sprite_x == -1.0)
	assert(arrival.control_lock_ticks == 0)
	arrival.position = Vector2(48, 32)
	arrival.control_lock_ticks = 6
	var next := Arrival.new()
	assert(next.position == Vector2.ZERO and next.control_lock_ticks == 0)
	print("PASS: Portable transport data, weak references and independent defaults.")
	get_tree().quit()
