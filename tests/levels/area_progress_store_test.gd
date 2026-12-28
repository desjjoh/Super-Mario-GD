extends Node
## Runs in an empty project with only the store and this test scene.

const Store = preload("res://scripts/levels/area_progress_store.gd")


func _ready() -> void:
	var store := Store.new()
	store.select_level("forest")
	var data := {"objects": [{"open": true}]}
	store.store_area("forest", &"cave", data)
	data.objects[0].open = false
	var copy := store.get_area("forest", &"cave")
	assert(copy.objects[0].open)
	copy.objects.clear()
	store.store_area("forest", &"lake", {"coins": 2})
	store.select_level("forest")
	store.store_area("other", &"cave", {"stale": true})
	store.forget_level("other")
	assert(store.get_area("other", &"cave").is_empty())
	assert(store.get_area("forest", &"cave").objects[0].open)
	assert(store.get_area("forest", &"lake").coins == 2)
	assert(store.get_area("forest", &"missing").is_empty())

	store.forget_level("forest")
	assert(store.is_empty())
	store.store_area("forest", &"cave", data)
	assert(not store.is_empty())
	store.select_level("forest", true)
	assert(store.is_empty())
	store.store_area("forest", &"lake", data)
	store.select_level("other")
	assert(store.is_empty())
	store.select_level("forest")
	assert(store.get_area("forest", &"lake").is_empty())
	store.store_area("forest", &"lake", data)
	store.clear()
	store.store_area("forest", &"lake", data)
	assert(store.is_empty())
	print("PASS: Portable area snapshots, copy isolation, level selection and reset rules.")
	get_tree().quit()
