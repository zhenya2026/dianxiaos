extends SceneTree

const State = preload("res://scripts/core/game_state.gd")
const QuestSystem = preload("res://scripts/systems/quest_system.gd")
const SaveManager = preload("res://scripts/core/save_manager.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var quests := QuestSystem.new()
	assert(quests.load_collection("res://tests/fixtures/quests/quest_catalog.json"), quests.last_error)
	var state := State.new()
	state.calendar["absolute_day"] = 3
	assert(not quests.can_start("help_repair_bicycle", state), "Prerequisites must gate dependent quests.")
	assert(quests.start_quest("buy_household_goods", state).get("ok", false), quests.last_error)
	assert(not quests.start_quest("buy_household_goods", state).get("ok", true), "An active quest cannot be accepted twice.")
	quests.record_progress("purchase", "cornmeal", 1, state)
	assert(not quests.is_ready_to_complete("buy_household_goods", state), "All objectives must be completed.")
	quests.record_progress("purchase", "eggs", 1, state)
	quests.record_progress("purchase", "eggs", 8, state)
	assert(quests.is_ready_to_complete("buy_household_goods", state), "Objective progress must clamp at its required count.")
	var completed := quests.complete_quest("buy_household_goods", state)
	assert(completed.get("ok", false), quests.last_error)
	assert(completed.get("rewards", []).size() == 2, "Rewards must be returned for the reward executor.")
	assert(state.quests["buy_household_goods"]["status"] == "completed")
	assert(quests.can_start("help_repair_bicycle", state), "A completed prerequisite must unlock the next quest.")
	assert(quests.start_quest("help_repair_bicycle", state).get("ok", false))
	quests.record_progress("talk", "zhao", 1, state)
	assert(quests.is_ready_to_complete("help_repair_bicycle", state))
	var save_manager := SaveManager.new()
	assert(save_manager.save_state(state, "quest_system_test"), save_manager.last_error)
	var restored := save_manager.load_state("quest_system_test")
	assert(restored != null, save_manager.last_error)
	assert(restored.quests["buy_household_goods"]["status"] == "completed")
	assert(restored.quests["help_repair_bicycle"]["status"] == "active", "Quest progress and status must survive a save round-trip.")

	var invalid := QuestSystem.new()
	assert(not invalid.register_definitions([{"id":"broken","objectives":[{"id":"bad","event":"teleport","target_id":"x","required":1}]}]))
	assert(not invalid.last_error.is_empty(), "Malformed quest data must provide an actionable error.")
	var cyclic := QuestSystem.new()
	assert(not cyclic.register_definitions([
		{"id":"cycle_a","prerequisites":["cycle_b"],"objectives":[{"id":"a","event":"talk","target_id":"npc","required":1}]},
		{"id":"cycle_b","prerequisites":["cycle_a"],"objectives":[{"id":"b","event":"talk","target_id":"npc","required":1}]}
	]), "Cyclic prerequisites must be rejected.")
	var invalid_reward := QuestSystem.new()
	assert(not invalid_reward.register_definitions([
		{"id":"bad_reward","objectives":[{"id":"objective","event":"talk","target_id":"npc","required":1}],"rewards":[{"type":"item","amount":2}]}
	]), "Malformed reward payloads must be rejected before gameplay.")
	print("Data-driven quest system tests passed.")
	quit()
