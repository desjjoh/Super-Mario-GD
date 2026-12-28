class_name PlayerSpawner
extends RefCounted
## The caller owns the detached instance until placement succeeds.


static func create(scene: PackedScene) -> Node2D:
	if scene == null or not scene.can_instantiate():
		return null
	var instance := scene.instantiate()
	if instance is Node2D:
		return instance
	if instance != null:
		instance.free()
	return null


## Configure the player before this call so _ready sees the final start state.
static func place(player: Node2D, parent: Node2D, marker: Marker2D) -> bool:
	if not is_instance_valid(player) or player.get_parent() != null:
		return false
	if not is_instance_valid(parent) or not is_instance_valid(marker):
		return false
	if player == parent or player.is_ancestor_of(parent):
		return false

	player.position = parent.to_local(marker.global_position)
	parent.add_child(player)
	if player.get_parent() != parent:
		return false
	player.reset_physics_interpolation()
	return true
