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
