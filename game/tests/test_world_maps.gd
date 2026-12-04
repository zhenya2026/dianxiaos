extends SceneTree

const MapRenderer = preload("res://scripts/world_map_renderer.gd")

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var renderer := MapRenderer.new()
	root.add_child(renderer)
	var ids := ["street","home","market","school","factory","riverside","station","interior_home","interior_factory","interior_school"]
	assert(renderer.load_map("street"), "Street map must load before building facade checks.")
	var custom_building_count := 0
	var world_objects := renderer.get_node("WorldObjects")
	for child in world_objects.get_children():
		if child is Sprite2D and child.texture != null and child.texture.resource_path.contains("/assets/world/buildings/"):
			custom_building_count += 1
			assert(child.texture.get_width() == 576, "Building facade width must match the authored 18-tile footprint.")
	assert(custom_building_count == 4, "Street must render all four unique large building facades.")
	var street_prop_count := 0
	for child in world_objects.get_children():
		if child is Sprite2D and child.texture != null and child.texture.resource_path.contains("/assets/world/props/"):
			street_prop_count += 1
			assert(child.texture.get_width() >= 48, "Street prop texture must have a readable authored size.")
	assert(street_prop_count == 4, "Street must render bicycle, produce stall, lamp and laundry props.")
	assert(renderer.get_node("MapCollision").get_child_count() >= 4, "Large street props must contribute collision shapes.")
	var custom_blocker_count := 0
	for object_data in renderer.get_node("WorldObjects").get_children():
		if object_data is Sprite2D and object_data.texture != null and (object_data.texture.resource_path.contains("/assets/world/buildings/") or object_data.texture.resource_path.contains("/assets/world/props/")):
			custom_blocker_count += 1
	assert(renderer.get_node("MapCollision").get_child_count() >= 8, "All large buildings and street props must contribute collision shapes.")
	assert(renderer.navigation_grid.is_point_solid(Vector2i(9, 15)), "Supply coop footprint must block NPC navigation.")
	assert(renderer.navigation_grid.is_point_solid(Vector2i(32, 14)), "Barber shop footprint must block NPC navigation.")
	for map_id in ids:
		assert(renderer.load_map(map_id), "Map failed to load: " + map_id)
		assert(renderer.map_size_px == Vector2(4096, 1792), "Map dimensions mismatch: " + map_id)
		assert(renderer.get_node_or_null("GroundLayer") != null, "Missing ground layer: " + map_id)
		assert(renderer.get_node_or_null("WorldObjects") != null, "Missing world objects: " + map_id)
		assert(renderer.get_node_or_null("MapCollision") != null, "Missing collision layer: " + map_id)
		assert(renderer.interactables.size() > 0, "Map has no interaction points: " + map_id)
		assert(renderer.exits.size() > 0, "Map has no exits: " + map_id)
		assert(renderer.minimap_texture != null, "Map minimap texture missing: " + map_id)
		var first_exit: Dictionary = renderer.exits[0]
		var exit_data: Array = first_exit.get("rect", [])
		var exit_center := (Vector2(float(exit_data[0]) + float(exit_data[2]) * 0.5, float(exit_data[1]) + float(exit_data[3]) * 0.5) * 32.0)
		assert(not renderer.exit_at(exit_center).is_empty(), "Map exit query failed: " + map_id)
		var first_interactable: Dictionary = renderer.interactables[0]
		var interact_position := (Vector2(float(first_interactable.get("x", 0)) + 0.5, float(first_interactable.get("y", 0)) + 0.5) * 32.0)
		assert(not renderer.interactable_near(interact_position).is_empty(), "Map interaction query failed: " + map_id)
		for exit_item in renderer.exits:
			var exit_rect_data: Array = exit_item.get("rect", [])
			assert(exit_rect_data.size() == 4, "Exit rectangle malformed: " + map_id)
			var exit_rect := Rect2(Vector2(float(exit_rect_data[0]), float(exit_rect_data[1])), Vector2(float(exit_rect_data[2]), float(exit_rect_data[3])))
			for blocked in renderer.blocked_rects:
				var blocked_rect := Rect2(Vector2(float(blocked.get("x", 0)), float(blocked.get("y", 0))), Vector2(float(blocked.get("w", 0)), float(blocked.get("h", 0))))
				assert(not exit_rect.intersects(blocked_rect), "Map exit must remain open: " + map_id + "/" + str(exit_item.get("id", "")))
		for item in renderer.interactables:
			if str(item.get("kind", "")) == "door":
				var tile := Vector2i(int(item.get("x", 0)), int(item.get("y", 0)))
				for blocked in renderer.blocked_rects:
					var rect := Rect2(Vector2(float(blocked.get("x", 0)), float(blocked.get("y", 0))), Vector2(float(blocked.get("w", 0)), float(blocked.get("h", 0))))
					assert(not rect.has_point(Vector2(float(tile.x), float(tile.y))), "Doorway must not be blocked: " + map_id + "/" + str(item.get("id", "")))
	renderer.load_map("home")
	assert(renderer.get_node_or_null("MapCollision") != null, "Home map collision layer missing.")
	for bed_cell in [Vector2i(70, 43), Vector2i(74, 43), Vector2i(70, 47), Vector2i(74, 47)]:
		assert(renderer.navigation_grid.is_point_solid(bed_cell), "Garden bed must block navigation: " + str(bed_cell))
	renderer.load_map("riverside")
	assert(renderer.navigation_grid != null, "AStar navigation grid missing.")
	var river_crossing := renderer.path_between(Vector2(1488, 656), Vector2(1488, 1360))
	assert(not river_crossing.is_empty(), "Riverside path should cross the river using the bridge.")
	assert(river_crossing.size() > 4, "River crossing path should route around the water, not walk straight through it.")
	var bridge_waypoints := 0
	for waypoint in river_crossing:
		if waypoint.x >= 1920.0 and waypoint.x < 2176.0 and waypoint.y >= 672.0 and waypoint.y <= 1248.0:
			bridge_waypoints += 1
	assert(bridge_waypoints > 0, "River crossing path must use the authored stone bridge.")
	assert(renderer.current_map_id == "riverside", "Riverside map did not remain active after path test.")
	renderer.queue_free()
	print("Qinghe large-map data and renderer tests passed.")
	quit()
