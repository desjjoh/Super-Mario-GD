extends RefCounted
## Deterministic launch rules. The caller supplies the three sample bytes.

const DELAYS := [16, 96, 32, 72]
const SPEEDS := [14, 5, 6, 14, 28, 32, 16, 12, 30, 34, 24, 20]
const OFFSETS := [128, 48, 64, 128, 48, 80, 80, 112, 32, 64, 128, 160, 112, 64, 144, 104]


class Result:
	var origin: Vector2
	var velocity: Vector2


## Attempts can consume a delay even when no actor is created.
static func get_delay(sample: PackedByteArray) -> int:
	return DELAYS[sample[1] & 3]


## Positions are world pixels. Input speed is px/s, output velocity is px/tick at 60 Hz.
static func calculate(
	player_x: float, speed_x: float, area_top: float, sample: PackedByteArray
) -> Result:
	# Preserve unsigned byte classification for leftward movement.
	var speed := roundi(speed_x / 60.0 * 16.0) & 0xff
	var group := 0 if speed == 0 else 4 if speed < 25 else 8
	var speed_index: int = group + (sample[0] & 3)
	var position_index := speed_index
	if speed == 0 and (sample[1] & 3) != 0:
		position_index = sample[2] & 15
	var toward_left := speed == 0 and (position_index & 2) != 0
	var horizontal := int(SPEEDS[speed_index]) * (-1 if toward_left else 1)
	var displacement := int(OFFSETS[position_index]) * (1 if (position_index & 2) != 0 else -1)
	var result := Result.new()
	result.origin = Vector2(floorf(player_x - 8.0) + displacement, area_top + 248.0)
	result.velocity = Vector2(horizontal / 16.0, -5)
	return result
