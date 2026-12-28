extends Node

const Bounds = preload("res://scripts/player/player_screen_bounds.gd")


func _ready() -> void:
	var bounds := Bounds.new()
	bounds.update(Vector2(160, 120), Vector2(256, 240), Vector2.ONE, 7.0)
	assert(bounds.left == 39.0 and bounds.right == 281.0)
	assert(bounds.bottom == 240.0)
	assert(not bounds.is_below(274.0, 34.0))
	assert(bounds.is_below(274.01, 34.0))

	for side: float in [-1.0, 1.0]:
		var edge := 160.0 + side * 121.0
		var speed := side * 150.0
		var inside := edge - side * 0.25
		assert(bounds.clamp_x(inside) == inside)
		assert(bounds.resolve_velocity_x(inside, speed, side) == speed)
		for x: float in [edge, edge + side * 1000.0]:
			assert(bounds.clamp_x(x) == edge)
			assert(bounds.resolve_velocity_x(x, speed, side) == 0.0)
			assert(bounds.resolve_velocity_x(x, speed, 0.0) == 0.0)
			assert(bounds.resolve_velocity_x(x, speed, -side) == speed)
			assert(bounds.resolve_velocity_x(x, -speed, side) == -speed)

	# A new camera sample replaces every limit, including fractional edges.
	bounds.update(Vector2(-8.5, 11.25), Vector2(256, 240), Vector2(2, 1.5))
	assert(bounds.left == -72.5 and bounds.right == 55.5)
	assert(not bounds.is_below(91.25) and bounds.is_below(91.26))
	bounds.update(Vector2(12, 0), Vector2(32, 32), Vector2.ONE, 20.0)
	assert(bounds.clamp_x(-10.0) == 12.0 and bounds.clamp_x(50.0) == 12.0)
	print("PASS: screen edges, reversal momentum, zoom, inset and fall boundary")
	get_tree().quit()
