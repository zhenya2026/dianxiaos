extends SceneTree

const State = preload("res://scripts/core/game_state.gd")
const QuestSystem = preload("res://scripts/systems/quest_system.gd")
const Executor = preload("res://scripts/systems/event_action_executor.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var quests := QuestSystem.new()
	assert(quests.load_collection("res://tests/fixtures/quests/quest_catalog.json"), quests.last_error)
	var executor := Executor.new()
	var state := State.new()
	state.inventory["cabbage"] = 3
	state.relationships["wang"] = 4
	var started := executor.execute([
		{"command":"set_flag","args":{"key":"met_wang","value":true}},
		{"command":"give_item","args":{"item_id":"cornmeal","count":2}},
		{"command":"remove_item","args":{"item_id":"cabbage","count":1}},
		{"command":"modify_relationship","args":{"npc_id":"wang","delta":3}},
		{"command":"start_quest","args":{"quest_id":"buy_household_goods"}},
		{"command":"warp","args":{"map_id":"market","spawn_id":"front_gate"}},
		{"command":"play_animation","args":{"actor_id":"player","animation":"wave"}},
		{"command":"set_weather","args":{"weather":"rain"}}
	], state, quests)
	assert(started.get("ok", false), started.get("error", ""))
	assert(state.world_flags["met_wang"])
	assert(state.inventory["cornmeal"] == 2 and state.inventory["cabbage"] == 2)
	assert(state.relationships["wang"] == 7)
	assert(state.quests["buy_household_goods"]["status"] == "active")
	assert(state.system_data["weather"] == "rain")
	assert(started.get("effects", []).size() == 2, "Presentation-only commands must be returned as effects.")

	var rollback_state := State.new()
	rollback_state.inventory["rice"] = 1
	var failed := executor.execute([
		{"command":"set_flag","args":{"key":"must_not_commit","value":true}},
		{"command":"remove_item","args":{"item_id":"rice","count":2}}
	], rollback_state, quests)
	assert(not failed.get("ok", true), "Insufficient inventory must reject the whole transaction.")
	assert(not rollback_state.world_flags.has("must_not_commit"), "Failed event batches must not partially mutate state.")
	assert(rollback_state.inventory["rice"] == 1)

	state.calendar["absolute_day"] = 4
	quests.record_progress("purchase", "cornmeal", 1, state)
	quests.record_progress("purchase", "eggs", 2, state)
	assert(quests.is_ready_to_complete("buy_household_goods", state))
	var completion := executor.execute([
		{"command":"complete_quest","args":{"quest_id":"buy_household_goods"}}
	], state, quests)
	assert(completion.get("ok", false), completion.get("error", ""))
	assert(state.quests["buy_household_goods"]["status"] == "completed")
	assert(state.player["money"] == 8)
	assert(state.world_flags["first_supply_trip_complete"])
	print("Event action transaction tests passed.")
	quit()
