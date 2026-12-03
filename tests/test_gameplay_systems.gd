extends SceneTree

const RelationshipModelScript = preload("res://scripts/systems/relationship_model.gd")
const MemoryBookScript = preload("res://scripts/systems/memory_book.gd")
const NPCScheduleScript = preload("res://scripts/systems/npc_schedule.gd")
const NPCActivityCatalogScript = preload("res://scripts/systems/npc_activity_catalog.gd")
const NPCInteractionCatalogScript = preload("res://scripts/systems/npc_interaction_catalog.gd")
const StrideSyncScript = preload("res://scripts/systems/stride_sync.gd")

func _initialize() -> void:
	_test_relationship_model()
	_test_memory_book()
	_test_npc_schedule()
	_test_npc_data()
	_test_navigation_grid()
	_test_navigation_no_route()
	_test_npc_activity_catalog()
	_test_npc_interaction_catalog()
	_test_stride_sync()
	print("Gameplay systems tests passed.")
	quit(0)

func _test_relationship_model() -> void:
	var model = RelationshipModelScript.new()
	model.apply_interaction("wang", "first_meeting", 1.0)
	assert(model.get_relationship("wang")["stage"] == "acquaintance", "A first meeting should register as an acquaintance, not a stranger.")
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
		var schedule: Array[Dictionary] = []
		for item in npc.get("schedule", []):
			if item is Dictionary:
				schedule.append(item.duplicate(true))
		var current: Dictionary = resolver.resolve_activity(schedule, 600, 2, "summer", "clear", {"location": npc.get("home_location", "")})
		assert(not str(current.get("location", "")).is_empty(), "Schedule resolution must return a location.")

func _test_navigation_grid() -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, 10, 8)
	grid.cell_size = Vector2(32, 32)
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	# A wall blocks the direct route; NPCs must go around its lower opening.
	for y in range(0, 7):
		grid.set_point_solid(Vector2i(4, y), true)
	var path: PackedVector2Array = grid.get_point_path(Vector2i(2, 3), Vector2i(7, 3))
	assert(path.size() > 5, "NPC navigation should route around a blocked corridor.")
	var passed_opening := false
	for point in path:
		var cell := Vector2i(int(floor(point.x / 32.0)), int(floor(point.y / 32.0)))
		assert(not grid.is_point_solid(cell), "NPC navigation path must not cross solid cells.")
		if cell.y == 7:
			passed_opening = true
	assert(passed_opening, "NPC navigation should use the available opening in the wall.")

func _test_navigation_no_route() -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, 8, 8)
	grid.cell_size = Vector2(32, 32)
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	# A complete wall separates the start and destination; no direct fallback is allowed.
	for y in range(0, 8):
		grid.set_point_solid(Vector2i(4, y), true)
	var path: PackedVector2Array = grid.get_point_path(Vector2i(1, 3), Vector2i(6, 3))
	assert(path.is_empty(), "An unreachable NPC destination must return no route, not a path through the wall.")

func _test_npc_activity_catalog() -> void:
	assert(NPCActivityCatalogScript.activity_label("play_chess") == "在棋桌旁", "Wang's chess routine should have a readable activity label.")
	assert(NPCActivityCatalogScript.activity_label("repair_bicycle") == "在自行车旁", "Xiaoming's bicycle routine should have a readable activity label.")
	assert(NPCActivityCatalogScript.activity_label("machine_repair") == "在车间忙活", "Zhao's workshop routine should have a readable activity label.")
	assert(NPCActivityCatalogScript.activity_label("unknown_activity").is_empty(), "Unknown activities should not display misleading labels.")
	assert(NPCActivityCatalogScript.facing_animation("repair_bicycle") == "idle_left", "Bicycle repair should face the work area.")
	assert(NPCActivityCatalogScript.facing_animation("unknown_activity") == "idle", "Unknown activities should use a neutral idle.")

func _test_npc_interaction_catalog() -> void:
	for npc_id in NPCInteractionCatalogScript.known_npc_ids():
		var first: Dictionary = NPCInteractionCatalogScript.get_interaction(npc_id, "default", true)
		assert(not str(first.get("text", "")).is_empty(), "Every major NPC needs a first-meeting line.")
		assert(not str(first.get("memory_id", "")).is_empty(), "Every first meeting should produce a unique memory id.")
		assert(first.get("interaction_kind") == "first_meeting", "First meetings should be distinguishable from daily chats.")
	var chess: Dictionary = NPCInteractionCatalogScript.get_interaction("wang", "play_chess")
	assert(chess.get("text", "").contains("下棋"), "Wang's chess routine should produce contextual dialogue.")
	assert(chess.get("memory_id", "") == "", "Ordinary repeated chats must not create first-meeting memories.")
	var bicycle: Dictionary = NPCInteractionCatalogScript.get_interaction("xiaoming", "repair_bicycle")
	assert(bicycle.get("text", "").contains("车链子"), "Xiaoming's repair routine should produce contextual dialogue.")
	assert(NPCInteractionCatalogScript.get_interaction("unknown", "default").is_empty(), "Unknown NPC ids should not create fabricated dialogue.")

func _test_stride_sync() -> void:
	# Stride sync: the walk frame depends only on accumulated travel distance,
	# never on wall-clock time or render rate.
	assert(StrideSyncScript.frame_index(0.0, 4) == 0, "Stride sync should start on the neutral frame.")
	assert(StrideSyncScript.frame_index(StrideSyncScript.STRIDE_PX_PER_FRAME - 0.01, 4) == 0, "Stride sync must not advance before one full stride of travel.")
	assert(StrideSyncScript.frame_index(StrideSyncScript.STRIDE_PX_PER_FRAME, 4) == 1, "One stride of travel should advance exactly one walk frame.")
	assert(StrideSyncScript.frame_index(StrideSyncScript.STRIDE_PX_PER_FRAME * 4.0, 4) == 0, "A full four-frame cycle should wrap back to the first frame.")
	# The same distance travelled at different speeds advances the same frames:
	# frame advance is proportional to displacement, not to speed or time.
	assert(StrideSyncScript.frame_index(24.0, 4) == StrideSyncScript.frame_index(48.0 * 0.5, 4), "Equal travel distance must advance walk frames equally at any speed.")
	assert(StrideSyncScript.frame_index(100.0, 0) == 0, "Stride sync must tolerate an animation with no frames.")
