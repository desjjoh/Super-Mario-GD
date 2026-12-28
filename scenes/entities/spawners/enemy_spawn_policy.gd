extends RefCounted
## Gates continuous enemy streams. Each source owns its reset and timing rules.


static func can_advance(level: BaseLevel, area: BaseLevelArea) -> bool:
	if not is_instance_valid(level) or not is_instance_valid(area):
		return false
	if not area.is_active or not area.runtime_loaded or not area.actors_initialized or area.actors_suspended:
		return false
	if (
		level.is_shutdown
		or level.death_in_progress
		or level.completion_in_progress
		or level.transition_in_progress
		or level.area_transport.enemy_spawns_held
		or not level.is_physics_processing()
	):
		return false
	var mario := level.player as Mario
	return not is_instance_valid(mario) or not mario.form_presentation.active
