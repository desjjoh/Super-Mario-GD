class_name RestartSelector
extends RefCounted
## One optional checkpoint per level. Progress and threshold share the caller's units.

enum Destination { START, RESPAWN, CHECKPOINT }

var checkpoint_threshold: float = INF


## Decide from the current progress only. A previous checkpoint choice never latches.
func select(in_opening: bool, has_checkpoint: bool, progress: float = -INF) -> Destination:
	if in_opening:
		return Destination.START
	if has_checkpoint and progress >= checkpoint_threshold:
		return Destination.CHECKPOINT
	return Destination.RESPAWN
