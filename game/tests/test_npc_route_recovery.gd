extends SceneTree

const RouteFollower = preload("res://scripts/actors/npc_route_follower.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var idle := RouteFollower.update_stuck_timer(0.8, 0.2, 0.0, false)
	assert(is_equal_approx(idle.timer, 0.0) and not idle.should_repath)

	var progressing := RouteFollower.update_stuck_timer(0.8, 0.2, 2.0, true)
	assert(is_equal_approx(progressing.timer, 0.0) and not progressing.should_repath)

	var blocked := RouteFollower.update_stuck_timer(1.2, 0.3, 0.0, true)
	assert(blocked.should_repath and is_equal_approx(blocked.timer, 0.0))

	var waiting := RouteFollower.update_stuck_timer(0.0, -1.0, 0.0, true)
	assert(is_equal_approx(waiting.timer, 0.0) and not waiting.should_repath)

	print("NPC route blockage recovery tests passed.")
	quit()
