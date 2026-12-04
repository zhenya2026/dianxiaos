extends SceneTree

const RouteFollower = preload("res://scripts/actors/npc_route_follower.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var empty := RouteFollower.steering(Vector2.ZERO, PackedVector2Array(), 0)
	assert(empty.arrived and empty.direction == Vector2.ZERO and empty.route_index == 0)

	var route := PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(40, 0)])
	var first := RouteFollower.steering(Vector2(2, 0), route, 0, 5.0)
	assert(first.route_index == 1 and first.direction == Vector2(18, 0))
	var second := RouteFollower.steering(Vector2(22, 0), route, first.route_index, 5.0)
	assert(second.route_index == 2 and second.direction == Vector2(18, 0))
	var final := RouteFollower.steering(Vector2(40, 0), route, 2, 5.0)
	assert(final.arrived and final.direction == Vector2.ZERO and final.route_index == 2)

	var clamped := RouteFollower.steering(Vector2(10, 0), route, 99, 5.0)
	assert(clamped.route_index == 2 and clamped.direction == Vector2(30, 0))

	print("NPC route follower tests passed.")
	quit()
