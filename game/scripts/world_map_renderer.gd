extends Node2D
## Loads a complete authored Qinghe tile map from JSON and renders a single active region.
## Maps use a 128x56 grid at 32 logical pixels per tile; atlas cells are 64px and drawn at 0.5 scale.

const INDEX_PATH := "res://data/maps/index.json"
const ATLAS_PATH := "res://assets/world/qinghe_tileset.svg"
const TILE_SIZE := 32
const ATLAS_CELL := 64
const ALPHABET := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz+/"
const WORLD_OBJECT_BLOCKERS := [33, 34, 35, 36, 37, 39, 40, 41, 42, 43, 44, 47, 48, 49, 52, 54, 55, 57, 59, 60, 61, 62, 63]

var atlas: Texture2D
var atlas_image: Image
var current_map_id := ""
var map_size_px := Vector2.ZERO
var interactables: Array = []
var exits: Array = []
var blocked_rects: Array = []
var map_name := ""
var minimap_texture: Texture2D
var navigation_grid: AStarGrid2D
var _tile_cache: Dictionary = {}
var _animated_objects: Array[Dictionary] = []
var _elapsed := 0.0
var _farm_plot_states: Array[Dictionary] = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	atlas = load(ATLAS_PATH) as Texture2D
	if atlas == null:
		push_error("清河地图图集加载失败：" + ATLAS_PATH)
		return
	atlas_image = atlas.get_image()
	if atlas_image == null or atlas_image.is_empty():
		push_error("清河地图图集无法转换为 Image。")

func load_map(map_id: String) -> bool:
	if atlas == null:
		_ready()
	if atlas == null:
		return false
	if atlas_image == null or atlas_image.is_empty() or atlas_image.get_width() != 512 or atlas_image.get_height() != 512:
		push_error("清河地图图集尺寸无效，要求 512x512。")
		return false
	var path := "res://data/maps/" + map_id + ".json"
	if not FileAccess.file_exists(path):
		push_error("找不到地图数据：" + path)
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("无法打开地图数据：" + path)
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_error("地图 JSON 格式无效：" + path)
		return false
	var data: Dictionary = parsed
	if int(data.get("schema_version", 0)) != 1 or str(data.get("coordinate_space", "")) != "map_px":
		push_error("地图 schema 或坐标单位不受支持：" + map_id)
		return false
	var width := int(data.get("width", 0))
	var height := int(data.get("height", 0))
	if width != 128 or height != 56 or int(data.get("tile_size", 0)) != TILE_SIZE:
		push_error("地图尺寸必须为 128x56、32px tile：" + map_id)
		return false
	var rows: Variant = data.get("ground", null)
	if not (rows is Array) or rows.size() != height:
		push_error("地图地表层行数无效：" + map_id)
		return false
	for child in get_children():
		remove_child(child)
		child.free()
	_tile_cache.clear()
	_animated_objects.clear()
	current_map_id = map_id
	map_name = str(data.get("name", map_id))
	map_size_px = Vector2(width * TILE_SIZE, height * TILE_SIZE)
	interactables = data.get("interactables", [])
	exits = data.get("exits", [])
	blocked_rects = data.get("blocked", [])
	var ground_image := Image.create(int(map_size_px.x), int(map_size_px.y), false, Image.FORMAT_RGBA8)
	for y in range(height):
		var row := str(rows[y])
		if row.length() != width:
			push_error("地图地表层宽度无效：%s row=%d" % [map_id, y])
			return false
		for x in range(width):
			var tile_index := ALPHABET.find(row.substr(x, 1))
			if tile_index < 0 or tile_index > 63:
				push_error("地图包含无效 tile index：%s" % map_id)
				return false
			var tile_image := _tile_image(tile_index)
			ground_image.blit_rect(tile_image, Rect2i(0, 0, TILE_SIZE, TILE_SIZE), Vector2i(x * TILE_SIZE, y * TILE_SIZE))
			_decorate_ground_tile(ground_image, tile_index, x, y)
	var preview_image := ground_image.duplicate()
	preview_image.resize(256, 112, Image.INTERPOLATE_NEAREST)
	minimap_texture = ImageTexture.create_from_image(preview_image)
	var ground_sprite := Sprite2D.new()
	ground_sprite.name = "GroundLayer"
	ground_sprite.texture = ImageTexture.create_from_image(ground_image)
	ground_sprite.centered = false
	ground_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var water_shader := Shader.new()
	water_shader.code = "shader_type canvas_item;\nvoid fragment() {\n vec4 c = texture(TEXTURE, UV);\n if (c.b > c.r * 1.25 && c.g > c.r * 1.10) { float wave = sin(UV.x * 480.0 + UV.y * 240.0 + TIME * 2.2); c.rgb += vec3(0.018, 0.032, 0.038) * max(wave, 0.0); }\n COLOR = c;\n}"
	var water_material := ShaderMaterial.new()
	water_material.shader = water_shader
	ground_sprite.material = water_material
	ground_sprite.z_index = -10
	add_child(ground_sprite)
	var collision_root := Node2D.new()
	collision_root.name = "MapCollision"
	add_child(collision_root)
	var object_root := Node2D.new()
	object_root.name = "WorldObjects"
	object_root.y_sort_enabled = true
	object_root.z_index = 1
	add_child(object_root)
	var foreground_root := Node2D.new()
	foreground_root.name = "ForegroundObjects"
	foreground_root.z_index = 40
	add_child(foreground_root)
	for object_variant in data.get("objects", []):
		if not (object_variant is Dictionary):
			continue
		var object_data: Dictionary = object_variant
		var tile_index := int(object_data.get("tile", -1))
		var tile_x := int(object_data.get("x", -1))
		var tile_y := int(object_data.get("y", -1))
		var asset_path := str(object_data.get("asset", ""))
		var has_custom_asset := not asset_path.is_empty()
		if (not has_custom_asset and (tile_index < 0 or tile_index > 63)) or tile_x < 0 or tile_x >= width or tile_y < 0 or tile_y >= height:
			continue
		var sprite := Sprite2D.new()
		var object_scale := 0.5
		if has_custom_asset:
			var custom_texture := load(asset_path) as Texture2D
			if custom_texture == null:
				push_warning("地图物件素材加载失败：" + asset_path)
				continue
			sprite.texture = custom_texture
			sprite.centered = false
			var asset_height_tiles := float(object_data.get("height_tiles", 13))
			sprite.position = Vector2(tile_x * TILE_SIZE, (tile_y + asset_height_tiles) * TILE_SIZE)
			sprite.offset = Vector2(0, -asset_height_tiles * TILE_SIZE)
			object_scale = 1.0
		else:
			sprite.texture = atlas
			sprite.region_enabled = true
			sprite.region_rect = Rect2((tile_index % 8) * ATLAS_CELL, int(tile_index / 8) * ATLAS_CELL, ATLAS_CELL, ATLAS_CELL)
		if tile_index == 43:
			object_scale = 1.45
		elif tile_index == 44:
			object_scale = 1.15
		elif tile_index in [48, 52]:
			object_scale = 1.25
		elif tile_index == 31:
			object_scale = 1.0
		elif tile_index == 32:
			object_scale = 0.78
		elif tile_index in [41, 54, 55, 57, 59, 60, 63]:
			object_scale = 0.85
		sprite.scale = Vector2.ONE * object_scale
		if not has_custom_asset:
			sprite.position = Vector2((tile_x + 0.5) * TILE_SIZE, (tile_y + 0.5) * TILE_SIZE)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if str(object_data.get("layer", "world")) == "front":
			foreground_root.add_child(sprite)
		else:
			object_root.add_child(sprite)
		if not has_custom_asset and tile_index in [32, 48, 52, 62]:
			_animated_objects.append({"node": sprite, "phase": float((tile_x * 7 + tile_y * 13) % 31) * 0.13, "base": sprite.rotation})
		if not has_custom_asset and tile_index == 63:
			_add_chimney_smoke(foreground_root, sprite.position + Vector2(0, -22))
		if has_custom_asset:
			var custom_collision: Array = object_data.get("collision", [])
			if custom_collision.size() == 4:
				_add_collision_to(collision_root, Vector2((tile_x + float(custom_collision[0])) * TILE_SIZE, (tile_y + float(custom_collision[1])) * TILE_SIZE), Vector2(float(custom_collision[2]) * TILE_SIZE, float(custom_collision[3]) * TILE_SIZE))
		elif tile_index in WORLD_OBJECT_BLOCKERS:
			_add_collision_to(collision_root, Vector2(tile_x * TILE_SIZE + 8, tile_y * TILE_SIZE + 19), Vector2(16, 11))
	for blocked_variant in blocked_rects:
		if not (blocked_variant is Dictionary):
			continue
		var blocked: Dictionary = blocked_variant
		_add_collision_to(collision_root, Vector2(float(blocked.get("x", 0)), float(blocked.get("y", 0))) * TILE_SIZE, Vector2(float(blocked.get("w", 1)), float(blocked.get("h", 1))) * TILE_SIZE)
	_build_navigation_grid(width, height, data.get("objects", []), rows)
	if map_id == "home":
		for bed_position in _farm_bed_positions():
			var bed_rect := Rect2(bed_position + Vector2(2, 3), Vector2(26, 22))
			_add_collision_to(collision_root, bed_rect.position, bed_rect.size)
			var cell := Vector2i(int(floor(bed_position.x / TILE_SIZE)), int(floor(bed_position.y / TILE_SIZE)))
			if navigation_grid.region.has_point(cell):
				navigation_grid.set_point_solid(cell, true)
	return true

func _build_navigation_grid(width: int, height: int, objects: Array, ground_rows: Array) -> void:
	navigation_grid = AStarGrid2D.new()
	navigation_grid.region = Rect2i(0, 0, width, height)
	navigation_grid.cell_size = Vector2(TILE_SIZE, TILE_SIZE)
	navigation_grid.offset = Vector2(TILE_SIZE * 0.5, TILE_SIZE * 0.5)
	navigation_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation_grid.update()
	for blocked_variant in blocked_rects:
		if not (blocked_variant is Dictionary):
			continue
		var blocked: Dictionary = blocked_variant
		var x0 := maxi(0, int(blocked.get("x", 0)))
		var y0 := maxi(0, int(blocked.get("y", 0)))
		var x1 := mini(width, x0 + int(blocked.get("w", 1)))
		var y1 := mini(height, y0 + int(blocked.get("h", 1)))
		for y in range(y0, y1):
			for x in range(x0, x1):
				navigation_grid.set_point_solid(Vector2i(x, y), true)
	for y in range(height):
		var row := str(ground_rows[y])
		for x in range(width):
			var ground_tile := ALPHABET.find(row.substr(x, 1))
			if ground_tile in [10, 11, 21, 23]:
				navigation_grid.set_point_solid(Vector2i(x, y), true)
	for object_variant in objects:
		if not (object_variant is Dictionary):
			continue
		var item: Dictionary = object_variant
		if int(item.get("tile", -1)) in WORLD_OBJECT_BLOCKERS:
			var cell := Vector2i(int(item.get("x", 0)), int(item.get("y", 0)))
			if cell.x >= 0 and cell.x < width and cell.y >= 0 and cell.y < height:
				navigation_grid.set_point_solid(cell, true)
		var custom_collision: Array = item.get("collision", [])
		if not str(item.get("asset", "")).is_empty() and custom_collision.size() == 4:
			var left := int(floor(float(item.get("x", 0)) + float(custom_collision[0])))
			var top := int(floor(float(item.get("y", 0)) + float(custom_collision[1])))
			var right := int(ceil(float(item.get("x", 0)) + float(custom_collision[0]) + float(custom_collision[2])))
			var bottom := int(ceil(float(item.get("y", 0)) + float(custom_collision[1]) + float(custom_collision[3])))
			for block_y in range(maxi(0, top), mini(height, bottom)):
				for block_x in range(maxi(0, left), mini(width, right)):
					navigation_grid.set_point_solid(Vector2i(block_x, block_y), true)

func path_between(start_world: Vector2, target_world: Vector2) -> PackedVector2Array:
	if navigation_grid == null:
		return PackedVector2Array()
	var start_cell := _nearest_walkable_cell(Vector2i(int(floor(start_world.x / TILE_SIZE)), int(floor(start_world.y / TILE_SIZE))))
	var target_cell := _nearest_walkable_cell(Vector2i(int(floor(target_world.x / TILE_SIZE)), int(floor(target_world.y / TILE_SIZE))))
	if navigation_grid.is_point_solid(start_cell) or navigation_grid.is_point_solid(target_cell):
		return PackedVector2Array()
	var path := navigation_grid.get_point_path(start_cell, target_cell)
	if path.is_empty():
		return path
	if not navigation_grid.is_point_solid(Vector2i(int(floor(target_world.x / TILE_SIZE)), int(floor(target_world.y / TILE_SIZE)))):
		if path[path.size() - 1].distance_to(target_world) <= TILE_SIZE * 1.5:
			path.append(target_world)
	return path

func _nearest_walkable_cell(cell: Vector2i) -> Vector2i:
	var region := navigation_grid.region
	var clamped := Vector2i(clampi(cell.x, region.position.x, region.position.x + region.size.x - 1), clampi(cell.y, region.position.y, region.position.y + region.size.y - 1))
	if not navigation_grid.is_point_solid(clamped):
		return clamped
	for radius in range(1, 7):
		for y in range(clamped.y - radius, clamped.y + radius + 1):
			for x in range(clamped.x - radius, clamped.x + radius + 1):
				if abs(x - clamped.x) != radius and abs(y - clamped.y) != radius:
					continue
				var candidate := Vector2i(x, y)
				if x < region.position.x or x >= region.position.x + region.size.x or y < region.position.y or y >= region.position.y + region.size.y:
					continue
				if not navigation_grid.is_point_solid(candidate):
					return candidate
	return clamped

func _add_chimney_smoke(parent: Node2D, smoke_position: Vector2) -> void:
	var smoke_image := Image.create(5, 5, false, Image.FORMAT_RGBA8)
	smoke_image.fill(Color(0, 0, 0, 0))
	for y in range(5):
		for x in range(5):
			if Vector2(x - 2, y - 2).length() <= 2.0:
				smoke_image.set_pixel(x, y, Color(0.82, 0.82, 0.78, 0.55))
	var particles := CPUParticles2D.new()
	particles.name = "ChimneySmoke"
	particles.position = smoke_position
	particles.texture = ImageTexture.create_from_image(smoke_image)
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	particles.amount = 7
	particles.lifetime = 3.8
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 5.0
	particles.direction = Vector2(0, -1)
	particles.spread = 22.0
	particles.gravity = Vector2(0, -4)
	particles.initial_velocity_min = 7.0
	particles.initial_velocity_max = 13.0
	particles.scale_amount_min = 0.7
	particles.scale_amount_max = 1.4
	particles.color = Color(0.86, 0.85, 0.81, 0.62)
	particles.emitting = true
	parent.add_child(particles)

func _tile_image(tile_index: int) -> Image:
	if _tile_cache.has(tile_index):
		return _tile_cache[tile_index]
	var source := atlas_image.get_region(Rect2i((tile_index % 8) * ATLAS_CELL, int(tile_index / 8) * ATLAS_CELL, ATLAS_CELL, ATLAS_CELL))
	source.resize(TILE_SIZE, TILE_SIZE, Image.INTERPOLATE_NEAREST)
	_tile_cache[tile_index] = source
	return source

func _add_collision(position: Vector2, dimensions: Vector2) -> void:
	var collision_root := get_node_or_null("MapCollision") as Node2D
	if collision_root == null:
		collision_root = Node2D.new()
		collision_root.name = "MapCollision"
		add_child(collision_root)
	_add_collision_to(collision_root, position, dimensions)

func _add_collision_to(root: Node2D, position: Vector2, dimensions: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = position + dimensions * 0.5
	body.collision_layer = 1
	body.collision_mask = 1
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	shape_node.shape = shape
	body.add_child(shape_node)
	root.add_child(body)

func interactable_near(world_position: Vector2, max_distance: float = 84.0) -> Dictionary:
	var best_distance := max_distance
	var best: Dictionary = {}
	for item_variant in interactables:
		if not (item_variant is Dictionary):
			continue
		var item: Dictionary = item_variant
		var target := (Vector2(float(item.get("x", 0)) + 0.5, float(item.get("y", 0)) + 0.5) * TILE_SIZE)
		var distance := world_position.distance_to(target)
		if distance <= best_distance:
			best_distance = distance
			best = item.duplicate(true)
			best["world_position"] = target
	return best

func exit_at(world_position: Vector2) -> Dictionary:
	var tile_position := world_position / TILE_SIZE
	for exit_variant in exits:
		if not (exit_variant is Dictionary):
			continue
		var item: Dictionary = exit_variant
		var rect_data: Array = item.get("rect", [])
		if rect_data.size() != 4:
			continue
		var rect := Rect2(Vector2(float(rect_data[0]), float(rect_data[1])), Vector2(float(rect_data[2]), float(rect_data[3])))
		if rect.has_point(tile_position):
			return item.duplicate(true)
	return {}

func map_bounds() -> Rect2:
	return Rect2(Vector2.ZERO, map_size_px)

func _farm_bed_positions() -> Array[Vector2]:
	return [
		Vector2(70 * TILE_SIZE, 43 * TILE_SIZE),
		Vector2(74 * TILE_SIZE, 43 * TILE_SIZE),
		Vector2(70 * TILE_SIZE, 47 * TILE_SIZE),
		Vector2(74 * TILE_SIZE, 47 * TILE_SIZE)
	]

func set_farm_plots(plots: Array[Dictionary]) -> void:
	_farm_plot_states.clear()
	for plot in plots:
		_farm_plot_states.append(plot.duplicate(true))
	queue_redraw()

func _draw() -> void:
	if current_map_id != "home":
		return
	# Four small raised beds sit in the sunny south-east corner of the courtyard.
	# Their fixed world positions are independent from crop save data.
	var bed_positions := _farm_bed_positions()
	for index in range(mini(4, bed_positions.size())):
		var rect := Rect2(bed_positions[index] + Vector2(2, 3), Vector2(26, 22))
		draw_rect(Rect2(rect.position + Vector2(-2, 4), rect.size + Vector2(4, 2)), Color(0.22, 0.16, 0.11, 0.38))
		draw_rect(rect, Color(0.48, 0.31, 0.19))
		draw_rect(Rect2(rect.position + Vector2(2, 2), rect.size - Vector2(4, 4)), Color(0.31, 0.21, 0.14))
		draw_line(rect.position + Vector2(3, 4), rect.position + Vector2(rect.size.x - 3, 4), Color(0.68, 0.49, 0.31), 1.0)
		if index >= _farm_plot_states.size():
			continue
		var plot: Dictionary = _farm_plot_states[index]
		var crop_id := str(plot.get("crop_id", ""))
		if crop_id.is_empty():
			continue
		if int(plot.get("watered_day", -1)) >= int(plot.get("planted_day", 0)):
			draw_rect(Rect2(rect.position + Vector2(3, 7), rect.size - Vector2(6, 10)), Color(0.20, 0.30, 0.31, 0.72))
		var ready := bool(plot.get("ready", false))
		var progress := clampf(float(plot.get("growth", 0)) / 6.0, 0.0, 1.0)
		var plant_color := Color(0.34, 0.54, 0.25) if not ready else Color(0.72, 0.68, 0.30)
		var plant_count := 3 if progress < 0.35 else 5
		for plant_index in range(plant_count):
			var px := rect.position.x + 6 + float(plant_index % 3) * 7
			var py := rect.position.y + 9 + float(plant_index / 3) * 7
			draw_rect(Rect2(Vector2(px, py), Vector2(3, 5)), plant_color)
			draw_rect(Rect2(Vector2(px - 1, py + 1), Vector2(5, 2)), plant_color.lightened(0.16))
		if ready:
			draw_rect(Rect2(rect.position + Vector2(rect.size.x - 7, 2), Vector2(5, 5)), Color(0.94, 0.78, 0.32))

func _process(delta: float) -> void:
	_elapsed += delta
	for item in _animated_objects:
		var sprite: Sprite2D = item.node
		if is_instance_valid(sprite):
			sprite.rotation = float(item.base) + sin(_elapsed * 1.1 + float(item.phase)) * 0.025


## Adds deterministic surface variation so repeated ground atlas cells do not read as a flat grid.
func _decorate_ground_tile(target: Image, tile_index: int, tile_x: int, tile_y: int) -> void:
	var seed_value := posmod(tile_x * 92821 + tile_y * 68917 + tile_index * 31337, 2147483)
	var origin := Vector2i(tile_x * TILE_SIZE, tile_y * TILE_SIZE)
	if tile_index == 17:
		# Old-town asphalt: fine aggregate, faded repairs and occasional hairline cracks.
		for i in range(19):
			seed_value = int(posmod(seed_value * 48271 + 1, 2147483))
			var px := int(posmod(seed_value, 30)) + 1
			seed_value = int(posmod(seed_value * 40699 + 17, 2147483))
			var py := int(posmod(seed_value, 30)) + 1
			var base := target.get_pixel(origin.x + px, origin.y + py)
			var amount := 0.035 if i % 3 == 0 else -0.035
			target.set_pixel(origin.x + px, origin.y + py, base.lightened(amount) if amount > 0.0 else base.darkened(-amount))
		if posmod(tile_x * 7 + tile_y * 11, 13) == 0:
			var crack_x := 5 + posmod(tile_x * 3 + tile_y, 18)
			for step in range(7):
				var cx := mini(30, crack_x + int(step / 3))
				var cy := 8 + step * 2
				var p := target.get_pixel(origin.x + cx, origin.y + cy)
				target.set_pixel(origin.x + cx, origin.y + cy, p.darkened(0.16))
	elif tile_index == 2:
		# Uneven old stone slabs: chipped corners, warm grit and broken grout.
		for i in range(8):
			seed_value = int(posmod(seed_value * 48271 + 31, 2147483))
			var px := 2 + int(posmod(seed_value, 28))
			seed_value = int(posmod(seed_value * 40699 + 13, 2147483))
			var py := 2 + int(posmod(seed_value, 28))
			var p := target.get_pixel(origin.x + px, origin.y + py)
			target.set_pixel(origin.x + px, origin.y + py, p.lightened(0.09) if i % 2 == 0 else p.darkened(0.08))
		if posmod(tile_x + tile_y * 3, 5) == 0:
			for step in range(5):
				var gx := 9 + step * 2
				var gy := 25 - step
				var p := target.get_pixel(origin.x + gx, origin.y + gy)
				target.set_pixel(origin.x + gx, origin.y + gy, p.darkened(0.13))
	elif tile_index == 6:
		# Grass verge: tiny clover, dry blades and darker tufts in irregular clusters.
		for i in range(5):
			seed_value = int(posmod(seed_value * 48271 + 7, 2147483))
			var px := 3 + int(posmod(seed_value, 26))
			seed_value = int(posmod(seed_value * 40699 + 23, 2147483))
			var py := 3 + int(posmod(seed_value, 26))
			var p := target.get_pixel(origin.x + px, origin.y + py)
			var tint := Color(0.77, 0.79, 0.57, 1.0) if i % 2 == 0 else Color(0.35, 0.48, 0.29, 1.0)
			target.set_pixel(origin.x + px, origin.y + py, p.lerp(tint, 0.22))
			if px < 29:
				var q := target.get_pixel(origin.x + px + 1, origin.y + py)
				target.set_pixel(origin.x + px + 1, origin.y + py, q.lerp(tint, 0.16))
