extends SceneTree

const RelationshipSystem = preload("res://scripts/relationship_system.gd")

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var system = RelationshipSystem.new()
	var locked: Dictionary = system.check("wang", 9, [])
	assert(locked.event_keys.is_empty(), "Relationship milestone must stay locked below threshold.")
	var first: Dictionary = system.check("wang", 10, [])
	assert(first.event_keys.size() == 1 and first.event_texts.size() == 1, "First resident memory should unlock at 10 closeness.")
	assert(str(first.event_keys[0]) == "关系片段:wang:1", "First milestone key should be stable.")
	var both: Dictionary = system.check("wang", 30, [])
	assert(both.event_keys.size() == 2, "Both milestones should unlock when closeness reaches 25.")
	var saved: Array = both.event_keys.duplicate()
	var repeated: Dictionary = system.check("wang", 30, saved)
	assert(repeated.event_keys.is_empty(), "Saved milestone keys must prevent duplicate memories.")
	assert(repeated.event_rewards.is_empty(), "Already claimed milestones must not grant duplicate keepsakes.")
	var zhao: Dictionary = system.check("zhao", 25, [])
	assert(zhao.event_texts.size() == 2, "Zhao should have his own two authored moments.")
	assert(str(zhao.event_rewards[1]) == "赵师傅的钢尺", "Second relationship moment should grant its unique keepsake.")
	var unknown: Dictionary = system.check("unknown", 100, [])
	assert(unknown.event_keys.is_empty(), "Unknown NPC must not unlock an event.")
	print("Qinghe relationship milestone tests passed.")
	quit()
