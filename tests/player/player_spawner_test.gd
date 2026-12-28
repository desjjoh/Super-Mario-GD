extends Node
## Runs without project globals, player scripts or a level scene.

const Spawner = preload("res://scripts/player/player_spawner.gd")


func _ready() -> void:
	var players := Node2D.new()
	players.position = Vector2(48, 16)
	players.scale = Vector2(2, 1)
	add_child(players)
	var area := Node2D.new()
	area.position = Vector2(-80, 96)
	add_child(area)
	var marker := Marker2D.new()
	marker.position = Vector2(24, 32)
	area.add_child(marker)

	assert(Spawner.create(null) == null)
	assert(Spawner.create(PackedScene.new()) == null)
	var invalid := _pack(Node.new())
	var rejected := Spawner.create(invalid)
	assert(rejected == null)
	_check_spawn(_pack(Node2D.new()), players, marker)
	_check_spawn(_pack(CharacterBody2D.new()), players, marker)
	assert(players.get_child_count() == 2)
	print("PASS: player creation, configuration and marker placement")
	get_tree().quit()


func _check_spawn(scene: PackedScene, players: Node2D, marker: Marker2D) -> void:
	var player := Spawner.create(scene)
	assert(player != null and player.get_parent() == null)
	var placed := Spawner.place(player, players, null)
	assert(not placed and player.get_parent() == null)
	placed = Spawner.place(player, null, marker)
	assert(not placed and player.get_parent() == null)

	var events: Array = []
	player.ready.connect(func() -> void:
		events.append([player.get_meta("team"), player.global_position])
	)
	player.set_meta("team", 2)
	placed = Spawner.place(player, players, marker)
	assert(placed and player.get_parent() == players)
	assert(events == [[2, Vector2(-56, 128)]])
	assert(player.position == Vector2(-52, 112))
	placed = Spawner.place(player, marker, marker)
	assert(not placed and player.get_parent() == players)
	assert(player.global_position == marker.global_position)


func _pack(root: Node) -> PackedScene:
	var scene := PackedScene.new()
	var result := scene.pack(root)
	root.free()
	assert(result == OK)
	return scene
