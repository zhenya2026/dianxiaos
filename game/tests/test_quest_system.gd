extends SceneTree

const State = preload("res://scripts/core/game_state.gd")
const QuestSystem = preload("res://scripts/systems/quest_system.gd")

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

	var invalid := QuestSystem.new()
	assert(not invalid.register_definitions([{"id":"broken","objectives":[{"id":"bad","event":"teleport","target_id":"x","required":1}]}]))
	assert(not invalid.last_error.is_empty(), "Malformed quest data must provide an actionable error.")
	print("Data-driven quest system tests passed.")
	quit()
