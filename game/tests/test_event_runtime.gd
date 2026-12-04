extends SceneTree

const State = preload("res://scripts/core/game_state.gd")
const Runtime = preload("res://scripts/core/event_runtime.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var file := FileAccess.open("res://tests/fixtures/events/wang_old_chess_friend.json", FileAccess.READ)
	assert(file != null, "Event fixture must be readable.")
	var event_data: Variant = JSON.parse_string(file.get_as_text())
	assert(event_data is Dictionary, "Event fixture must be valid JSON.")
	var state := State.new()
	state.calendar["season"] = "spring"
	state.calendar["absolute_day"] = 10
	state.relationships["wang"] = 2
	var runtime := Runtime.new()
	var resolved: Dictionary = runtime.resolve_event(event_data, state)
	assert(resolved.get("ok", false) and resolved.get("started", false), runtime.last_error)
	var actions: Array = resolved.get("actions", [])
	assert(actions.size() == 3, "The interpreter should preserve the ordered action list.")
	assert(actions[0].get("command") == "set_flag")
	assert(actions[1].get("command") == "modify_relationship")
	assert(actions[2].get("command") == "start_quest")
	assert(not state.world_flags.has("wang_old_chess_friend_heard"), "Resolution must not mutate game state.")
	state.world_flags["wang_old_chess_friend_heard"] = true
	var completed_result: Dictionary = runtime.resolve_event(event_data, state)
	assert(completed_result.get("ok", false) and not completed_result.get("started", false), "A completed one-shot event must not trigger again.")
	state.world_flags.erase("wang_old_chess_friend_heard")
	state.relationships["wang"] = 0
	assert(not runtime.resolve_event(event_data, state).get("started", false), "Relationship gates must prevent early events.")

	var invalid_command := event_data.duplicate(true)
	invalid_command["steps"][0]["command"] = "execute_arbitrary_code"
	assert(not runtime.resolve_event(invalid_command, state).get("ok", true), "Unknown commands must be rejected.")

	var invalid_condition := event_data.duplicate(true)
	invalid_condition["conditions"][0]["type"] = "execute_arbitrary_code"
	var invalid_condition_result: Dictionary = runtime.resolve_event(invalid_condition, state)
	assert(not invalid_condition_result.get("ok", true), "Unknown conditions must be rejected as malformed data, not treated as unmet gates.")
	assert(not str(invalid_condition_result.get("error", "")).is_empty(), "Invalid condition failures must explain the problem.")

	var missing_condition_key := event_data.duplicate(true)
	missing_condition_key["conditions"][2].erase("key")
	assert(not runtime.resolve_event(missing_condition_key, state).get("ok", true), "Conditions that require a key must reject missing keys.")

	var invalid_season := event_data.duplicate(true)
	invalid_season["conditions"][0]["value"] = "monsoon"
	assert(not runtime.resolve_event(invalid_season, state).get("ok", true), "Unknown season IDs must be rejected.")

	print("Data-driven event runtime tests passed.")
	quit()
