extends SceneTree

const MapRenderer = preload("res://scripts/world_map_renderer.gd")

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var renderer := MapRenderer.new()
	root.add_child(renderer)
	var ids := ["street","home","market","school","factory","riverside","station","interior_home","interior_factory","interior_school"]
	for map_id in ids:
		assert(renderer.load_map(map_id), "Map failed to load: " + map_id)
		assert(renderer.map_size_px == Vector2(4096, 1792), "Map dimensions mismatch: " + map_id)
		assert(renderer.get_node_or_null("GroundLayer") != null, "Missing ground layer: " + map_id)
		assert(renderer.get_node_or_null("WorldObjects") != null, "Missing world objects: " + map_id)
		assert(renderer.get_node_or_null("MapCollision") != null, "Missing collision layer: " + map_id)
		assert(renderer.interactables.size() > 0, "Map has no interaction points: " + map_id)
		assert(renderer.exits.size() > 0, "Map has no exits: " + map_id)
		for item in renderer.interactables:
			if str(item.get("kind", "")) == "door":
				var tile := Vector2i(int(item.get("x", 0)), int(item.get("y", 0)))
				for blocked in renderer.blocked_rects:
					var rect := Rect2(Vector2(float(blocked.get("x", 0)), float(blocked.get("y", 0))), Vector2(float(blocked.get("w", 0)), float(blocked.get("h", 0))))
					assert(not rect.has_point(Vector2(tile)), "Doorway must not be blocked: " + map_id + "/" + str(item.get("id", "")))
	assert(renderer.current_map_id == "interior_school", "Last loaded map id mismatch.")
	renderer.queue_free()
	print("Qinghe large-map data and renderer tests passed.")
	quit()
