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
var _tile_cache: Dictionary = {}
var _animated_objects: Array[Dictionary] = []
var _elapsed := 0.0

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
		if tile_index < 0 or tile_index > 63 or tile_x < 0 or tile_x >= width or tile_y < 0 or tile_y >= height:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = atlas
		sprite.region_enabled = true
		sprite.region_rect = Rect2((tile_index % 8) * ATLAS_CELL, int(tile_index / 8) * ATLAS_CELL, ATLAS_CELL, ATLAS_CELL)
		var object_scale := 0.5
		if tile_index in [48, 52]:
			object_scale = 1.25
		elif tile_index == 31:
			object_scale = 1.0
		elif tile_index == 32:
			object_scale = 0.78
		elif tile_index in [41, 54, 55, 57, 59, 60, 63]:
			object_scale = 0.85
		sprite.scale = Vector2.ONE * object_scale
		sprite.position = Vector2((tile_x + 0.5) * TILE_SIZE, (tile_y + 0.5) * TILE_SIZE)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if str(object_data.get("layer", "world")) == "front":
			foreground_root.add_child(sprite)
		else:
			object_root.add_child(sprite)
		if tile_index in [32, 48, 52, 62]:
			_animated_objects.append({"node": sprite, "phase": float((tile_x * 7 + tile_y * 13) % 31) * 0.13, "base": sprite.rotation})
		if tile_index == 63:
			_add_chimney_smoke(foreground_root, sprite.position + Vector2(0, -22))
		if tile_index in WORLD_OBJECT_BLOCKERS:
			_add_collision_to(collision_root, Vector2(tile_x * TILE_SIZE + 8, tile_y * TILE_SIZE + 19), Vector2(16, 11))
	for blocked_variant in blocked_rects:
		if not (blocked_variant is Dictionary):
			continue
		var blocked: Dictionary = blocked_variant
		_add_collision_to(collision_root, Vector2(float(blocked.get("x", 0)), float(blocked.get("y", 0))) * TILE_SIZE, Vector2(float(blocked.get("w", 1)), float(blocked.get("h", 1))) * TILE_SIZE)
	return true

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

func _process(delta: float) -> void:
	_elapsed += delta
	for item in _animated_objects:
		var sprite: Sprite2D = item.node
		if is_instance_valid(sprite):
			sprite.rotation = float(item.base) + sin(_elapsed * 1.1 + float(item.phase)) * 0.025
