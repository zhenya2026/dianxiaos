extends SceneTree

const State = preload("res://scripts/core/game_state.gd")
const QuestSystem = preload("res://scripts/systems/quest_system.gd")
const EventRuntime = preload("res://scripts/core/event_runtime.gd")
const Executor = preload("res://scripts/systems/event_action_executor.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var quest_system := QuestSystem.new()
	assert(quest_system.load_collection("res://data/quests/catalog.json"), quest_system.last_error)
	var file := FileAccess.open("res://data/events/catalog.json", FileAccess.READ)
	assert(file != null, "Story event catalog must be readable.")
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	assert(parsed is Dictionary and parsed.get("records", []) is Array)
	var event_data: Dictionary = parsed["records"][0]
	var state := State.new()
	state.calendar["season"] = "spring"
	state.relationships["wang"] = 10
	var runtime := EventRuntime.new()
	var resolved := runtime.resolve_event(event_data, state)
	assert(resolved.get("ok", false) and resolved.get("started", false), runtime.last_error)
	var executor := Executor.new()
	var execution := executor.execute(resolved.get("actions", []), state, quest_system)
	assert(execution.get("ok", false), execution.get("error", ""))
	assert(state.world_flags.get("wang_old_chess_friend_heard", false))
	assert(state.relationships["wang"] == 11)
	assert(state.quests["find_old_chess_friend"]["status"] == "active")
	var repeated := runtime.resolve_event(event_data, state)
	assert(repeated.get("ok", false) and not repeated.get("started", true), "One-shot NPC story events must not repeat.")

	var winter_state := State.new()
	winter_state.calendar["season"] = "winter"
	winter_state.relationships["wang"] = 20
	var winter_result := runtime.resolve_event(event_data, winter_state)
	assert(winter_result.get("ok", false) and not winter_result.get("started", true), "Season gates must suppress the story event.")
	print("Story event and quest integration tests passed.")
	quit()
