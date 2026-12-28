class_name PlayerScreenBounds
extends RefCounted
## Axis-aligned limits in world coordinates. Refresh after the camera moves.

var left: float
var right: float
var bottom: float


func update(center: Vector2, viewport_size: Vector2, zoom: Vector2, inset: float = 0.0) -> void:
	var half_width := viewport_size.x / zoom.x / 2.0
	var padding := minf(inset, half_width)
	left = center.x - half_width + padding
	right = center.x + half_width - padding
	bottom = center.y + viewport_size.y / zoom.y / 2.0


func clamp_x(x: float) -> float:
	return clampf(x, left, right)


## Inward input preserves outward momentum while the player reverses direction.
func resolve_velocity_x(x: float, velocity_x: float, direction: float) -> float:
	if x <= left and velocity_x < 0.0 and direction <= 0.0:
		return 0.0
	if x >= right and velocity_x > 0.0 and direction >= 0.0:
		return 0.0
	return velocity_x


func is_below(top: float, margin: float = 0.0) -> bool:
	return top > bottom + margin
