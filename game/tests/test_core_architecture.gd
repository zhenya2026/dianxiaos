extends SceneTree

const State = preload("res://scripts/core/game_state.gd")
const SaveManager = preload("res://scripts/core/save_manager.gd")
const Registry = preload("res://scripts/core/data_registry.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var state := State.new()
	state.calendar["absolute_day"] = 12
	state.inventory["白菜"] = 4
	var manager := SaveManager.new()
	assert(manager.save_state(state, "architecture_test"), manager.last_error)
	var loaded := manager.load_state("architecture_test")
	assert(loaded != null, manager.last_error)
	assert(int(loaded.calendar["absolute_day"]) == 12)
	assert(int(loaded.inventory["白菜"]) == 4)
	var registry := Registry.new()
	assert(registry.load_collection("crops", "res://data/farming/crops.json") == false, "Registry must reject catalogs without a records array.")
	assert(not registry.errors.is_empty())
	var unsupported := {"schema_version": 999, "calendar": {}, "player": {}, "inventory": {}, "relationships": {}, "quests": {}, "world_flags": {}}
	assert(not state.from_dictionary(unsupported), "Future save schemas must be rejected.")
	print("Core architecture tests passed.")
	quit()
