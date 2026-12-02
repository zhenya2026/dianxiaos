extends SceneTree

const RelationshipModelScript = preload("res://scripts/systems/relationship_model.gd")
const MemoryBookScript = preload("res://scripts/systems/memory_book.gd")
const NPCScheduleScript = preload("res://scripts/systems/npc_schedule.gd")

func _initialize() -> void:
	_test_relationship_model()
	_test_memory_book()
	_test_npc_schedule()
	_test_npc_data()
	print("Gameplay systems tests passed.")
	quit(0)

func _test_relationship_model() -> void:
	var model = RelationshipModelScript.new()
	model.apply_interaction("wang", "first_meeting", 1.0)
	var before_gift: Dictionary = model.get_relationship("wang")
	model.apply_interaction("wang", "gift", 2.0)
	var after_gift: Dictionary = model.get_relationship("wang")
	assert(float(after_gift["familiarity"]) > float(before_gift["familiarity"]), "A gift should increase familiarity.")
	assert(is_equal_approx(float(after_gift["trust"]), float(before_gift["trust"])), "A gift must not manufacture trust.")
	model.apply_interaction("wang", "kept_promise", 1.0, "promise_tools", 3)
	var after_promise: Dictionary = model.get_relationship("wang")
	assert(float(after_promise["trust"]) > float(after_gift["trust"]), "Keeping a promise should build trust.")
	assert(after_promise["shared_memories"].has("promise_tools"), "Shared memory id should be attached to the relationship.")
	var restored = RelationshipModelScript.new()
	restored.from_dict(model.to_dict())
	assert(restored.get_relationship("wang")["stage"] == after_promise["stage"], "Relationship save/load should preserve stage.")

func _test_memory_book() -> void:
	var book = MemoryBookScript.new()
	var first: bool = book.record_memory("wang_chess_01", "院里的棋局", "王大爷教我下棋。", 2, "下午", "courtyard", ["wang"], "bond", ["chapter_1"])
	assert(first, "A new memory should be recorded.")
	assert(not book.record_memory("wang_chess_01", "重复记录", "不应重复。", 2, "下午", "courtyard"), "Duplicate memory ids should be rejected.")
	assert(book.get_count() == 1, "Memory count should remain unique.")
	var restored = MemoryBookScript.new()
	restored.from_dict(book.to_dict())
	assert(restored.has_memory("wang_chess_01"), "Memory save/load should preserve entries.")
	assert(restored.get_chapter_entries("chapter_1").size() == 1, "Chapter filter should find the memory.")

func _test_npc_schedule() -> void:
	var resolver = NPCScheduleScript.new()
	var schedule: Array[Dictionary] = [
		{"start_minute": 420, "end_minute": 1020, "location": "factory", "activity": "work", "weekdays": [1, 2, 3, 4, 5], "priority": 1},
		{"start_minute": 1020, "end_minute": 1320, "location": "home", "activity": "rest", "priority": 1},
		{"start_minute": 1320, "end_minute": 360, "location": "street", "activity": "walk", "weather": ["clear"], "priority": 2}
	]
	var fallback: Dictionary = {"location": "home", "activity": "sleep"}
	var work: Dictionary = resolver.resolve_activity(schedule, 480, 2, "summer", "clear", fallback)
	assert(work.get("location") == "factory", "Weekday morning should resolve to work.")
	var night_walk: Dictionary = resolver.resolve_activity(schedule, 1380, 6, "summer", "clear", fallback)
	assert(night_walk.get("activity") == "walk", "Cross-midnight schedule should resolve.")
	var rainy_night: Dictionary = resolver.resolve_activity(schedule, 1380, 6, "summer", "rain", fallback)
	assert(rainy_night.get("activity") == "sleep", "Weather filters should fall back when unmatched.")

func _test_npc_data() -> void:
	var file := FileAccess.open("res://data/npcs/major_npcs.json", FileAccess.READ)
	assert(file != null, "Major NPC data file should exist.")
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	assert(parsed is Dictionary, "Major NPC data should be valid JSON.")
	var npcs: Array = parsed.get("npcs", [])
	assert(npcs.size() >= 5, "Initial major NPC data should include five residents.")
	var resolver = NPCScheduleScript.new()
	for npc in npcs:
		assert(not str(npc.get("id", "")).is_empty(), "Every NPC needs a stable id.")
		assert(not npc.get("schedule", []).is_empty(), "Every major NPC needs a daily schedule.")
		var current: Dictionary = resolver.resolve_activity(npc["schedule"], 600, 2, "summer", "clear", {"location": npc.get("home_location", "")})
		assert(not str(current.get("location", "")).is_empty(), "Schedule resolution must return a location.")
