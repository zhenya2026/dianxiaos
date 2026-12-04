extends RefCounted
## Deterministic NPC waypoint steering. Collision and animation stay on the actor.

static func steering(position: Vector2, route: PackedVector2Array, route_index: int, arrival_distance: float = 12.0) -> Dictionary:
	if route.is_empty():
		return {"direction": Vector2.ZERO, "route_index": 0, "arrived": true}
	var index := clampi(route_index, 0, route.size() - 1)
	var threshold := maxf(0.0, arrival_distance)
	while index < route.size() - 1 and position.distance_to(route[index]) < threshold:
		index += 1
	var direction: Vector2 = route[index] - position
	var arrived := direction.length() < threshold
	if arrived:
		direction = Vector2.ZERO
	return {
		"direction": direction,
		"route_index": index,
		"arrived": arrived
	}

static func update_stuck_timer(current: float, delta: float, travelled: float, moving: bool, stuck_after: float = 1.4, movement_epsilon: float = 0.5) -> Dictionary:
	var timer := maxf(0.0, current)
	if not moving or travelled >= movement_epsilon:
		timer = 0.0
	else:
		timer += maxf(0.0, delta)
	var should_repath := moving and timer >= maxf(0.1, stuck_after)
	if should_repath:
		timer = 0.0
	return {"timer": timer, "should_repath": should_repath}
