extends SceneTree

const ScheduleScript = preload("res://scripts/npc_schedule.gd")

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	assert(ScheduleScript.validate_routines(), "NPC schedule JSON validation failed: " + ScheduleScript.load_error())
	assert(ScheduleScript.npc_ids().size() == 7, "The schedule catalog should register exactly seven current residents.")

	var resident_names := ["王大爷", "方婶", "小明", "刘大爷", "小女孩", "邮递员", "赵师傅"]
	for resident_name in resident_names:
		for minute_of_day in range(0, 24 * 60, 15):
			var state: Dictionary = ScheduleScript.state_for(resident_name, minute_of_day)
			assert(state.get("present", false), resident_name + " should resolve at every 15-minute sample.")
			assert(state.get("target") is Vector2, resident_name + " should resolve a world-space target.")
			var resolved_target: Vector2 = state.get("target", Vector2.ZERO)
			assert(resolved_target.is_finite(), resident_name + " target must be finite.")
			assert(not str(state.get("activity", "")).is_empty(), resident_name + " should resolve localized activity text.")
			assert(str(state.get("location", "")) in ["street", "home", "school", "market", "factory"], resident_name + " uses an unknown map id.")
			assert(not str(state.get("pose", "")).is_empty(), resident_name + " should expose an action pose key.")
			assert(str(state.get("facing", "")) in ["down", "up", "left", "right"], resident_name + " uses an invalid facing direction.")

	assert(ScheduleScript.state_for("王大爷", 8 * 60 + 30).activity == "街口下棋", "Wang should keep his 08:30 chess routine.")
	assert(ScheduleScript.state_for("王大爷", 8 * 60 + 30).target == Vector2(565, 465), "Wang's chess target should preserve the prior world position.")
	assert(ScheduleScript.state_for("小明", 10 * 60).location == "school", "Xiaoming should attend school in the morning.")
	assert(ScheduleScript.state_for("小明", 17 * 60).location == "street", "Xiaoming should return to the street after classes.")
	assert(ScheduleScript.state_for("刘大爷", 8 * 60 + 30).location == "street", "Liu should be at the street stall during the opening errand.")
	assert(ScheduleScript.state_for("刘大爷", 10 * 60).location == "market", "Liu should move to the market later in the morning.")
	assert(ScheduleScript.state_for("赵师傅", 10 * 60).location == "factory", "Zhao should be at the factory during his morning shift.")
	assert(ScheduleScript.state_for("王大爷", 14 * 60).activity == "街口下棋", "Wang should return to chess in the afternoon.")
	assert(ScheduleScript.state_for("王大爷", 24 * 60).activity == ScheduleScript.state_for("王大爷", 0).activity, "Schedule lookup should wrap at midnight.")
	assert(ScheduleScript.state_for("王大爷", -1).activity == ScheduleScript.state_for("王大爷", 24 * 60 - 1).activity, "Negative times should wrap to the previous day's final minute.")

	print("Data-driven NPC schedule tests passed.")
	quit()
