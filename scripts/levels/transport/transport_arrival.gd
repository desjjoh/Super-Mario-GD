class_name TransportArrival
extends RefCounted
## Resolved world-space placement and optional exit motion.

var position := Vector2.ZERO
var direction := Vector2.ZERO
var distance := 0.0
## Negative values leave framing to the receiving camera.
var camera_sprite_x := -1.0
var control_lock_ticks := 0
