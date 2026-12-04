extends Node2D

const STRIDE_SYNC = preload("res://scripts/stride_sync.gd")
const CALENDAR_RULES = preload("res://scripts/calendar_rules.gd")
const WORLD_CLOCK = preload("res://scripts/world_clock.gd")

const WORLD_SIZE := Vector2(4096.0, 1792.0)
const LOCATION_DATA := {
	"street": {"name":"清河老街", "texture":"res://assets/migration/reference-scene-live.jpg", "spawn":Vector2(2048, 1024), "description":"街道两侧连着供销社、邮电所和街坊小院，往北通向学校与机械厂，往南是清河河岸。"},
	"home": {"name":"居民大院", "texture":"res://assets/migration/scene-home.jpg", "spawn":Vector2(2048, 1450), "description":"院门、天井、厨房和后院连成一片。邻里常在石桌旁歇脚，家常日子就在这里慢慢展开。"},
	"school": {"name":"清河小学", "texture":"res://assets/migration/scene-school.jpg", "spawn":Vector2(2048, 1450), "description":"校舍、操场、公告栏和教室组成了完整校园，放学后还有孩子在操场上玩耍。"},
	"market": {"name":"清河集市", "texture":"res://assets/migration/scene-market.jpg", "spawn":Vector2(128, 1024), "description":"集市分成蔬菜、粮食、修理和杂货几个摊区，赶集日会更加热闹。"},
	"factory": {"name":"红星机械厂", "texture":"res://assets/migration/scene-factory.jpg", "spawn":Vector2(2048, 1450), "description":"厂区有维修车间、仓库、工人通道和露天装卸区，机器声从车间深处传来。"},
	"riverside": {"name":"清河河岸与郊外", "texture":"res://assets/migration/reference-scene-live.jpg", "spawn":Vector2(2048, 128), "description":"河堤、石桥、浅滩和树林连成一片，天气晴朗时可以沿河散步或试着钓鱼。"},
	"station": {"name":"清河火车站", "texture":"res://assets/migration/reference-scene-live.jpg", "spawn":Vector2(2048, 1500), "description":"站前广场、售票窗口和候车站台见证着小城与外面世界的来往。"},
	"interior_home": {"name":"主角家室内", "texture":"res://assets/migration/scene-home.jpg", "spawn":Vector2(2048, 1500), "description":"屋里有床铺、煤炉、饭桌和旧木箱，是一天忙碌之后安顿下来的地方。"},
	"interior_factory": {"name":"机械厂维修车间", "texture":"res://assets/migration/scene-factory.jpg", "spawn":Vector2(2048, 1500), "description":"工具台、零件箱和待检修设备摆在车间里，赵师傅常在这里带徒弟。"},
	"interior_school": {"name":"清河小学教室", "texture":"res://assets/migration/scene-school.jpg", "spawn":Vector2(2048, 1500), "description":"课桌、黑板和讲台保留着孩子们一天学习生活的痕迹。"}
}
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")
const NPC_SCHEDULE = preload("res://scripts/npc_schedule.gd")
const NPC_CATALOG = preload("res://scripts/npc_catalog.gd")
const GAME_CATALOG = preload("res://scripts/game_catalog.gd")
const WORLD_MAP_RENDERER = preload("res://scripts/world_map_renderer.gd")
const FARMING_SYSTEM = preload("res://scripts/farming_system.gd")
const FISHING_SYSTEM = preload("res://scripts/fishing_system.gd")
const RELATIONSHIP_SYSTEM = preload("res://scripts/relationship_system.gd")
const GAME_STATE = preload("res://scripts/core/game_state.gd")
const QUEST_SYSTEM = preload("res://scripts/systems/quest_system.gd")
const EVENT_ACTION_EXECUTOR = preload("res://scripts/systems/event_action_executor.gd")
const EVENT_RUNTIME = preload("res://scripts/core/event_runtime.gd")
const WORLD_DAY_CYCLE = preload("res://scripts/systems/world_day_cycle.gd")
const NPC_ROUTE_FOLLOWER = preload("res://scripts/actors/npc_route_follower.gd")
const RING_TARGETS := [30, 55, 78]
const RING_WIND := [0, 4, -5]
const SAVE_SCHEMA_VERSION := 2
const SAVE_PATH := "user://qinghe_rebuild_save.cfg"

var FOOD_EFFECTS: Dictionary = {}
var DEPARTMENT_GOODS: Dictionary = {}
var MARKET_SELL_PRICES: Dictionary = {}
var COOKING_RECIPES: Dictionary = {}
var farming_system
var fishing_system
var relationship_system
var quest_system
var quest_action_executor
var event_runtime
var event_definitions: Dictionary = {}
var quest_state
var fishing_skill := 0
var fish_caught_total := 0
var save_read_only := false
var farm_plots: Array[Dictionary] = []

var player: CharacterBody2D
var background_sprite: Sprite2D
var world_map_renderer: Node2D
var foreground_layers: Node2D
var ambient_layers: Node2D
var foreground_patches: Array[Dictionary] = []
var grass_patches: Array[Dictionary] = []
var transition_cooldown := 0.0
var world_animation_time := 0.0
var current_location := "street"
var collision_bodies_by_location: Dictionary = {}
var actors: Node2D
var camera: Camera2D
var world_modulate: CanvasModulate
var hud: CanvasLayer
var dialogue_panel: PanelContainer
var dialogue_text: Label
var dialogue_actions: HBoxContainer
var clock_label: Label
var status_label: Label
var quest_label: Label
var minimap: TextureRect
var interaction_hint: Label
var cjk_ui_font: Font
var cjk_ui_theme: Theme
var map_panel: Control
var route_destination := ""
var cycling_rigs: Array[Dictionary] = []
var market_lantern_layer: Node2D
var market_lanterns: Array[Dictionary] = []
var market_crowd: Array[Dictionary] = []
var day := 1
var calendar_year := 1982
var calendar_month := 3
var calendar_day := 1
var weather := "晴"
var weather_layer: Node2D
var rain_particles: CPUParticles2D
var snow_particles: CPUParticles2D
var minutes := 8 * 60 + 30
var cash := 20.0
var health := 100
var energy := 100
var bag: Dictionary = {"玉米面": 1, "白菜": 1, "窝头": 1}
var shop_stock: Dictionary = {"白菜": 10, "玉米面": 8, "鸡蛋": 6, "土豆": 10, "窝头": 20, "白菜种子": 8, "土豆种": 8, "葱种": 8}
var memories: Array[String] = []
var npc_data: Array[Dictionary] = []
var elapsed := 0.0
var interaction_cooldown := 0.0
var current_dialogue := ""
var first_shop_purchase_done := false
var story_stage := 0
var zhao_repair_learned := false
var daily_work_day := 0
var factory_work_day := 0
var repair_puzzle_day := 0
var repair_puzzle_step := 0
var repair_puzzle_active := false
var repair_completed: Array[String] = []
var ring_toss_day := 0
var ring_round := 0
var ring_score := 0
var relationships: Dictionary = {}
var met_npcs: Array = []

func _ready() -> void:
	var has_save := FileAccess.file_exists(SAVE_PATH)
	if not GAME_CATALOG.validate():
		push_error("生活模拟数据加载失败：" + GAME_CATALOG.load_error())
	else:
		FOOD_EFFECTS = GAME_CATALOG.food_effects()
		DEPARTMENT_GOODS = GAME_CATALOG.department_goods()
		MARKET_SELL_PRICES = GAME_CATALOG.market_sell_prices()
		COOKING_RECIPES = GAME_CATALOG.cooking_recipes()
	farming_system = FARMING_SYSTEM.new()
	fishing_system = FISHING_SYSTEM.new()
	relationship_system = RELATIONSHIP_SYSTEM.new()
	_initialize_quest_system()
	MARKET_SELL_PRICES.merge({"鲫鱼": 0.35, "鲤鱼": 0.65, "草鱼": 0.90}, true)
	for plot_index in range(4):
		farm_plots.append(farming_system.create_plot("yard_%02d" % (plot_index + 1)))
	_build_world()
	_build_hud()
	_load_game()
	_refresh_npc_schedules(true)
	_refresh_story_stage()
	_update_hud()
	if not has_save:
		memories.append("回到清河县")
		_show_dialogue("1982年·清河", "三月的风还带着凉意。你叫林建国，十八岁，离开家乡几年后，终于回到了清河县。街口的自行车铃声、供销社门前的吆喝声，都和记忆里一样。今天先去买些日用品，再慢慢认认街坊。")

func _process(delta: float) -> void:
	_update_foreground_animation(delta)
	_update_weather_origin()
	elapsed += delta
	interaction_cooldown = maxf(0.0, interaction_cooldown - delta)
	if elapsed >= 5.0:
		elapsed -= 5.0
		_advance_time(1)
		if player.velocity.length() > 5.0 and minutes % 2 == 0:
			energy = maxi(0, energy - 1)
		player.speed = 178.0 if energy > 10 else 110.0
		_refresh_npc_schedules()
		_update_hud()
	_update_npc_walk(delta)
	_update_map_transitions(delta)
	_update_dialogue_action_icons()
	_update_interaction_hint()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_interact()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		dialogue_panel.visible = false

func _build_world() -> void:
	background_sprite = Sprite2D.new()
	background_sprite.name = "LegacyBackgroundDisabled"
	background_sprite.visible = false
	add_child(background_sprite)
	world_map_renderer = WORLD_MAP_RENDERER.new()
	world_map_renderer.name = "LargeWorldMap"
	world_map_renderer.z_index = -1
	add_child(world_map_renderer)
	if not world_map_renderer.load_map("street"):
		push_error("清河老街地图加载失败。")

	world_modulate = CanvasModulate.new()
	world_modulate.name = "WorldLighting"
	add_child(world_modulate)

	ambient_layers = Node2D.new()
	ambient_layers.name = "AmbientAnimationLayer"
	ambient_layers.z_index = 1
	add_child(ambient_layers)
	actors = Node2D.new()
	actors.name = "ActorsYSort"
	actors.z_index = 2
	actors.y_sort_enabled = true
	add_child(actors)
	foreground_layers = Node2D.new()
	foreground_layers.name = "StreetForeground"
	foreground_layers.z_index = 40
	add_child(foreground_layers)
	_build_weather_layer()

	player = PLAYER_SCRIPT.new()
	player.name = "林建国"
	player.position = Vector2(2048, 1024)
	actors.add_child(player)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WORLD_SIZE.x)
	camera.limit_bottom = int(WORLD_SIZE.y)
	player.add_child(camera)
	camera.position = Vector2.ZERO
	camera.make_current()


	if not NPC_CATALOG.validate():
		push_error("NPC 主表加载失败：" + NPC_CATALOG.load_error())
	else:
		for resident in NPC_CATALOG.characters():
			var resident_name := str(resident.get("display_name", ""))
			var role := str(resident.get("role", ""))
			var spawn_data: Array = resident.get("spawn_world_px", [0, 0])
			var target_data: Array = resident.get("initial_target_world_px", spawn_data)
			var spawn := Vector2(float(spawn_data[0]), float(spawn_data[1]))
			var target := Vector2(float(target_data[0]), float(target_data[1]))
			var sprite_path := str(resident.get("sprite_path", ""))
			var display_width := float(resident.get("display_width_px", 0))
			var display_height := float(resident.get("display_height_px", 0))
			if str(resident.get("movement", "")) == "static":
				_add_static_npc(resident_name, role, spawn, sprite_path, display_width, display_height)
			else:
				var cell_data: Array = resident.get("cell_px", [0, 0])
				var cell := Vector2i(int(cell_data[0]), int(cell_data[1]))
				_add_npc(resident_name, role, spawn, target, sprite_path, cell, display_width, display_height)
	_add_market_crowd()
	_build_bicycle_rigs()

func _add_collision(position: Vector2, dimensions: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = position + dimensions * 0.5
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	shape_node.shape = shape
	body.add_child(shape_node)
	add_child(body)
	var group: Array = collision_bodies_by_location.get(current_location, [])
	group.append(body)
	collision_bodies_by_location[current_location] = group

func _build_street_foreground() -> void:
	_add_scene_fringe_patch(Rect2(770, 146, 120, 34), 0.0)
	_add_scene_fringe_patch(Rect2(1132, 232, 280, 36), -1.6)
	var lantern_texture: Texture2D = load("res://assets/migration/prop-lantern.png")
	var lantern_pivot := Node2D.new()
	lantern_pivot.name = "HangingRedLantern"
	lantern_pivot.position = Vector2(170 + 26, 262)
	lantern_pivot.z_index = 20
	var lantern := Sprite2D.new()
	lantern.name = "LanternSprite"
	lantern.texture = lantern_texture
	lantern.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var lantern_scale := 98.0 / lantern_texture.get_height()
	lantern.scale = Vector2.ONE * lantern_scale
	lantern.position = Vector2(0, 49)
	lantern_pivot.add_child(lantern)
	foreground_layers.add_child(lantern_pivot)
	foreground_patches.append({"node":lantern_pivot, "phase":0.0, "kind":"sway"})
	var leaf_image := Image.create(5, 7, false, Image.FORMAT_RGBA8)
	leaf_image.fill(Color(0, 0, 0, 0))
	for y in range(7):
		var half_width := 1 if y == 0 or y == 6 else 2
		for x in range(2 - half_width, 3 + half_width):
			leaf_image.set_pixel(x, y, Color(0.78, 0.43, 0.16, 0.95))
	leaf_image.set_pixel(2, 3, Color(0.44, 0.30, 0.13, 1.0))
	var leaf_particles := CPUParticles2D.new()
	leaf_particles.name = "HutongFallingLeaves"
	leaf_particles.position = Vector2(205, 300)
	leaf_particles.z_index = -5
	leaf_particles.texture = ImageTexture.create_from_image(leaf_image)
	leaf_particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	leaf_particles.amount = 10
	leaf_particles.lifetime = 3.8
	leaf_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaf_particles.emission_rect_extents = Vector2(48, 18)
	leaf_particles.direction = Vector2(1.0, 0.35)
	leaf_particles.spread = 24.0
	leaf_particles.gravity = Vector2(10.0, 14.0)
	leaf_particles.initial_velocity_min = 10.0
	leaf_particles.initial_velocity_max = 22.0
	leaf_particles.angular_velocity_min = -55.0
	leaf_particles.angular_velocity_max = 55.0
	leaf_particles.scale_amount_min = 0.8
	leaf_particles.scale_amount_max = 1.0
	leaf_particles.color = Color(1.0, 0.92, 0.76, 0.82)
	leaf_particles.emitting = true
	foreground_layers.add_child(leaf_particles)

func _add_market_crowd() -> void:
	var residents := [
		{"name":"集市顾客·小伙","position":Vector2(1600, 960),"sheet":"res://assets/migration/walk-boy.png","cell":Vector2i(207, 270),"height":96.0},
		{"name":"集市顾客·师傅","position":Vector2(1800, 960),"sheet":"res://assets/migration/walk-man.png","cell":Vector2i(369, 402),"height":110.0}
	]
	for resident in residents:
		var body := Node2D.new()
		body.name = str(resident.name)
		body.position = resident.position
		body.visible = false
		var shadow := Polygon2D.new()
		shadow.color = Color(0.10, 0.08, 0.06, 0.15)
		shadow.polygon = _ellipse_points(10.5, 3.4, 24)
		shadow.position = Vector2(0, 0)
		body.add_child(shadow)
		var sprite := AnimatedSprite2D.new()
		sprite.name = "Sprite"
		sprite.sprite_frames = _make_npc_frames(load(str(resident.sheet)), resident.cell)
		var height := float(resident.height)
		sprite.scale = Vector2.ONE * (height / float(resident.cell.y))
		sprite.position = Vector2(0, -height * 0.5)
		sprite.play("idle_up")
		body.add_child(sprite)
		actors.add_child(body)
		market_crowd.append({"node":body, "sprite":sprite, "base_position":sprite.position, "base_scale":sprite.scale, "phase":randf_range(0.0, TAU)})

func _build_market_lanterns() -> void:
	market_lantern_layer = Node2D.new()
	market_lantern_layer.name = "MarketHangingLanterns"
	market_lantern_layer.z_index = 20
	market_lantern_layer.visible = false
	add_child(market_lantern_layer)
	var lantern_texture: Texture2D = load("res://assets/migration/prop-lantern.png")
	var positions := [Vector2(155, 254), Vector2(555, 254), Vector2(962, 254), Vector2(1448, 254), Vector2(1515, 254), Vector2(1608, 254)]
	for index in range(positions.size()):
		var pivot := Node2D.new()
		pivot.name = "MarketLantern_%d" % index
		pivot.position = positions[index]
		var sprite := Sprite2D.new()
		sprite.texture = lantern_texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2.ONE * (68.0 / lantern_texture.get_height())
		sprite.position = Vector2(0, 34)
		pivot.add_child(sprite)
		market_lantern_layer.add_child(pivot)
		market_lanterns.append({"node":pivot, "phase":float(index) * 0.65})

func _build_bicycle_rigs() -> void:
	var rig := Node2D.new()
	rig.name = "CyclingResident_Market"
	# Keep the animated bicycle in the open lower lane, away from the cyclist already painted into the market backdrop.
	rig.position = Vector2(2400, 960)
	rig.z_index = 4
	var wheels: Array[Node2D] = []
	for wheel_x in [-45.0, 45.0]:
		var wheel := Node2D.new()
		wheel.position = Vector2(wheel_x, 0)
		var rim := Line2D.new()
		rim.width = 2.0
		rim.default_color = Color("#3b3028")
		var circle := PackedVector2Array()
		for point_index in range(25):
			var angle := TAU * float(point_index) / 24.0
			circle.append(Vector2(cos(angle), sin(angle)) * 24.0)
		rim.points = circle
		wheel.add_child(rim)
		var spokes := Line2D.new()
		spokes.width = 1.5
		spokes.default_color = Color("#5a4635")
		spokes.points = PackedVector2Array([Vector2.ZERO, Vector2(24, 0), Vector2.ZERO, Vector2(-24, 0), Vector2.ZERO, Vector2(0, 24), Vector2.ZERO, Vector2(0, -24)])
		wheel.add_child(spokes)
		rig.add_child(wheel)
		wheels.append(wheel)
	var frame := Line2D.new()
	frame.width = 3.0
	frame.default_color = Color("#59402e")
	frame.points = PackedVector2Array([Vector2(-45, 0), Vector2(-10, 0), Vector2(45, 0), Vector2(-45, 0), Vector2(-14, -26), Vector2(45, 0), Vector2(-14, -26), Vector2(12, -26), Vector2(45, 0)])
	rig.add_child(frame)
	var handlebar := Line2D.new()
	handlebar.width = 3.0
	handlebar.default_color = Color("#59402e")
	handlebar.points = PackedVector2Array([Vector2(45, 0), Vector2(40, -28), Vector2(54, -28)])
	rig.add_child(handlebar)
	var seat := Line2D.new()
	seat.width = 3.0
	seat.default_color = Color("#30251f")
	seat.points = PackedVector2Array([Vector2(-20, -30), Vector2(-7, -30)])
	rig.add_child(seat)
	# A real resident sprite sits on the saddle; the bicycle is not an empty prop.
	var rider := AnimatedSprite2D.new()
	rider.name = "CyclingResident"
	rider.sprite_frames = _make_npc_frames(load("res://assets/migration/walk-man.png"), Vector2i(369, 402))
	rider.animation = "walk_right"
	rider.play()
	rider.position = Vector2(-4, -58)
	rider.scale = Vector2.ONE * 0.285
	rider.z_index = 2
	rig.add_child(rider)
	actors.add_child(rig)
	cycling_rigs.append({"node":rig, "wheels":wheels, "rider":rider, "phase":0.0, "base_position":rig.position, "direction":1.0})

func _add_scene_fringe_patch(region: Rect2, phase: float) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = background_sprite.texture
	atlas.region = region
	var patch := Sprite2D.new()
	patch.name = "AwningFringe"
	patch.texture = atlas
	patch.centered = true
	patch.position = region.position + region.size * 0.5
	patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fade_shader := Shader.new()
	fade_shader.code = "shader_type canvas_item;\nvoid fragment() {\n vec4 sample_color = texture(TEXTURE, UV);\n float fade = 1.0 - smoothstep(0.52, 0.96, UV.y);\n COLOR = vec4(sample_color.rgb, sample_color.a * fade);\n}"
	var shader_material := ShaderMaterial.new()
	shader_material.shader = fade_shader
	patch.material = shader_material
	foreground_layers.add_child(patch)
	foreground_patches.append({"node":patch, "base_position":patch.position, "phase":phase, "kind":"fringe"})

func _update_foreground_animation(delta: float) -> void:
	world_animation_time += delta
	if foreground_layers != null and foreground_layers.visible:
		for item in foreground_patches:
			var node: Node2D = item.node
			var phase := float(item.phase)
			if str(item.kind) == "sway":
				node.rotation = sin(world_animation_time * 1.745 + phase) * deg_to_rad(3.4)
			else:
				node.position = item.base_position + Vector2(0, sin(world_animation_time * 1.9 + phase) * 1.5)
				node.rotation = sin(world_animation_time * 1.9 + phase) * deg_to_rad(0.9)
	for item in grass_patches:
		var blade: Node2D = item.node
		var phase := float(item.phase)
		blade.rotation = sin(world_animation_time * 2.2 + phase) * deg_to_rad(18.0)
	for item in cycling_rigs:
		var rig: Node2D = item.node
		rig.visible = current_location == "market"
		if not rig.visible:
			continue
		var rider: AnimatedSprite2D = item.rider
		var phase := float(item.phase) + delta * 1.15
		item.phase = phase
		var direction := float(item.direction)
		var base: Vector2 = item.base_position
		var travel := sin(phase) * 64.0
		rig.position = base + Vector2(travel, 0)
		rider.flip_h = cos(phase) < 0.0
		rider.position.y = -58.0 + sin(phase * 8.0) * 2.0
		for wheel in item.wheels:
			wheel.rotation += delta * 3.6 * (1.0 if cos(phase) >= 0.0 else -1.0)
	for item in market_lanterns:
		var lantern: Node2D = item.node
		lantern.rotation = sin(world_animation_time * 1.8 + float(item.phase)) * deg_to_rad(3.4)
	for item in market_crowd:
		var body: Node2D = item.node
		body.visible = current_location == "market"
		var sprite: AnimatedSprite2D = item.sprite
		if body.visible:
			var breathe := (sin(world_animation_time * TAU / 3.2 + float(item.phase)) + 1.0) * 0.5
			sprite.position = item.base_position + Vector2(0, 1.3 * breathe)
			sprite.scale = Vector2(item.base_scale.x, item.base_scale.y * (1.0 + 0.014 * breathe))

func _update_weather_origin() -> void:
	if player == null:
		return
	if rain_particles != null:
		rain_particles.position = player.position + Vector2(0, -380)
		rain_particles.emission_rect_extents = Vector2(650, 18)
	if snow_particles != null:
		snow_particles.position = player.position + Vector2(0, -350)
		snow_particles.emission_rect_extents = Vector2(650, 18)

func _build_weather_layer() -> void:
	weather_layer = Node2D.new()
	weather_layer.name = "WeatherLayer"
	weather_layer.z_index = 30
	add_child(weather_layer)
	var rain_image := Image.create(1, 5, false, Image.FORMAT_RGBA8)
	rain_image.fill(Color(0, 0, 0, 0))
	for y in range(5):
		rain_image.set_pixel(0, y, Color(0.55, 0.72, 0.92, 0.9))
	rain_particles = CPUParticles2D.new()
	rain_particles.name = "SpringRain"
	rain_particles.position = Vector2(2048, -8)
	rain_particles.texture = ImageTexture.create_from_image(rain_image)
	rain_particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rain_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain_particles.emission_rect_extents = Vector2(2048, 18)
	rain_particles.amount = 88
	rain_particles.lifetime = 2.8
	rain_particles.direction = Vector2(0, 1)
	rain_particles.spread = 5.0
	rain_particles.gravity = Vector2(0, 0)
	rain_particles.initial_velocity_min = 280.0
	rain_particles.initial_velocity_max = 340.0
	rain_particles.scale_amount_min = 0.8
	rain_particles.scale_amount_max = 1.0
	rain_particles.color = Color(0.82, 0.91, 1.0, 0.62)
	rain_particles.emitting = false
	weather_layer.add_child(rain_particles)

	var snow_image := Image.create(3, 3, false, Image.FORMAT_RGBA8)
	snow_image.fill(Color(0, 0, 0, 0))
	for point in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]:
		snow_image.set_pixel(point.x, point.y, Color(0.95, 0.97, 1.0, 1.0))
	snow_particles = CPUParticles2D.new()
	snow_particles.name = "WinterSnow"
	snow_particles.position = Vector2(2048, -8)
	snow_particles.texture = ImageTexture.create_from_image(snow_image)
	snow_particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	snow_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow_particles.emission_rect_extents = Vector2(2048, 18)
	snow_particles.amount = 54
	snow_particles.lifetime = 16.0
	snow_particles.direction = Vector2(0, 1)
	snow_particles.spread = 18.0
	snow_particles.gravity = Vector2(0, 10)
	snow_particles.initial_velocity_min = 20.0
	snow_particles.initial_velocity_max = 32.0
	snow_particles.angular_velocity_min = -24.0
	snow_particles.angular_velocity_max = 24.0
	snow_particles.scale_amount_min = 0.8
	snow_particles.scale_amount_max = 1.1
	snow_particles.color = Color(1.0, 1.0, 1.0, 0.82)
	snow_particles.emitting = false
	weather_layer.add_child(snow_particles)

func _update_weather() -> void:
	var previous_weather := weather
	var cycle := posmod(calendar_day - 1, 7)
	if calendar_month == 12 or calendar_month <= 2:
		if cycle == 2 or cycle == 5:
			weather = "小雪"
		elif cycle == 1 or cycle == 6:
			weather = "阴"
		else:
			weather = "晴"
	elif calendar_month >= 6 and calendar_month <= 8:
		if cycle == 3 or cycle == 6:
			weather = "阵雨"
		elif cycle == 1 or cycle == 4:
			weather = "多云"
		else:
			weather = "晴"
	else:
		if cycle == 3:
			weather = "小雨"
		elif cycle == 1 or cycle == 5:
			weather = "多云"
		else:
			weather = "晴"
	if previous_weather != weather:
		if rain_particles != null:
			rain_particles.emitting = weather == "小雨" or weather == "阵雨"
		if snow_particles != null:
			snow_particles.emitting = weather == "小雪"

func _build_location_collision_groups() -> void:
	var original_location := current_location
	current_location = "home"
	# The north gate (x=600..1100) is intentionally open to the street.
	_add_collision(Vector2(0, 0), Vector2(600, 205))
	_add_collision(Vector2(1100, 0), Vector2(572, 205))
	_add_collision(Vector2(0, 205), Vector2(280, 475))
	_add_collision(Vector2(1390, 205), Vector2(282, 475))
	_add_collision(Vector2(0, 680), Vector2(1672, 14))

	current_location = "school"
	_add_collision(Vector2(0, 0), Vector2(460, 350))
	_add_collision(Vector2(460, 0), Vector2(160, 230))
	_add_collision(Vector2(1050, 0), Vector2(160, 230))
	_add_collision(Vector2(1210, 0), Vector2(462, 350))
	_add_collision(Vector2(0, 680), Vector2(1672, 14))

	current_location = "market"
	_add_collision(Vector2(0, 0), Vector2(420, 340))
	_add_collision(Vector2(420, 0), Vector2(380, 300))
	_add_collision(Vector2(850, 0), Vector2(400, 300))
	_add_collision(Vector2(1250, 0), Vector2(422, 340))
	_add_collision(Vector2(0, 680), Vector2(1672, 14))

	current_location = "factory"
	# Leave the factory gate open so the north-edge exit can be reached.
	_add_collision(Vector2(0, 0), Vector2(400, 285))
	_add_collision(Vector2(1300, 0), Vector2(372, 285))
	_add_collision(Vector2(0, 285), Vector2(340, 235))
	_add_collision(Vector2(1330, 285), Vector2(342, 235))
	_add_collision(Vector2(0, 680), Vector2(1672, 14))
	current_location = original_location

func _set_active_location_collisions(location_key: String) -> void:
	for key in collision_bodies_by_location:
		for body in collision_bodies_by_location[key]:
			var active := str(key) == location_key
			body.collision_layer = 1 if active else 0
			body.collision_mask = 1 if active else 0

func _apply_location(location_key: String, set_spawn: bool) -> void:
	if not LOCATION_DATA.has(location_key):
		return
	current_location = location_key
	var location: Dictionary = LOCATION_DATA[location_key]
	if world_map_renderer != null and not world_map_renderer.load_map(location_key):
		push_error("地图切换失败：" + location_key)
		return
	if world_map_renderer != null:
		world_map_renderer.set_farm_plots(farm_plots if location_key == "home" else [])
		var bounds: Rect2 = world_map_renderer.map_bounds()
		camera.limit_left = int(bounds.position.x)
		camera.limit_top = int(bounds.position.y)
		camera.limit_right = int(bounds.end.x)
		camera.limit_bottom = int(bounds.end.y)
	if background_sprite != null:
		background_sprite.visible = false
	if foreground_layers != null:
		foreground_layers.visible = false
	if market_lantern_layer != null:
		market_lantern_layer.visible = false
	if weather_layer != null:
		weather_layer.visible = not location_key.begins_with("interior_")
	for grass_item in grass_patches:
		grass_item.node.visible = false
	if minimap != null and world_map_renderer != null:
		minimap.texture = world_map_renderer.minimap_texture
	if set_spawn:
		player.position = location.spawn
		player.velocity = Vector2.ZERO
	_refresh_npc_schedules(true)

func _add_npc(npc_name: String, role: String, start: Vector2, target: Vector2, sheet_path: String, cell: Vector2i, width: float, height: float) -> void:
	var body := CharacterBody2D.new()
	body.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	body.name = npc_name
	body.position = start
	body.collision_layer = 2
	body.collision_mask = 1
	var capsule := CapsuleShape2D.new()
	capsule.radius = 9
	capsule.height = 28
	var collider := CollisionShape2D.new()
	collider.shape = capsule
	collider.position = Vector2(0, -14)
	body.add_child(collider)
	var shadow := Polygon2D.new()
	shadow.name = "FootShadow"
	shadow.color = Color(0.10, 0.08, 0.06, 0.16)
	shadow.polygon = _ellipse_points(11.0, 3.6, 24)
	shadow.position = Vector2(0, 0)
	body.add_child(shadow)
	var activity_label := Label.new()
	activity_label.name = "ActivityLabel"
	activity_label.position = Vector2(-68, -height - 28)
	activity_label.size = Vector2(136, 22)
	activity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	activity_label.add_theme_font_size_override("font_size", 12)
	if ResourceLoader.exists("res://assets/fonts/NotoSansSC-VF.ttf"):
		activity_label.add_theme_font_override("font", _get_cjk_ui_font())
	activity_label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.72, 1.0))
	activity_label.add_theme_color_override("font_outline_color", Color(0.10, 0.08, 0.06, 1.0))
	activity_label.add_theme_constant_override("outline_size", 3)
	body.add_child(activity_label)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	# Increase character presence while preserving the source sprite's natural aspect ratio.
	var uniform_scale := (height * 1.14) / float(cell.y)
	sprite.position = Vector2(0, -height * 0.57)
	sprite.scale = Vector2.ONE * uniform_scale
	sprite.sprite_frames = _make_npc_frames(load(sheet_path), cell)
	sprite.play("idle_down")
	body.add_child(sprite)
	var action_prop := _make_npc_action_prop(npc_name)
	if action_prop != null:
		body.add_child(action_prop)
	actors.add_child(body)
	npc_data.append({"node":body, "target":target, "origin":start, "phase":randf_range(0.0, TAU), "role":role, "activity": "在街上走走", "activity_label": activity_label, "sprite_base_position":sprite.position, "sprite_base_scale":sprite.scale, "action_prop":action_prop})

func _add_static_npc(npc_name: String, role: String, position: Vector2, texture_path: String, width: float, height: float) -> void:
	var body := CharacterBody2D.new()
	body.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	body.name = npc_name
	body.position = position
	body.collision_layer = 2
	body.collision_mask = 1
	var capsule := CapsuleShape2D.new()
	capsule.radius = 9
	capsule.height = 28
	var collider := CollisionShape2D.new()
	collider.shape = capsule
	collider.position = Vector2(0, -14)
	body.add_child(collider)
	var shadow := Polygon2D.new()
	shadow.name = "FootShadow"
	shadow.color = Color(0.10, 0.08, 0.06, 0.16)
	shadow.polygon = _ellipse_points(11.0, 3.6, 24)
	shadow.position = Vector2(0, 0)
	body.add_child(shadow)
	var activity_label := Label.new()
	activity_label.name = "ActivityLabel"
	activity_label.position = Vector2(-68, -height - 28)
	activity_label.size = Vector2(136, 22)
	activity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	activity_label.add_theme_font_size_override("font_size", 12)
	if ResourceLoader.exists("res://assets/fonts/NotoSansSC-VF.ttf"):
		activity_label.add_theme_font_override("font", load("res://assets/fonts/NotoSansSC-VF.ttf"))
	activity_label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.72, 1.0))
	activity_label.add_theme_color_override("font_outline_color", Color(0.10, 0.08, 0.06, 1.0))
	activity_label.add_theme_constant_override("outline_size", 3)
	body.add_child(activity_label)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load(texture_path)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var texture_size := sprite.texture.get_size()
	var scale_factor := minf(width / texture_size.x, height / texture_size.y) * 1.12
	sprite.scale = Vector2.ONE * scale_factor
	sprite.position = Vector2(0, -texture_size.y * scale_factor * 0.5)
	body.add_child(sprite)
	var action_prop := _make_npc_action_prop(npc_name)
	if action_prop != null:
		body.add_child(action_prop)
	actors.add_child(body)
	npc_data.append({"node":body, "target":position, "origin":position, "phase":0.0, "role":role, "activity":"在车间工作", "activity_label":activity_label, "static":true, "sprite_base_position":sprite.position, "sprite_base_scale":sprite.scale, "action_prop":action_prop})


func _get_cjk_ui_font() -> Font:
	if cjk_ui_font != null:
		return cjk_ui_font
	var font_path := "res://assets/fonts/NotoSansSC-VF.ttf"
	if not ResourceLoader.exists(font_path):
		return null
	var variation := FontVariation.new()
	variation.base_font = load(font_path)
	variation.variation_opentype = {"wght": 500.0}
	cjk_ui_font = variation
	return cjk_ui_font

func _ellipse_points(radius_x: float, radius_y: float, segments: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(segments):
		var angle := TAU * float(index) / float(segments)
		points.append(Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points

func _make_npc_frames(texture: Texture2D, cell: Vector2i) -> SpriteFrames:
	var result := SpriteFrames.new()
	var dirs := ["down", "up", "right", "left"]
	for row in range(4):
		var walk: String = "walk_" + dirs[row]
		result.add_animation(walk)
		result.set_animation_speed(walk, 7.0)
		result.set_animation_loop(walk, true)
		for col in range(1, 5):
			var frame := AtlasTexture.new()
			frame.atlas = texture
			frame.region = Rect2(Vector2i(col * cell.x, row * cell.y), cell)
			result.add_frame(walk, frame)
		var idle: String = "idle_" + dirs[row]
		result.add_animation(idle)
		result.set_animation_loop(idle, true)
		var frame_idle := AtlasTexture.new()
		frame_idle.atlas = texture
		frame_idle.region = Rect2(Vector2i(0, row * cell.y), cell)
		result.add_frame(idle, frame_idle)
	return result

func _refresh_npc_schedules(force: bool = false) -> void:
	var minute_of_day := posmod(minutes, 24 * 60)
	for index in range(npc_data.size()):
		var item: Dictionary = npc_data[index]
		var body: CharacterBody2D = item.node
		var state: Dictionary = NPC_SCHEDULE.state_for(body.name, minute_of_day)
		var state_location := str(state.get("location", "street"))
		var should_be_visible := state_location == current_location and bool(state.get("present", true))
		var became_visible := body.visible != should_be_visible
		var previous_target: Vector2 = item.get("target", state.target)
		var target_changed := not previous_target.is_equal_approx(state.target)
		var activity_changed := str(item.get("activity", "")) != str(state.activity)
		var location_changed := str(item.get("location", "")) != state_location
		if not (force or activity_changed or location_changed or target_changed or became_visible):
			continue
		if became_visible:
			body.visible = should_be_visible
			body.collision_layer = 2 if should_be_visible else 0
			body.collision_mask = 1 if should_be_visible else 0
			body.velocity = Vector2.ZERO
			if should_be_visible:
				body.position = state.target
			item["path"] = PackedVector2Array()
			item["path_index"] = 0
		elif not should_be_visible:
			item["path"] = PackedVector2Array()
			item["path_index"] = 0
		elif force or target_changed or location_changed:
			var route: PackedVector2Array = world_map_renderer.path_between(body.position, state.target) if world_map_renderer != null else PackedVector2Array()
			item["path"] = route
			item["path_index"] = 1 if route.size() > 1 else 0
		item["target"] = state.target
		item["activity"] = state.activity
		item["pose"] = str(state.get("pose", "idle"))
		item["location"] = state_location
		var activity_label: Label = item.activity_label
		activity_label.text = str(state.activity)
		item.activity_label = activity_label
		npc_data[index] = item

func _update_npc_walk(delta: float) -> void:
	# Show only the closest resident's activity caption; stacked labels obscure faces and scenery.
	var nearest_label_index := -1
	var nearest_label_distance := 142.0
	for index in range(npc_data.size()):
		var candidate: CharacterBody2D = npc_data[index].node
		var candidate_distance := player.position.distance_to(candidate.position)
		if candidate.visible and candidate_distance < nearest_label_distance:
			nearest_label_distance = candidate_distance
			nearest_label_index = index
	for index in range(npc_data.size()):
		var item: Dictionary = npc_data[index]
		var body: CharacterBody2D = item.node
		var target: Vector2 = item.target
		var route: PackedVector2Array = item.get("path", PackedVector2Array())
		var route_index := int(item.get("path_index", 0))
		var steering: Dictionary = NPC_ROUTE_FOLLOWER.steering(body.position, route, route_index)
		var direction: Vector2 = steering.direction
		route_index = int(steering.route_index)
		item["path_index"] = route_index
		npc_data[index]["path_index"] = route_index
		var activity_label: Label = item.activity_label
		activity_label.visible = index == nearest_label_index
		var sprite_node: Node2D = body.get_node("Sprite")
		var base_position: Vector2 = item.sprite_base_position
		var base_scale: Vector2 = item.sprite_base_scale
		var school_child_scale := 1.10 if current_location == "school" and body.name in ["小明", "小女孩"] else 1.0
		base_position = Vector2(base_position.x, base_position.y * school_child_scale)
		base_scale *= school_child_scale
		var action_prop: Node2D = item.get("action_prop")
		var activity := str(item.get("activity", ""))
		var pose := str(item.get("pose", "idle"))
		if action_prop != null:
			var stationary := direction.length() < 8.0
			match action_prop.name:
				"Newspaper":
					action_prop.visible = stationary and (activity.contains("看报") or pose == "reading")
				"VendorCall":
					action_prop.visible = stationary and (activity.contains("摆摊") or pose == "selling")
				"ToolPose":
					action_prop.visible = stationary and pose in ["working", "repairing", "teaching"]
				"HouseworkPose":
					action_prop.visible = stationary and pose in ["housework", "cooking"]
				"SchoolBook":
					action_prop.visible = stationary and pose in ["studying", "reading"]
			if action_prop.name == "Newspaper" and action_prop.visible:
				action_prop.rotation = sin(world_animation_time * 3.8) * 0.10
			elif action_prop.name == "VendorCall" and action_prop.visible:
				action_prop.scale = Vector2.ONE * (1.0 + 0.05 * absf(sin(world_animation_time * 5.0)))
		if direction.length() < 8.0:
			var posture_rotation := 0.0
			if pose in ["working", "repairing", "teaching"]:
				posture_rotation = sin(world_animation_time * 2.8 + float(item.phase)) * 0.045 - 0.035
			elif pose == "cooking" or pose == "housework":
				posture_rotation = sin(world_animation_time * 3.6 + float(item.phase)) * 0.035
			elif pose == "eating":
				posture_rotation = sin(world_animation_time * 2.0 + float(item.phase)) * 0.02
			sprite_node.rotation = posture_rotation
			var breathe := (sin(world_animation_time * TAU / 3.1 + float(item.phase)) + 1.0) * 0.5
			var breath_strength := 0.010 if body.name == "赵师傅" else 0.014
			sprite_node.position = base_position + Vector2(0, 1.2 * breathe)
			sprite_node.scale = Vector2(base_scale.x, base_scale.y * (1.0 + breath_strength * breathe))
			body.velocity = Vector2.ZERO
			if sprite_node is AnimatedSprite2D:
				if sprite_node.animation != "idle_down":
					sprite_node.animation = "idle_down"
				sprite_node.frame = 0
				sprite_node.stop()
			npc_data[index]["stride_distance"] = 0.0
			npc_data[index]["blocked_timer"] = 0.0
			npc_data[index]["repath_cooldown"] = maxf(0.0, float(item.get("repath_cooldown", 0.0)) - delta)
			continue
		sprite_node.position = base_position
		sprite_node.scale = base_scale
		sprite_node.rotation = 0.0
		direction = direction.normalized()
		body.velocity = direction * 48.0
		var position_before := body.position
		body.move_and_slide()
		if sprite_node is AnimatedSprite2D:
			var face := "right"
			if absf(direction.y) > absf(direction.x):
				face = "down" if direction.y > 0.0 else "up"
			else:
				face = "right" if direction.x > 0.0 else "left"
			var walk_animation := "walk_" + face
			if sprite_node.animation != walk_animation:
				sprite_node.animation = walk_animation
			var travelled := body.position.distance_to(position_before)
			if travelled > 0.001:
				var stride_distance := float(item.get("stride_distance", 0.0)) + travelled
				npc_data[index]["stride_distance"] = stride_distance
				sprite_node.frame = STRIDE_SYNC.frame_index(stride_distance, sprite_node.sprite_frames.get_frame_count(walk_animation))
			var blocked_state: Dictionary = NPC_ROUTE_FOLLOWER.update_stuck_timer(float(item.get("blocked_timer", 0.0)), delta, travelled, true)
			var repath_cooldown := maxf(0.0, float(item.get("repath_cooldown", 0.0)) - delta)
			item["blocked_timer"] = float(blocked_state.timer)
			item["repath_cooldown"] = repath_cooldown
			if bool(blocked_state.should_repath) and repath_cooldown <= 0.0 and world_map_renderer != null:
				var replacement_route: PackedVector2Array = world_map_renderer.path_between(body.position, target)
				if not replacement_route.is_empty():
					item["path"] = replacement_route
					item["path_index"] = 1 if replacement_route.size() > 1 else 0
				item["repath_cooldown"] = 1.6
			npc_data[index] = item
			sprite_node.pause()

func _build_ambient_grass() -> void:
	var placements := {
		"street":[Vector2(80, 610), Vector2(330, 600), Vector2(1510, 600), Vector2(1580, 620)],
		"home":[Vector2(360, 610), Vector2(1280, 610), Vector2(1330, 625)],
		"school":[Vector2(680, 610), Vector2(980, 620), Vector2(1120, 610)],
		"market":[Vector2(300, 610), Vector2(780, 620), Vector2(1320, 610)],
		"factory":[Vector2(390, 610), Vector2(1280, 610), Vector2(1450, 625)]
	}
	for location_key in placements:
		for base in placements[location_key]:
			for blade_index in range(5):
				var blade := Polygon2D.new()
				blade.name = "WindGrassBlade"
				blade.color = [Color("#71834b"), Color("#8c9852"), Color("#a0a45c")][blade_index % 3]
				blade.polygon = PackedVector2Array([Vector2(-1, 0), Vector2(0, -8 - blade_index % 3 * 3), Vector2(2, 0)])
				blade.position = base + Vector2(blade_index * 3 - 6, 0)
				blade.z_index = 3
				ambient_layers.add_child(blade)
				grass_patches.append({"node":blade, "location":location_key, "phase":float(blade_index) * 0.7 + base.x * 0.01, "base_rotation":0.0})

func _make_npc_action_prop(npc_name: String) -> Node2D:
	if npc_name == "王大爷":
		var paper := Node2D.new()
		paper.name = "Newspaper"
		paper.position = Vector2(12, -48)
		var sheet := Polygon2D.new()
		sheet.color = Color("#e8dfc6")
		sheet.polygon = PackedVector2Array([Vector2(-10,-7), Vector2(10,-7), Vector2(10,7), Vector2(-10,7)])
		paper.add_child(sheet)
		var fold := Polygon2D.new()
		fold.color = Color("#8d8069")
		fold.polygon = PackedVector2Array([Vector2(-7,-4), Vector2(7,-4), Vector2(7,-3), Vector2(-7,-3)])
		paper.add_child(fold)
		paper.visible = false
		return paper
	if npc_name == "刘大爷":
		var callout := Node2D.new()
		callout.name = "VendorCall"
		callout.position = Vector2(0, -142)
		var words := Label.new()
		words.text = "新鲜菜！来看看！"
		words.position = Vector2(-68, 0)
		words.size = Vector2(136, 24)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_theme_font_size_override("font_size", 13)
		if ResourceLoader.exists("res://assets/fonts/NotoSansSC-VF.ttf"):
			words.add_theme_font_override("font", _get_cjk_ui_font())
		words.add_theme_color_override("font_color", Color("#fff0c8"))
		words.add_theme_color_override("font_outline_color", Color("#35251b"))
		words.add_theme_constant_override("outline_size", 4)
		callout.add_child(words)
		callout.visible = false
		return callout
	if npc_name == "赵师傅":
		var tool := Node2D.new()
		tool.name = "ToolPose"
		tool.position = Vector2(18, -48)
		var handle := Polygon2D.new()
		handle.color = Color("#8c6746")
		handle.polygon = PackedVector2Array([Vector2(-2, 8), Vector2(2, 8), Vector2(8, -18), Vector2(4, -20)])
		tool.add_child(handle)
		var head := Polygon2D.new()
		head.color = Color("#8d9897")
		head.polygon = PackedVector2Array([Vector2(0, -21), Vector2(14, -21), Vector2(14, -16), Vector2(0, -16)])
		tool.add_child(head)
		tool.visible = false
		return tool
	if npc_name == "方婶":
		var broom := Node2D.new()
		broom.name = "HouseworkPose"
		broom.position = Vector2(18, -44)
		var shaft := Polygon2D.new()
		shaft.color = Color("#79583d")
		shaft.polygon = PackedVector2Array([Vector2(-2, 10), Vector2(2, 10), Vector2(9, -24), Vector2(5, -24)])
		broom.add_child(shaft)
		var bristles := Polygon2D.new()
		bristles.color = Color("#c2a36c")
		bristles.polygon = PackedVector2Array([Vector2(4, -27), Vector2(16, -25), Vector2(12, -17), Vector2(2, -18)])
		broom.add_child(bristles)
		broom.visible = false
		return broom
	if npc_name == "小明":
		var book := Node2D.new()
		book.name = "SchoolBook"
		book.position = Vector2(15, -42)
		var cover := Polygon2D.new()
		cover.color = Color("#8d4b3e")
		cover.polygon = PackedVector2Array([Vector2(-9, -8), Vector2(5, -8), Vector2(5, 9), Vector2(-9, 9)])
		book.add_child(cover)
		var pages := Polygon2D.new()
		pages.color = Color("#e6d9bd")
		pages.polygon = PackedVector2Array([Vector2(-6, -6), Vector2(3, -6), Vector2(3, 7), Vector2(-6, 7)])
		book.add_child(pages)
		book.visible = false
		return book
	return null

func _update_map_transitions(delta: float) -> void:
	transition_cooldown = maxf(0.0, transition_cooldown - delta)
	if transition_cooldown > 0.0 or dialogue_panel.visible or world_map_renderer == null:
		return
	var exit_data: Dictionary = world_map_renderer.exit_at(player.position)
	if exit_data.is_empty():
		return
	var target_location := str(exit_data.get("target", ""))
	var spawn_data: Array = exit_data.get("spawn", [])
	if not LOCATION_DATA.has(target_location) or spawn_data.size() != 2:
		return
	var spawn := Vector2(float(spawn_data[0]), float(spawn_data[1]))
	_change_location_at_edge(target_location, spawn)

func _change_location_at_edge(next_location: String, spawn: Vector2) -> void:
	if not LOCATION_DATA.has(next_location):
		return
	_apply_location(next_location, false)
	player.position = spawn
	player.velocity = Vector2.ZERO
	transition_cooldown = 0.9
	_advance_time(5)
	energy = maxi(0, energy - 1)
	if next_location == route_destination:
		var visit_memory := "第一次来到%s" % str(LOCATION_DATA[next_location].name)
		if not memories.has(visit_memory):
			memories.append(visit_memory)
		route_destination = ""
		player.cancel_route()
		_show_dialogue(str(LOCATION_DATA[next_location].name), str(LOCATION_DATA[next_location].description))
	elif next_location == "street" and not route_destination.is_empty():
		var requested_destination := route_destination
		route_destination = ""
		_travel_to_location(requested_destination)
	else:
		_show_dialogue("地点转换", "你沿着街巷走到了%s。" % str(LOCATION_DATA[next_location].name))
	_update_hud()

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	# Use a bundled Simplified Chinese font so HUD and dialogue render on every platform.
	var cjk_font_path := "res://assets/fonts/NotoSansSC-VF.ttf"
	if ResourceLoader.exists(cjk_font_path):
		cjk_ui_theme = Theme.new()
		cjk_ui_theme.default_font = _get_cjk_ui_font()
		root.theme = cjk_ui_theme
	hud.add_child(root)

	var status := PanelContainer.new()
	status.position = Vector2(16, 14)
	status.size = Vector2(350, 112)
	_style_panel(status)
	root.add_child(status)
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 10)
	status.add_child(status_row)
	var portrait := TextureRect.new()
	var portrait_atlas := AtlasTexture.new()
	portrait_atlas.atlas = load("res://assets/migration/walk-player.png")
	portrait_atlas.region = Rect2(90, 8, 190, 205)
	portrait.texture = portrait_atlas
	portrait.custom_minimum_size = Vector2(78, 88)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	status_row.add_child(portrait)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 20)
	status_row.add_child(status_label)

	var top_right := PanelContainer.new()
	top_right.anchor_left = 1
	top_right.anchor_right = 1
	top_right.offset_left = -425
	top_right.offset_right = -220
	top_right.offset_top = 14
	top_right.offset_bottom = 82
	_style_panel(top_right)
	root.add_child(top_right)
	clock_label = Label.new()
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_label.add_theme_font_size_override("font_size", 18)
	top_right.add_child(clock_label)

	minimap = TextureRect.new()
	minimap.texture = world_map_renderer.minimap_texture if world_map_renderer != null else null
	minimap.anchor_left = 1
	minimap.anchor_right = 1
	minimap.offset_left = -205
	minimap.offset_right = -16
	minimap.offset_top = 14
	minimap.offset_bottom = 124
	minimap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	minimap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(minimap)

	var quest := PanelContainer.new()
	quest.position = Vector2(16, 132)
	quest.size = Vector2(260, 72)
	_style_panel(quest)
	root.add_child(quest)
	quest_label = Label.new()
	quest_label.text = "主线任务\n去供销社买些生活用品"
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_label.add_theme_font_size_override("font_size", 17)
	quest.add_child(quest_label)

	var joystick := JOYSTICK_SCRIPT.new()
	joystick.position = Vector2(28, 490)
	joystick.size = Vector2(205, 205)
	joystick.vector_changed.connect(_on_joystick_changed)
	root.add_child(joystick)

	var interact_button := _make_button(root, "✦", Vector2(1135, 520), Vector2(82, 82))
	interact_button.tooltip_text = "对话 / 互动"
	interact_button.pressed.connect(_interact)
	var bag_button := _make_button(root, "▣", Vector2(1135, 615), Vector2(82, 82))
	bag_button.tooltip_text = "背包"
	bag_button.pressed.connect(_show_bag)
	var memory_button := _make_button(root, "◈", Vector2(1038, 615), Vector2(82, 82))
	memory_button.tooltip_text = "记忆册"
	memory_button.pressed.connect(_show_memories)
	var relation_button := _make_button(root, "♡", Vector2(748, 615), Vector2(82, 82))
	relation_button.tooltip_text = "街坊关系"
	relation_button.pressed.connect(_show_relationships)
	var map_button := _make_button(root, "◎", Vector2(290, 132), Vector2(82, 72))
	map_button.tooltip_text = "清河大地图"
	map_button.pressed.connect(_show_travel_menu)
	var rest_button := _make_button(root, "◷", Vector2(650, 615), Vector2(82, 82))
	rest_button.tooltip_text = "歇一小时"
	rest_button.pressed.connect(_rest_for_hour)
	var save_button := _make_button(root, "▤", Vector2(940, 615), Vector2(82, 82))
	save_button.tooltip_text = "保存进度"
	save_button.pressed.connect(_save_and_notify)
	interaction_hint = Label.new()
	interaction_hint.position = Vector2(390, 560)
	interaction_hint.size = Vector2(500, 42)
	interaction_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_hint.add_theme_font_size_override("font_size", 20)
	interaction_hint.add_theme_color_override("font_color", Color(1.0, 0.91, 0.72, 1.0))
	interaction_hint.add_theme_color_override("font_shadow_color", Color(0.08, 0.06, 0.04, 1.0))
	interaction_hint.add_theme_constant_override("shadow_offset_x", 2)
	interaction_hint.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(interaction_hint)

	dialogue_panel = PanelContainer.new()
	dialogue_panel.anchor_left = 0.5
	dialogue_panel.anchor_right = 0.5
	dialogue_panel.anchor_top = 1
	dialogue_panel.anchor_bottom = 1
	dialogue_panel.offset_left = -330
	dialogue_panel.offset_right = 330
	dialogue_panel.offset_top = -230
	dialogue_panel.offset_bottom = -18
	dialogue_panel.visible = false
	_style_panel(dialogue_panel)
	root.add_child(dialogue_panel)
	var dialogue_content := VBoxContainer.new()
	dialogue_content.add_theme_constant_override("separation", 6)
	dialogue_panel.add_child(dialogue_content)
	dialogue_text = Label.new()
	dialogue_text.custom_minimum_size = Vector2(620, 94)
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.add_theme_font_size_override("font_size", 22)
	dialogue_content.add_child(dialogue_text)
	dialogue_actions = HBoxContainer.new()
	dialogue_actions.add_theme_constant_override("separation", 8)
	dialogue_content.add_child(dialogue_actions)
	var close_dialogue := Button.new()
	close_dialogue.text = "×"
	close_dialogue.tooltip_text = "收起对话"
	close_dialogue.custom_minimum_size = Vector2(48, 42)
	close_dialogue.add_theme_font_size_override("font_size", 30)
	close_dialogue.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_dialogue.pressed.connect(func() -> void: dialogue_panel.visible = false)
	dialogue_content.add_child(close_dialogue)

func _style_panel(panel: PanelContainer) -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.12, 0.10, 0.08, 0.88)
	frame.border_color = Color(0.78, 0.64, 0.42, 1.0)
	frame.set_border_width_all(3)
	frame.set_corner_radius_all(7)
	frame.shadow_color = Color(0.02, 0.02, 0.02, 0.65)
	frame.shadow_size = 5
	frame.content_margin_left = 10
	frame.content_margin_right = 10
	frame.content_margin_top = 7
	frame.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", frame)

func _make_button(parent: Control, caption: String, at: Vector2, dimensions: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = at
	button.size = dimensions
	button.add_theme_font_size_override("font_size", 36)
	button.tooltip_text = caption
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.20, 0.16, 0.12, 0.92)
	style.border_color = Color(0.82, 0.69, 0.48, 1)
	style.set_border_width_all(3)
	style.set_corner_radius_all(15)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	parent.add_child(button)
	return button

func _on_joystick_changed(value: Vector2) -> void:
	if value.length() > 0.05 and not player.auto_route.is_empty():
		route_destination = ""
		interaction_hint.text = "已接管方向"
	player.set_virtual_input(value)

func _interact() -> void:
	if interaction_cooldown > 0.0 or dialogue_panel.visible or (map_panel != null and is_instance_valid(map_panel)):
		return
	if world_map_renderer != null:
		var map_target: Dictionary = world_map_renderer.interactable_near(player.position, 88.0)
		if not map_target.is_empty():
			_handle_map_interactable(map_target)
			return
	var nearest := _find_nearest_visible_npc()
	if not nearest.is_empty():
		_talk_to_npc(nearest)
		return
	_interact_location()

func _handle_map_interactable(target: Dictionary) -> void:
	var kind := str(target.get("kind", ""))
	var target_id := str(target.get("id", ""))
	var target_name := str(target.get("name", "附近"))
	match kind:
		"shop":
			if target_id == "coop":
				_buy_from_supply_coop()
			else:
				_enter_department_store()
		"stall":
			if target_id == "vegetable" or target_id == "grain":
				_buy_from_supply_coop()
			else:
				_show_dialogue(target_name, "摊主正在整理货物。你可以先看看摊上的东西，和摊主聊聊今天的行情。")
		"door":
			_travel_to_location(str(target.get("target", "")))
		"board":
			_show_quest_board()
		"work":
			if current_location == "factory" or current_location == "interior_factory":
				if not zhao_repair_learned:
					_start_repair_puzzle()
				else:
					_do_factory_work()
			else:
				_show_dialogue(target_name, "这里暂时没有安排新的工作。")
		"bed":
			_rest_for_hour()
		"stove":
			_cook_wotou()
		"storage":
			_show_bag()
		"fishing":
			if current_location == "riverside":
				_show_fishing_menu(target_name)
			else:
				_show_dialogue(target_name, "这里暂时没有合适的水面可以下竿。")
		"counter":
			_show_dialogue(target_name, "售票员正在窗口后整理车票。")
		"activity":
			if target_id == "courtyard" and current_location == "home":
				_show_garden_menu()
			else:
				_show_dialogue(target_name, "石桌旁很清静，街坊们常在这里歇脚聊天。")
		_:
			_show_dialogue(target_name, "%s就在眼前。你停下来看看周围，记住了这个地方。" % target_name)

func _show_fishing_menu(point_name: String) -> void:
	var skill_names := ["新手", "熟手", "老练", "行家"]
	var skill_label: String = skill_names[clampi(fishing_skill, 0, skill_names.size() - 1)]
	_show_dialogue(point_name, "清河水面泛着细碎的光。钓鱼熟练度：%s（已钓获%d条）。抛竿会消耗3点体力和15分钟。" % [skill_label, fish_caught_total])
	_add_garden_action("抛竿试试", _cast_fishing_line.bind(point_name))

func _cast_fishing_line(point_name: String) -> void:
	if current_location != "riverside":
		return
	if energy < 3:
		_show_dialogue(point_name, "胳膊有些发酸，先歇一歇再钓吧。")
		return
	energy -= 3
	var result: Dictionary = fishing_system.resolve_cast(_season_key(), minutes, weather, fishing_skill, randf(), randf())
	_advance_time(15)
	if bool(result.get("ok", false)):
		var fish_name := str(result.get("name", "河鱼"))
		bag[fish_name] = int(bag.get(fish_name, 0)) + 1
		fish_caught_total += 1
		fishing_skill = mini(3, int(floor(float(fish_caught_total) / 3.0)))
		var memory := "在清河钓到%s" % fish_name
		if not memories.has(memory):
			memories.append(memory)
	_update_hud()
	_save_game()
	_show_dialogue(point_name, str(result.get("message", "水面静悄悄的。")))
	_add_garden_action("再钓一次", _cast_fishing_line.bind(point_name))
func _enter_department_store() -> void:
	_show_dialogue("百货商店", "你推开玻璃门走进百货商店。柜台里摆着肥皂、火柴、搪瓷缸和暖水瓶，售货员招呼你慢慢挑。")
	for item_name in DEPARTMENT_GOODS:
		var price := float(DEPARTMENT_GOODS[item_name])
		var buy_button := Button.new()
		buy_button.text = "买%s（%.2f元）" % [item_name, price]
		buy_button.pressed.connect(_buy_department_good.bind(str(item_name)))
		dialogue_actions.add_child(buy_button)

func _buy_department_good(item_name: String) -> void:
	if not DEPARTMENT_GOODS.has(item_name):
		return
	var price := float(DEPARTMENT_GOODS[item_name])
	if cash < price:
		_show_dialogue("百货商店", "钱不够，先把需要的东西记下来，下回再买。")
		return
	cash = snappedf(cash - price, 0.01)
	bag[item_name] = int(bag.get(item_name, 0)) + 1
	var memory := "在百货商店买了%s" % item_name
	if not memories.has(memory):
		memories.append(memory)
	_update_hud()
	_enter_department_store()

func _building_entry_near_player() -> String:
	if world_map_renderer == null:
		return ""
	var target: Dictionary = world_map_renderer.interactable_near(player.position, 88.0)
	return str(target.get("target", "")) if str(target.get("kind", "")) == "door" else ""

func _find_nearest_visible_npc() -> Dictionary:
	var nearest: Dictionary = {}
	var best := 105.0
	for item in npc_data:
		var body: CharacterBody2D = item.node
		if not body.visible:
			continue
		var distance := player.position.distance_to(body.position)
		if distance < best and _is_facing_target(body.position) and _has_clear_line_of_sight(body.position):
			best = distance
			nearest = item
	return nearest

func _talk_to_npc(nearest: Dictionary) -> void:
	var body: CharacterBody2D = nearest.node
	var npc_key := _npc_key(body.name)
	var first_meeting := not met_npcs.has(npc_key)
	var relation: Dictionary = relationships.get(npc_key, {"familiarity":0,"trust":0,"closeness":0,"respect":0,"last_talk_day":0,"last_gift_day":0})
	if first_meeting:
		met_npcs.append(npc_key)
		relation["familiarity"] = mini(100, int(relation.familiarity) + 8)
		relation["trust"] = mini(100, int(relation.trust) + 2)
		relation["last_talk_day"] = day
		var event_name := "初次认识：" + body.name
		if not memories.has(event_name):
			memories.append(event_name)
	elif int(relation.last_talk_day) != day:
		relation["familiarity"] = mini(100, int(relation.familiarity) + 2)
		relation["closeness"] = mini(100, int(relation.get("closeness", 0)) + 2)
		relation["last_talk_day"] = day
	relationships[npc_key] = relation
	var story_event_text := _run_npc_story_event(npc_key)
	_record_quest_progress("talk", npc_key, 1)
	_refresh_story_stage()
	var text := _npc_dialogue(body.name, first_meeting)
	if not story_event_text.is_empty():
		text += "\n\n" + story_event_text
	var relationship_event := _check_relationship_milestone(npc_key)
	if not relationship_event.is_empty():
		text += "\n\n" + relationship_event
	text += "\n（这会儿正在%s。）" % str(nearest.get("activity", "街上走走"))
	_show_dialogue(body.name, text)
	_add_neighbor_gift_action(npc_key, body.name)
	if npc_key == "laoliu" and str(nearest.get("activity", "")) == "集市摆摊":
		_add_market_work_action()
		_add_ring_toss_action()
	if npc_key == "zhao" and current_location == "factory":
		_add_factory_work_action()
		_add_repair_puzzle_action()
	_save_game()
	_update_hud()

func _add_neighbor_gift_action(npc_key: String, npc_name: String) -> void:
	var relation: Dictionary = relationships.get(npc_key, {})
	if int(relation.get("last_gift_day", 0)) == day:
		return
	for item_name in ["窝头", "白菜", "玉米面", "鸡蛋", "土豆"]:
		if int(bag.get(item_name, 0)) <= 0:
			continue
		var gift_button := Button.new()
		gift_button.text = "送一个" + item_name
		gift_button.custom_minimum_size = Vector2(140, 38)
		gift_button.pressed.connect(_give_item_to_neighbor.bind(npc_key, npc_name, item_name))
		dialogue_actions.add_child(gift_button)

func _add_ring_toss_action() -> void:
	if ring_toss_day == day:
		return
	var game_button := Button.new()
	game_button.text = "玩套圈"
	game_button.custom_minimum_size = Vector2(120, 38)
	game_button.pressed.connect(_start_ring_toss)
	dialogue_actions.add_child(game_button)

func _start_ring_toss() -> void:
	if ring_toss_day == day:
		return
	ring_round = 0
	ring_score = 0
	_prepare_ring_toss_round("规则：一共三投。力度越接近目标所需力度，越容易套中；每投结束都会告诉你结果。")

func _prepare_ring_toss_round(previous_result: String = "") -> void:
	var targets := ["近处的红圈", "中间的蓝圈", "远处的木圈"]
	var wind := ["风很轻", "侧风稍稍往右", "迎风有些吃力"]
	var message := "第%d投：%s。%s\n拖动下方力度条，再按「投掷」。" % [ring_round + 1, targets[ring_round], wind[ring_round]]
	if not previous_result.is_empty():
		message = previous_result + "\n" + message
	_show_dialogue("集市套圈", message)
	var power_label := Label.new()
	power_label.text = "力度"
	power_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dialogue_actions.add_child(power_label)
	var power_slider := HSlider.new()
	power_slider.min_value = 0
	power_slider.max_value = 100
	power_slider.step = 1
	power_slider.value = 50
	power_slider.custom_minimum_size = Vector2(220, 34)
	dialogue_actions.add_child(power_slider)
	var throw_button := Button.new()
	throw_button.text = "投掷"
	throw_button.custom_minimum_size = Vector2(100, 38)
	throw_button.pressed.connect(func() -> void: _throw_ring(float(power_slider.value)))
	dialogue_actions.add_child(throw_button)

func _throw_ring(power: float) -> void:
	if ring_round < 0 or ring_round >= RING_TARGETS.size():
		return
	var required_power := float(RING_TARGETS[ring_round] + RING_WIND[ring_round])
	var difference := absf(power - required_power)
	var points := 0
	var result := "这一圈没套中，差了一点。"
	if difference <= 6.0:
		points = 2
		result = "漂亮！正好套中圈心，得2分。"
	elif difference <= 14.0:
		points = 1
		result = "擦着圈边套中了，得1分。"
	ring_score += points
	ring_round += 1
	if ring_round >= RING_TARGETS.size():
		_finish_ring_toss()
	else:
		_prepare_ring_toss_round(result)

func _finish_ring_toss() -> void:
	ring_toss_day = day
	var reward := 1.00 if ring_score >= 5 else (0.30 if ring_score >= 3 else 0.0)
	cash = snappedf(cash + reward, 0.01)
	var memory_text := "在集市玩套圈，三投得%d分" % ring_score
	if not memories.has(memory_text):
		memories.append(memory_text)
	var reward_text := "赢得%.2f元。" % reward if reward > 0.0 else "这回没赢到奖钱，下次再来练练。"
	_show_dialogue("集市套圈", "三投结束，得分：%d/6。%s%s今天已经玩过一轮了。" % [ring_score, reward_text, "街坊们给你鼓了鼓掌。" if ring_score >= 5 else ""])
	_update_hud()

func _add_market_work_action() -> void:
	if daily_work_day == day:
		return
	var work_button := Button.new()
	work_button.text = "帮刘大爷搬货（挣1.20元）"
	work_button.custom_minimum_size = Vector2(190, 38)
	work_button.pressed.connect(_do_market_work)
	dialogue_actions.add_child(work_button)

func _do_market_work() -> void:
	if daily_work_day == day:
		return
	if energy < 12:
		_show_dialogue("刘大爷", "看你累得够呛，先歇歇吧。身体要紧。")
		return
	energy -= 12
	cash = snappedf(cash + 1.20, 0.01)
	daily_work_day = day
	if not memories.has("帮刘大爷搬货，挣了1.20元"):
		memories.append("帮刘大爷搬货，挣了1.20元")
	_show_dialogue("刘大爷", "辛苦你了！这点工钱拿着，干活也得记得歇口气。")
	_update_hud()

func _give_item_to_neighbor(npc_key: String, npc_name: String, item_name: String) -> void:
	if int(bag.get(item_name, 0)) <= 0:
		return
	var relation: Dictionary = relationships.get(npc_key, {"familiarity":0,"trust":0,"closeness":0,"respect":0,"last_talk_day":day,"last_gift_day":0})
	if int(relation.get("last_gift_day", 0)) == day:
		return
	bag[item_name] = int(bag[item_name]) - 1
	var gift_profile: Dictionary = NPC_CATALOG.gift_profile_for_id(npc_key)
	var is_favorite := str(gift_profile.get("favorite_item", "")) == item_name
	var familiarity_gain := 3 if is_favorite else 1
	var trust_gain := 3 if is_favorite else 1
	var closeness_gain := 4 if is_favorite else 1
	var respect_gain := 1 if is_favorite else 0
	relation["familiarity"] = mini(100, int(relation.get("familiarity", 0)) + familiarity_gain)
	relation["trust"] = mini(100, int(relation.get("trust", 0)) + trust_gain)
	relation["closeness"] = mini(100, int(relation.get("closeness", 0)) + closeness_gain)
	relation["respect"] = mini(100, int(relation.get("respect", 0)) + respect_gain)
	relation["last_gift_day"] = day
	relationships[npc_key] = relation
	var memory_text := "给%s送了一个%s" % [npc_name, item_name]
	if not memories.has(memory_text):
		memories.append(memory_text)
	var response := "你把%s递过去，对方接在手里，笑着说：这份心意我记下了。" % item_name
	if is_favorite:
		var story_memory := str(gift_profile.get("memory", ""))
		if not story_memory.is_empty() and not memories.has(story_memory):
			memories.append(story_memory)
			response = str(gift_profile.get("response", "你送的正合对方心意。"))
		else:
			response = "你送的正合对方心意。%s高兴地收下了%s，还特意向你道了谢。" % [npc_name, item_name]
	var relationship_event := _check_relationship_milestone(npc_key)
	if not relationship_event.is_empty():
		response += "\n\n" + relationship_event
	_show_dialogue(npc_name, response)
	_save_game()
	_update_hud()

func _check_relationship_milestone(npc_key: String) -> String:
	var relation: Dictionary = relationships.get(npc_key, {})
	var unlocked: Dictionary = {}
	for memory in memories:
		var memory_key := str(memory)
		if memory_key.begins_with("关系片段:" + npc_key + ":"):
			unlocked[memory_key] = true
	var result: Dictionary = relationship_system.check(npc_key, int(relation.get("closeness", 0)), unlocked.keys())
	var event_texts: Array = result.get("event_texts", [])
	var event_keys: Array = result.get("event_keys", [])
	var event_rewards: Array = result.get("event_rewards", [])
	for index in range(event_keys.size()):
		memories.append(str(event_keys[index]))
		memories.append(str(event_texts[index]))
		var reward_item := str(event_rewards[index]) if index < event_rewards.size() else ""
		if not reward_item.is_empty():
			bag[reward_item] = int(bag.get(reward_item, 0)) + 1
			var resident_name := str(NPC_CATALOG.character_for_id(npc_key).get("display_name", npc_key))
			memories.append("珍藏了%s送来的%s" % [resident_name, reward_item])
	return str(event_texts.back()) if not event_texts.is_empty() else ""

func _npc_key(npc_name: String) -> String:
	match npc_name:
		"王大爷":
			return "wang"
		"方婶":
			return "fang"
		"小明":
			return "xiaoming"
		"刘大爷":
			return "laoliu"
		"小女孩":
			return "girl"
		"邮递员":
			return "postman"
		"赵师傅":
			return "zhao"
	return "unknown"

func _npc_dialogue(npc_name: String, first_meeting: bool) -> String:
	if first_meeting:
		match npc_name:
			"王大爷":
				return "我姓王，院里人都叫我王大爷。年轻时在厂里干活，退休后就爱摆弄这副棋。以后得空，过来坐坐。"
			"方婶":
				return "刚搬来吧？我是方婶。街坊邻里住得近，有什么缺的少的，别客气。"
			"小明":
				return "你好！我叫小明。等我放学了，带你去街口看看，那边可热闹了！"
			"刘大爷":
				return "同志，来赶集啊？我这摊子天天在这儿，有需要就过来瞧瞧。"
			"小女孩":
				return "叔叔好！我刚从学校回来，正等妈妈买完东西。"
			"邮递员":
				return "今天的信件都送到了。街坊之间有话，写封信也挺好。"
			"赵师傅":
				return "我姓赵，在厂里干了大半辈子。机器出了毛病，先别急着拆，听听声音、看看症状，做事得有章法。"
	match npc_name:
		"王大爷":
			return "今天这盘棋还没下完呢。棋啊，急不得，落子前得多想一步。"
		"方婶":
			return "家里锅里还热着饭。街坊之间互相照应，日子才过得有滋味。"
		"小明":
			return "我今天在学校学了新东西，等有空讲给你听！"
		"刘大爷":
			return "今天集上人多，白菜和土豆都新鲜。买东西先看看成色，不用着急。"
		"小女孩":
			return "我今天在学校学了新歌，回家要唱给妈妈听。"
		"邮递员":
			return "路上风大，信都给收好了。你也慢点走。"
		"赵师傅":
			return "工具用完放回原位，零件按型号分开。看着是小事，真要找起来，差一点都耽误工夫。"
	return "今儿天气不错，慢慢逛。"

func _is_facing_target(target: Vector2) -> bool:
	var direction := target - player.position
	if direction.length() < 24.0:
		return true
	var facing_vector := Vector2.DOWN
	match str(player.get("facing")):
		"up":
			facing_vector = Vector2.UP
		"left":
			facing_vector = Vector2.LEFT
		"right":
			facing_vector = Vector2.RIGHT
	return direction.normalized().dot(facing_vector) > 0.2

func _has_clear_line_of_sight(target: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(player.position + Vector2(0, -12), target + Vector2(0, -12))
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _update_interaction_hint() -> void:
	if interaction_hint == null:
		return
	if dialogue_panel != null and dialogue_panel.visible:
		interaction_hint.text = ""
		return
	if world_map_renderer != null:
		var map_target: Dictionary = world_map_renderer.interactable_near(player.position, 88.0)
		if not map_target.is_empty():
			interaction_hint.text = "靠近%s · 点击互动" % str(map_target.get("name", "目标"))
			return
	if current_location != "street":
		var nearby_name := ""
		var nearby_activity := ""
		var nearby_distance := 105.0
		for item in npc_data:
			var body: CharacterBody2D = item.node
			if not body.visible:
				continue
			var distance := player.position.distance_to(body.position)
			if distance < nearby_distance:
				nearby_distance = distance
				nearby_name = body.name
				nearby_activity = str(item.get("activity", ""))
		if not nearby_name.is_empty():
			interaction_hint.text = "靠近 %s · %s · 点击「对话」" % [nearby_name, nearby_activity]
		else:
			interaction_hint.text = "已到达%s，点击「对话」进行地点互动，或打开「地点」返回老街" % str(LOCATION_DATA[current_location].name)
		return
	if player.position.distance_to(Vector2(660, 390)) < 125.0:
		interaction_hint.text = "转向供销社再购买" if not _is_facing_target(Vector2(660, 390)) else "靠近供销社  ·  点击互动图标购买日用品"
		return
	if player.position.distance_to(Vector2(1180, 390)) < 125.0:
		interaction_hint.text = "靠近百货商店  ·  点击互动图标进入"
		return
	var building_target := _building_entry_near_player()
	if not building_target.is_empty():
		interaction_hint.text = "靠近%s入口  ·  点击互动图标进入" % str(LOCATION_DATA[building_target].name)
		return
	var nearest_name := ""
	var nearest_distance := 105.0
	for item in npc_data:
		var body: CharacterBody2D = item.node
		if not body.visible:
			continue
		var distance := player.position.distance_to(body.position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_name = body.name
	if nearest_name.is_empty():
		interaction_hint.text = "在街巷中走走，靠近街坊后可以交谈"
	elif not _is_facing_target(_nearest_npc_position(nearest_name)):
		interaction_hint.text = "转向 " + nearest_name + " 再交谈"
	elif not _has_clear_line_of_sight(_nearest_npc_position(nearest_name)):
		interaction_hint.text = "前面有东西挡着，换个位置试试"
	else:
		interaction_hint.text = "靠近 " + nearest_name + "  ·  点击「对话」"

func _nearest_npc_position(npc_name: String) -> Vector2:
	for item in npc_data:
		var body: CharacterBody2D = item.node
		if body.name == npc_name:
			return body.position
	return player.position

func _buy_from_supply_coop() -> void:
	_show_dialogue("供销社售货员", "同志，想买点什么？白菜、玉米面、鸡蛋、土豆和窝头今天都有货。")
	_add_shop_action("白菜", 0.20)
	_add_shop_action("玉米面", 0.35)
	_add_shop_action("鸡蛋", 0.50)
	_add_shop_action("土豆", 0.15)
	_add_shop_action("窝头", 0.10)
	_add_shop_action("白菜种子", 0.12)
	_add_shop_action("土豆种", 0.15)
	_add_shop_action("葱种", 0.08)

func _add_shop_action(item_name: String, price: float) -> void:
	if int(shop_stock.get(item_name, 0)) <= 0:
		return
	var button := Button.new()
	button.text = "%s  %.2f元" % [item_name, price]
	button.custom_minimum_size = Vector2(112, 38)
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(func() -> void: _purchase_shop_item(item_name, price))
	dialogue_actions.add_child(button)

func _purchase_shop_item(item_name: String, price: float) -> void:
	if cash + 0.0001 < price:
		_show_dialogue("供销社售货员", "同志，钱不够了。先买些便宜的，或者改天再来。")
		return
	if int(shop_stock.get(item_name, 0)) <= 0:
		_show_dialogue("供销社售货员", "这个今天卖完了，明天再来看看吧。")
		return
	cash = snappedf(cash - price, 0.01)
	shop_stock[item_name] = int(shop_stock[item_name]) - 1
	bag[item_name] = int(bag.get(item_name, 0)) + 1
	_record_quest_progress("purchase", item_name, 1)
	if not first_shop_purchase_done:
		first_shop_purchase_done = true
		memories.append("第一次到供销社买东西")
	_refresh_story_stage()
	_show_shop("买到了%s，一共%.2f元。还想看看别的吗？" % [item_name, price])
	_update_hud()

func _show_shop(message: String) -> void:
	_show_dialogue("供销社售货员", message)
	_add_shop_action("白菜", 0.20)
	_add_shop_action("玉米面", 0.35)
	_add_shop_action("鸡蛋", 0.50)
	_add_shop_action("土豆", 0.15)
	_add_shop_action("窝头", 0.10)
	_add_shop_action("白菜种子", 0.12)
	_add_shop_action("土豆种", 0.15)
	_add_shop_action("葱种", 0.08)

func _advance_time(minutes_to_add: int) -> void:
	var clock_result: Dictionary = WORLD_CLOCK.advance(minutes, minutes_to_add)
	minutes = int(clock_result.minutes)
	var elapsed_days := int(clock_result.days_elapsed)
	for _day_index in range(elapsed_days):
		var day_snapshot := WORLD_DAY_CYCLE.advance_day({
			"year": calendar_year,
			"month": calendar_month,
			"date_day": calendar_day,
			"absolute_day": day,
			"health": health,
			"energy": energy,
			"shop_stock": shop_stock
		})
		day = int(day_snapshot.absolute_day)
		calendar_year = int(day_snapshot.year)
		calendar_month = int(day_snapshot.month)
		calendar_day = int(day_snapshot.date_day)
		health = int(day_snapshot.health)
		energy = int(day_snapshot.energy)
		shop_stock = day_snapshot.shop_stock
		_update_weather()
		for plot in farm_plots:
			farming_system.advance_day(plot, day, weather)
		var morning_memory := "第%d天的清河清晨" % day
		if not memories.has(morning_memory):
			memories.append(morning_memory)

func _season_name() -> String:
	return CALENDAR_RULES.season_name(calendar_month)

func _rest_for_hour() -> void:
	_advance_time(60)
	energy = mini(100, energy + 30)
	health = mini(100, health + 2)
	var rest_memory := "在街边歇了一会儿（第%d天）" % day
	if not memories.has(rest_memory):
		memories.append(rest_memory)
	_refresh_npc_schedules()
	_update_hud()
	_show_dialogue("歇脚", "你找了个背风的地方坐下，听着街坊的闲谈歇了一小时。体力恢复了一些。")

func _show_travel_menu() -> void:
	if dialogue_panel.visible:
		dialogue_panel.visible = false
	if map_panel != null and is_instance_valid(map_panel):
		map_panel.queue_free()
	map_panel = Control.new()
	map_panel.name = "QingheRouteMap"
	map_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	map_panel.theme = cjk_ui_theme
	hud.add_child(map_panel)
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.03, 0.025, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_panel.add_child(shade)
	var board := PanelContainer.new()
	board.position = Vector2(150, 48)
	board.size = Vector2(960, 590)
	_style_panel(board)
	map_panel.add_child(board)
	var canvas := Control.new()
	canvas.custom_minimum_size = Vector2(930, 560)
	board.add_child(canvas)
	var title := Label.new()
	title.text = "清 河 · 街 巷 路 线 图"
	title.position = Vector2(28, 12)
	title.size = Vector2(650, 44)
	title.add_theme_font_size_override("font_size", 28)
	canvas.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "选择区域可快速前往；也可以直接沿着地图出口步行进入相邻区域。"
	subtitle.position = Vector2(28, 52)
	subtitle.size = Vector2(850, 30)
	subtitle.add_theme_font_size_override("font_size", 16)
	canvas.add_child(subtitle)
	_add_map_road(canvas, Vector2(465, 280), Vector2(175, 280))
	_add_map_road(canvas, Vector2(465, 280), Vector2(755, 280))
	_add_map_road(canvas, Vector2(465, 280), Vector2(465, 135))
	_add_map_road(canvas, Vector2(465, 280), Vector2(465, 425))
	var places := [
		{"key":"home","name":"居民大院","icon":"▣","pos":Vector2(135,235)},
		{"key":"street","name":"清河老街","icon":"◎","pos":Vector2(425,235)},
		{"key":"market","name":"清河集市","icon":"▧","pos":Vector2(715,235)},
		{"key":"school","name":"清河小学","icon":"★","pos":Vector2(135,90)},
		{"key":"factory","name":"红星机械厂","icon":"⚙","pos":Vector2(715,90)},
		{"key":"riverside","name":"清河河岸","icon":"≈","pos":Vector2(135,380)},
		{"key":"station","name":"清河火车站","icon":"▤","pos":Vector2(715,380)}
	]
	for place in places:
		var key := str(place.key)
		var marker := Button.new()
		marker.text = str(place.icon)
		marker.position = place.pos
		marker.size = Vector2(82, 82)
		marker.add_theme_font_size_override("font_size", 38)
		marker.tooltip_text = str(place.name)
		marker.disabled = key == current_location
		marker.pressed.connect(_travel_to_location.bind(key))
		canvas.add_child(marker)
		var place_label := Label.new()
		place_label.text = str(place.name) + ("（当前）" if key == current_location else "")
		place_label.position = place.pos + Vector2(-28, 84)
		place_label.size = Vector2(140, 28)
		place_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place_label.add_theme_font_size_override("font_size", 16)
		canvas.add_child(place_label)
	var close := Button.new()
	close.text = "×"
	close.tooltip_text = "关闭地图"
	close.position = Vector2(850, 12)
	close.size = Vector2(54, 48)
	close.add_theme_font_size_override("font_size", 32)
	close.pressed.connect(func() -> void:
		map_panel.queue_free()
		map_panel = null
	)
	canvas.add_child(close)

func _add_map_road(parent: Control, start: Vector2, finish: Vector2) -> void:
	var road := ColorRect.new()
	var delta := finish - start
	road.color = Color("#9a896d")
	road.size = Vector2(delta.length(), 12)
	road.position = start + Vector2(0, -6)
	road.rotation = delta.angle()
	road.pivot_offset = Vector2(0, 6)
	parent.add_child(road)

func _travel_to_location(location_key: String) -> void:
	if not LOCATION_DATA.has(location_key) or location_key == current_location:
		return
	if map_panel != null and is_instance_valid(map_panel):
		map_panel.queue_free()
		map_panel = null
	route_destination = location_key
	var destination: Dictionary = LOCATION_DATA[location_key]
	_change_location_at_edge(location_key, destination.spawn)

func _update_dialogue_action_icons() -> void:
	if dialogue_actions == null or not dialogue_panel.visible:
		return
	for child in dialogue_actions.get_children():
		if not child is Button or child.has_meta("iconized"):
			continue
		var button := child as Button
		var original := button.text
		button.tooltip_text = original
		button.text = _action_icon_for_text(original)
		button.add_theme_font_size_override("font_size", 26)
		button.custom_minimum_size = Vector2(54, 48)
		button.set_meta("iconized", true)

func _action_icon_for_text(caption: String) -> String:
	# Compact pictograms keep every action button text-free; the original label remains in its tooltip.
	if caption.contains("买") or caption.contains("购买"):
		return "▤"
	if caption.contains("吃"):
		return "♨"
	if caption.contains("送"):
		return "♡"
	if caption.contains("卖"):
		return "⇧"
	if caption.contains("休息") or caption.contains("歇"):
		return "◷"
	if caption.contains("套圈") or caption.contains("投掷"):
		return "◎"
	if caption.contains("修") or caption.contains("工具") or caption.contains("零件"):
		return "⚒"
	if caption.contains("蒸") or caption.contains("炖") or caption.contains("做") or caption.contains("烹饪"):
		return "♨"
	if caption.contains("棋") or caption.contains("下棋"):
		return "♟"
	if caption.contains("拼图") or caption.contains("解密"):
		return "▦"
	if caption.contains("公告") or caption.contains("查看"):
		return "⌕"
	if caption.contains("关闭") or caption.contains("返回"):
		return "×"
	if caption.contains("搬货") or caption.contains("工作"):
		return "⚒"
	return "✦"

func _interact_location() -> void:
	match current_location:
		"home":
			_show_dialogue("居民大院", "院子里安静下来。你可以照料后院菜畦、在灶台做饭，也可以在背风处歇一会儿。")
			var garden_action := Button.new()
			garden_action.text = "照料后院菜畦"
			garden_action.pressed.connect(_show_garden_menu)
			dialogue_actions.add_child(garden_action)
			var rest_action := Button.new()
			rest_action.text = "在院子里歇一小时"
			rest_action.custom_minimum_size = Vector2(180, 38)
			rest_action.pressed.connect(_rest_for_hour)
			dialogue_actions.add_child(rest_action)
			if int(bag.get("玉米面", 0)) > 0:
				_add_cooking_action("wotou", "蒸一笼窝头（1份玉米面）")
			if int(bag.get("玉米面", 0)) > 0 and int(bag.get("鸡蛋", 0)) > 0:
				_add_cooking_action("egg_pancake", "做鸡蛋饼（玉米面+鸡蛋）")
			if int(bag.get("白菜", 0)) > 0 and int(bag.get("土豆", 0)) > 0:
				_add_cooking_action("cabbage_stew", "炖白菜土豆（白菜+土豆）")
		"school":
			_show_dialogue("清河小学公告栏", "春季劳动课安排已经贴出来了：周五下午打扫操场，记得带上自己的小扫帚。")
			var notice_memory := "看了清河小学的春季公告"
			if not memories.has(notice_memory):
				memories.append(notice_memory)
		"market":
			_buy_from_supply_coop()
			_add_market_sell_actions()
		"factory":
			_show_dialogue("红星机械厂门卫", "车间今天需要人手整理工具和零件。做完这班活儿，能领两块钱工钱。")
			_add_factory_work_action()
		_:
			_show_dialogue("街巷", "这里暂时没有可以互动的地点。")

func _season_key() -> String:
	if calendar_month in [3, 4, 5]:
		return "spring"
	if calendar_month in [6, 7, 8]:
		return "summer"
	if calendar_month in [9, 10, 11]:
		return "autumn"
	return "winter"

func _show_garden_menu() -> void:
	var lines: PackedStringArray = ["后院有四块菜畦。春风吹过院墙，土腥气里带着一点潮湿。"]
	for plot in farm_plots:
		var crop_id := str(plot.get("crop_id", ""))
		if crop_id.is_empty():
			lines.append("%s：空地" % str(plot.plot_id))
		else:
			var crop: Dictionary = farming_system.crops.get(crop_id, {})
			var percent := int(round(farming_system.progress(plot) * 100.0))
			var state := "已成熟" if bool(plot.get("ready", false)) else "生长中 %d%%" % percent
			lines.append("%s：%s（%s）" % [str(plot.plot_id), str(crop.get("name", crop_id)), state])
	if world_map_renderer != null and current_location == "home":
		world_map_renderer.set_farm_plots(farm_plots)
	_show_dialogue("后院菜畦", "\n".join(lines))
	for plot in farm_plots:
		var plot_id := str(plot.plot_id)
		if str(plot.get("crop_id", "")).is_empty():
			if int(bag.get("白菜种子", 0)) > 0:
				_add_garden_action("%s 播种白菜" % plot_id, _garden_plant.bind(plot_id, "cabbage"))
			if int(bag.get("土豆种", 0)) > 0:
				_add_garden_action("%s 播种土豆" % plot_id, _garden_plant.bind(plot_id, "potato"))
			if int(bag.get("葱种", 0)) > 0:
				_add_garden_action("%s 播种葱" % plot_id, _garden_plant.bind(plot_id, "green_onion"))
		elif bool(plot.get("ready", false)):
			_add_garden_action("%s 收获" % plot_id, _garden_harvest.bind(plot_id))
		else:
			_add_garden_action("%s 浇水" % plot_id, _garden_water.bind(plot_id))
	var close_button := Button.new()
	close_button.text = "收起"
	close_button.pressed.connect(func() -> void: dialogue_panel.visible = false)
	dialogue_actions.add_child(close_button)

func _add_garden_action(caption: String, callback: Callable) -> void:
	var action := Button.new()
	action.text = caption
	action.custom_minimum_size = Vector2(150, 38)
	action.pressed.connect(callback)
	dialogue_actions.add_child(action)

func _find_farm_plot(plot_id: String) -> Dictionary:
	for plot in farm_plots:
		if str(plot.get("plot_id", "")) == plot_id:
			return plot
	return {}

func _garden_plant(plot_id: String, crop_id: String) -> void:
	var plot := _find_farm_plot(plot_id)
	if plot.is_empty():
		return
	var crop: Dictionary = farming_system.crops.get(crop_id, {})
	var seed_name := str(crop.get("seed_name", ""))
	if int(bag.get(seed_name, 0)) <= 0:
		_show_garden_menu()
		return
	if energy < 2:
		_show_dialogue("后院菜畦", "今天有些累了，歇一会儿再翻土播种吧。")
		return
	var result: Dictionary = farming_system.plant(plot, crop_id, day, _season_key())
	if bool(result.get("ok", false)):
		bag[seed_name] = int(bag[seed_name]) - 1
		energy -= 2
		_advance_time(10)
		memories.append("在后院种下了%s" % str(crop.get("name", "种子")))
		_save_game()
		_update_hud()
	if world_map_renderer != null and current_location == "home":
		world_map_renderer.set_farm_plots(farm_plots)
	_show_dialogue("后院菜畦", str(result.get("message", "")))
	_show_garden_menu()

func _garden_water(plot_id: String) -> void:
	var plot := _find_farm_plot(plot_id)
	if plot.is_empty():
		return
	if energy < 1:
		_show_dialogue("后院菜畦", "提水桶也需要力气，先歇一歇吧。")
		return
	var result: Dictionary = farming_system.water(plot, day)
	if bool(result.get("ok", false)):
		energy -= 1
		_advance_time(5)
		_save_game()
		_update_hud()
	if world_map_renderer != null and current_location == "home":
		world_map_renderer.set_farm_plots(farm_plots)
	_show_dialogue("后院菜畦", str(result.get("message", "")))
	_show_garden_menu()

func _garden_harvest(plot_id: String) -> void:
	var plot := _find_farm_plot(plot_id)
	if plot.is_empty():
		return
	var result: Dictionary = farming_system.harvest(plot)
	if bool(result.get("ok", false)):
		var reward: Dictionary = result.reward
		var item_name := str(reward.get("item", ""))
		bag[item_name] = int(bag.get(item_name, 0)) + int(reward.get("count", 0))
		memories.append("从后院收获了%s" % item_name)
		_save_game()
		_update_hud()
	if world_map_renderer != null and current_location == "home":
		world_map_renderer.set_farm_plots(farm_plots)
	_show_dialogue("后院菜畦", str(result.get("message", "")))
	_show_garden_menu()

func _add_market_sell_actions() -> void:
	for item_name in MARKET_SELL_PRICES.keys():
		if int(bag.get(item_name, 0)) <= 0:
			continue
		var price := float(MARKET_SELL_PRICES[item_name])
		var sell_button := Button.new()
		sell_button.text = "卖出一份%s（%.2f元）" % [str(item_name), price]
		sell_button.custom_minimum_size = Vector2(190, 38)
		sell_button.pressed.connect(_sell_market_item.bind(str(item_name)))
		dialogue_actions.add_child(sell_button)

func _sell_market_item(item_name: String) -> void:
	if current_location != "market" or int(bag.get(item_name, 0)) <= 0:
		return
	var price := float(MARKET_SELL_PRICES.get(item_name, 0.0))
	if price <= 0.0:
		return
	bag[item_name] = int(bag[item_name]) - 1
	cash = snappedf(cash + price, 0.01)
	_advance_time(5)
	var memory := "在集市卖出了一份%s" % item_name
	if not memories.has(memory):
		memories.append(memory)
	_update_hud()
	_show_dialogue("刘大爷的摊位", "刘大爷称好东西，递给你零钱：这份%s收下了，往后有好东西还拿来。" % item_name)

func _add_cooking_action(recipe_key: String, button_text: String) -> void:
	var cook_button := Button.new()
	cook_button.text = button_text
	cook_button.custom_minimum_size = Vector2(220, 38)
	cook_button.pressed.connect(_cook_recipe.bind(recipe_key))
	dialogue_actions.add_child(cook_button)

func _cook_wotou() -> void:
	_cook_recipe("wotou")

func _cook_recipe(recipe_key: String) -> void:
	var recipe: Dictionary = COOKING_RECIPES.get(recipe_key, {})
	if recipe.is_empty():
		return
	var ingredients: Dictionary = recipe.ingredients
	for ingredient in ingredients:
		var required := int(ingredients[ingredient])
		if int(bag.get(ingredient, 0)) < required:
			_show_dialogue("灶台", "还缺%s，先去供销社买一些吧。" % str(ingredient))
			return
	var energy_cost := int(recipe.energy_cost)
	if energy < energy_cost:
		_show_dialogue("灶台", "今天有些累了，先歇一会儿再忙活吧。")
		return
	for ingredient in ingredients:
		bag[ingredient] = int(bag[ingredient]) - int(ingredients[ingredient])
	var output := str(recipe.output)
	bag[output] = int(bag.get(output, 0)) + int(recipe.count)
	energy -= energy_cost
	_advance_time(5)
	var memory := str(recipe.memory) % [day]
	if not memories.has(memory):
		memories.append(memory)
	_show_dialogue("灶台", str(recipe.result))
	_update_hud()

func _add_factory_work_action() -> void:
	if factory_work_day == day:
		return
	var work_button := Button.new()
	work_button.text = "整理工具（挣2.00元）"
	work_button.custom_minimum_size = Vector2(180, 38)
	work_button.pressed.connect(_do_factory_work)
	dialogue_actions.add_child(work_button)

func _add_repair_puzzle_action() -> void:
	if repair_puzzle_day == day:
		return
	var puzzle_button := Button.new()
	puzzle_button.text = "跟赵师傅学检修"
	puzzle_button.custom_minimum_size = Vector2(180, 38)
	puzzle_button.pressed.connect(_start_repair_puzzle)
	dialogue_actions.add_child(puzzle_button)

func _start_repair_puzzle() -> void:
	if repair_puzzle_day == day:
		return
	if energy < 8:
		_show_dialogue("赵师傅", "检修活儿要集中精神，你先歇口气再来。")
		return
	repair_puzzle_step = 0
	repair_puzzle_active = true
	repair_completed.clear()
	_prepare_repair_puzzle_step("赵师傅说：检修机器有规矩，安全第一。先断电，再拆旧件，最后装新件。顺序不能乱。")

func _prepare_repair_puzzle_step(previous_result: String = "") -> void:
	var instructions := [
		"第一步：先让机器停止运转，确保安全。",
		"第二步：确认断电后，拆下磨损的旧零件。",
		"第三步：核对型号，把新零件装到正确位置。"
	]
	var message := "第%d步\n%s\n请选择你现在要做的操作。" % [repair_puzzle_step + 1, instructions[repair_puzzle_step]]
	if not previous_result.is_empty():
		message = previous_result + "\n" + message
	_show_dialogue("机械检修", message)
	for option in ["先断电", "拆下旧件", "装上新件"]:
		if repair_completed.has(option):
			continue
		var option_button := Button.new()
		option_button.text = option
		option_button.custom_minimum_size = Vector2(140, 38)
		option_button.pressed.connect(_choose_repair_step.bind(option))
		dialogue_actions.add_child(option_button)

func _choose_repair_step(option: String) -> void:
	if not repair_puzzle_active:
		return
	var correct_steps := ["先断电", "拆下旧件", "装上新件"]
	if option != correct_steps[repair_puzzle_step]:
		repair_puzzle_active = false
		_show_dialogue("机械检修", "顺序不对。赵师傅提醒你：先断电，再拆卸，最后装配。别着急，今天还可以重新试一次。")
		return
	repair_completed.append(option)
	repair_puzzle_step += 1
	if repair_puzzle_step >= correct_steps.size():
		_finish_repair_puzzle()
	else:
		_prepare_repair_puzzle_step("这一步做对了，赵师傅点点头。")

func _finish_repair_puzzle() -> void:
	repair_puzzle_active = false
	repair_puzzle_day = day
	cash = snappedf(cash + 1.50, 0.01)
	energy -= 8
	zhao_repair_learned = true
	_refresh_story_stage()
	var puzzle_memory := "跟赵师傅学会了机器检修的基本顺序"
	if not memories.has(puzzle_memory):
		memories.append(puzzle_memory)
	_show_dialogue("赵师傅", "不错，先安全、再拆卸、最后装配。做机器活儿，脑子要清楚，手也要稳。这点工钱你拿着。")
	_update_hud()

func _do_factory_work() -> void:
	if factory_work_day == day:
		return
	if energy < 20:
		_show_dialogue("车间师傅", "先歇一歇，没力气的时候别勉强干活。")
		return
	energy -= 20
	cash = snappedf(cash + 2.00, 0.01)
	factory_work_day = day
	if not memories.has("在红星机械厂帮忙整理工具，挣了2元"):
		memories.append("在红星机械厂帮忙整理工具，挣了2元")
	_show_dialogue("车间师傅", "工具都归置好了，干得不错。这是今天的工钱，拿好。")
	_update_hud()

func _save_and_notify() -> void:
	_save_game()
	_show_dialogue("记事本", "今天的生活已经记下了。下次回来，可以从这里继续。")

func _show_dialogue(speaker: String, text: String) -> void:
	dialogue_text.text = speaker + "\n" + text
	for child in dialogue_actions.get_children():
		dialogue_actions.remove_child(child)
		child.queue_free()
	dialogue_panel.visible = true
	interaction_cooldown = 0.35

func _show_bag() -> void:
	var lines: PackedStringArray = []
	for key in bag.keys():
		lines.append(str(key) + " × " + str(bag[key]))
	_show_dialogue("背包", "\n".join(lines) if not lines.is_empty() else "背包里暂时没有物品。")
	for food_name in FOOD_EFFECTS.keys():
		if int(bag.get(food_name, 0)) <= 0:
			continue
		var eat_button := Button.new()
		eat_button.text = "吃一个%s" % str(food_name)
		eat_button.custom_minimum_size = Vector2(150, 38)
		if str(food_name) == "窝头":
			eat_button.pressed.connect(_eat_wotou)
		else:
			eat_button.pressed.connect(_eat_food.bind(str(food_name)))
		dialogue_actions.add_child(eat_button)

func _eat_wotou() -> void:
	_eat_food("窝头")

func _eat_food(food_name: String) -> void:
	if int(bag.get(food_name, 0)) <= 0:
		_show_bag()
		return
	var effect: Dictionary = FOOD_EFFECTS.get(food_name, {})
	if effect.is_empty():
		return
	bag[food_name] = int(bag[food_name]) - 1
	energy = mini(100, energy + int(effect.get("energy", 0)))
	health = mini(100, health + int(effect.get("health", 0)))
	var memory := str(effect.get("memory", "吃了一份家常饭菜"))
	if not memories.has(memory):
		memories.append(memory)
	_update_hud()
	_show_bag()

func _show_memories() -> void:
	_show_dialogue("记忆册", "\n".join(memories) if not memories.is_empty() else "还没有值得记下的回忆，慢慢来吧。")

func _show_relationships() -> void:
	var names := {"wang":"王大爷", "fang":"方婶", "xiaoming":"小明", "laoliu":"刘大爷", "girl":"小女孩", "postman":"邮递员", "zhao":"赵师傅"}
	var keepsakes := {"wang":"旧棋谱", "fang":"绣花布片", "xiaoming":"小明的画", "laoliu":"老秤砣", "girl":"压花书签", "postman":"旧明信片", "zhao":"赵师傅的钢尺"}
	var lines: PackedStringArray = []
	for key in ["wang", "fang", "xiaoming", "laoliu", "girl", "postman", "zhao"]:
		if not met_npcs.has(key):
			lines.append(str(names[key]) + "：还未相识")
			continue
		var relation: Dictionary = relationships.get(key, {})
		var closeness := int(relation.get("closeness", 0))
		var milestone_text := "已完成两段个人回忆"
		if closeness < 10:
			milestone_text = "下一段回忆：亲近 %d/10" % closeness
		elif closeness < 25:
			milestone_text = "下一段回忆：亲近 %d/25" % closeness
		var keepsake := str(keepsakes.get(key, ""))
		var keepsake_text := "已珍藏" if int(bag.get(keepsake, 0)) > 0 else "尚未收到"
		lines.append("%s：熟悉 %d · 信任 %d · 亲近 %d · 尊重 %d\n  %s\n  纪念物「%s」：%s" % [names[key], int(relation.get("familiarity", 0)), int(relation.get("trust", 0)), closeness, int(relation.get("respect", 0)), milestone_text, keepsake, keepsake_text])
	_show_dialogue("街坊关系", "\n\n".join(lines))

func _update_hud() -> void:
	_update_weather()
	var hour := int(minutes / 60)
	var minute := minutes % 60
	status_label.text = "林建国  18岁 · %s\n♥ %d/100    ⚡ %d/100\n◉ %.2f元" % [str(LOCATION_DATA[current_location].name), health, energy, cash]
	var period := "凌晨" if hour < 6 else ("上午" if hour < 12 else ("下午" if hour < 18 else "晚上"))
	var display_hour := hour % 12
	if display_hour == 0:
		display_hour = 12
	var weekdays := ["星期一", "星期二", "星期三", "星期四", "星期五", "星期六", "星期日"]
	var weekday_name: String = weekdays[(day - 1) % 7]
	clock_label.text = "%d年%d月%d日  %s\n%02d:%02d %s · %s · %s" % [calendar_year, calendar_month, calendar_day, weekday_name, display_hour, minute, period, _season_name(), weather]
	var quest_text := "去供销社买些生活用品"
	match story_stage:
		1:
			quest_text = "和王大爷聊聊这条街"
		2:
			quest_text = "到集市向刘大爷问问近况"
		3:
			quest_text = "去红星机械厂拜访赵师傅"
		4:
			quest_text = "跟赵师傅学会机器检修"
		5:
			quest_text = "第一天的街坊都认识了，继续探索清河"
	quest_label.text = "第一章·回到清河\n" + quest_text
	_update_world_lighting()

func _update_world_lighting() -> void:
	if world_modulate == null:
		return
	var clock_hour := float(minutes) / 60.0
	var daylight := Color(1.0, 1.0, 1.0, 1.0)
	var dawn_night := Color(0.48, 0.54, 0.70, 1.0)
	var evening := Color(0.88, 0.73, 0.62, 1.0)
	if clock_hour < 6.0 or clock_hour >= 21.0:
		world_modulate.color = dawn_night
	elif clock_hour < 8.0:
		world_modulate.color = dawn_night.lerp(daylight, clampf((clock_hour - 6.0) / 2.0, 0.0, 1.0))
	elif clock_hour < 17.0:
		world_modulate.color = daylight
	elif clock_hour < 20.0:
		world_modulate.color = daylight.lerp(evening, clampf((clock_hour - 17.0) / 3.0, 0.0, 1.0))
	else:
		world_modulate.color = evening.lerp(dawn_night, clampf(clock_hour - 20.0, 0.0, 1.0))
	match weather:
		"多云", "阴":
			world_modulate.color = world_modulate.color.darkened(0.07)
		"小雨", "阵雨":
			world_modulate.color = world_modulate.color.darkened(0.12)
		"小雪":
			world_modulate.color = world_modulate.color.darkened(0.05)

func _save_game() -> void:
	if save_read_only:
		return
	_sync_quest_state_from_legacy()
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "schema_version", SAVE_SCHEMA_VERSION)
	cfg.set_value("world", "day", day)
	cfg.set_value("world", "calendar_year", calendar_year)
	cfg.set_value("world", "calendar_month", calendar_month)
	cfg.set_value("world", "calendar_day", calendar_day)
	cfg.set_value("world", "minutes", minutes)
	cfg.set_value("player", "cash", cash)
	cfg.set_value("player", "health", health)
	cfg.set_value("player", "energy", energy)
	cfg.set_value("player", "position", player.position)
	cfg.set_value("player", "bag", bag)
	cfg.set_value("farming", "plots", farming_system.serialize_plots(farm_plots))
	cfg.set_value("player", "fishing_skill", fishing_skill)
	cfg.set_value("player", "fish_caught_total", fish_caught_total)
	cfg.set_value("shop", "stock", shop_stock)
	cfg.set_value("story", "memories", memories)
	cfg.set_value("story", "shop_purchase_done", first_shop_purchase_done)
	cfg.set_value("story", "story_stage", story_stage)
	cfg.set_value("story", "zhao_repair_learned", zhao_repair_learned)
	cfg.set_value("world", "daily_work_day", daily_work_day)
	cfg.set_value("world", "factory_work_day", factory_work_day)
	cfg.set_value("world", "repair_puzzle_day", repair_puzzle_day)
	cfg.set_value("world", "current_location", current_location)
	cfg.set_value("world", "ring_toss_day", ring_toss_day)
	cfg.set_value("story", "met_npcs", met_npcs)
	cfg.set_value("story", "relationships", relationships)
	cfg.set_value("story", "quest_state", quest_state.quests if quest_state != null else {})
	cfg.set_value("story", "quest_flags", quest_state.world_flags if quest_state != null else {})
	cfg.save(SAVE_PATH)

func _load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	var schema_version := int(cfg.get_value("meta", "schema_version", 1))
	if schema_version < 1 or schema_version > SAVE_SCHEMA_VERSION:
		save_read_only = true
		push_warning("存档版本不受支持，当前会话进入只读模式，原文件不会被覆盖：" + str(schema_version))
		return
	day = int(cfg.get_value("world", "day", day))
	calendar_year = int(cfg.get_value("world", "calendar_year", calendar_year))
	calendar_month = clampi(int(cfg.get_value("world", "calendar_month", calendar_month)), 1, 12)
	calendar_day = maxi(1, int(cfg.get_value("world", "calendar_day", calendar_day)))
	minutes = int(cfg.get_value("world", "minutes", minutes))
	cash = float(cfg.get_value("player", "cash", cash))
	health = int(cfg.get_value("player", "health", health))
	energy = int(cfg.get_value("player", "energy", energy))
	var saved_position: Variant = cfg.get_value("player", "position", player.position)
	if saved_position is Vector2:
		# One-time migration from the former 1672x694 prototype coordinate space.
		if saved_position.x <= 1672.0 and saved_position.y <= 694.0:
			saved_position *= 2.5
		player.position = saved_position
	bag = cfg.get_value("player", "bag", bag)
	fishing_skill = clampi(int(cfg.get_value("player", "fishing_skill", fishing_skill)), 0, 3)
	fish_caught_total = maxi(0, int(cfg.get_value("player", "fish_caught_total", fish_caught_total)))
	var saved_plots: Array = cfg.get_value("farming", "plots", [])
	if not saved_plots.is_empty():
		var restored_plots: Array = farming_system.restore_plots(saved_plots)
		if restored_plots.size() == farm_plots.size():
			farm_plots.clear()
			for restored_plot in restored_plots:
				farm_plots.append(restored_plot)
	shop_stock = cfg.get_value("shop", "stock", shop_stock)
	var saved_memories: Array = cfg.get_value("story", "memories", memories)
	memories.clear()
	for saved_memory in saved_memories:
		memories.append(str(saved_memory))
	first_shop_purchase_done = bool(cfg.get_value("story", "shop_purchase_done", false))
	story_stage = int(cfg.get_value("story", "story_stage", 0))
	zhao_repair_learned = bool(cfg.get_value("story", "zhao_repair_learned", false))
	daily_work_day = int(cfg.get_value("world", "daily_work_day", 0))
	factory_work_day = int(cfg.get_value("world", "factory_work_day", 0))
	repair_puzzle_day = int(cfg.get_value("world", "repair_puzzle_day", 0))
	ring_toss_day = int(cfg.get_value("world", "ring_toss_day", 0))
	var saved_location := str(cfg.get_value("world", "current_location", "street"))
	current_location = saved_location if LOCATION_DATA.has(saved_location) else "street"
	_apply_location(current_location, false)
	var saved_met: Array = cfg.get_value("story", "met_npcs", met_npcs)
	met_npcs.clear()
	for saved_npc in saved_met:
		met_npcs.append(str(saved_npc))
	relationships = cfg.get_value("story", "relationships", relationships)
	var saved_quest_state: Variant = cfg.get_value("story", "quest_state", {})
	var saved_quest_flags: Variant = cfg.get_value("story", "quest_flags", {})
	if saved_quest_state is Dictionary:
		quest_state.quests = saved_quest_state.duplicate(true)
	if saved_quest_flags is Dictionary:
		quest_state.world_flags = saved_quest_flags.duplicate(true)
	_sync_quest_state_from_legacy()


func _initialize_quest_system() -> void:
	quest_system = QUEST_SYSTEM.new()
	quest_action_executor = EVENT_ACTION_EXECUTOR.new()
	quest_state = GAME_STATE.new()
	event_runtime = EVENT_RUNTIME.new()
	if not quest_system.load_collection("res://data/quests/catalog.json"):
		push_error("任务数据加载失败：" + quest_system.last_error)
	_load_event_definitions()
	_sync_quest_state_from_legacy()


func _load_event_definitions() -> void:
	event_definitions.clear()
	var file := FileAccess.open("res://data/events/catalog.json", FileAccess.READ)
	if file == null:
		push_error("剧情事件数据无法打开。")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary) or int(parsed.get("schema_version", 0)) != 1:
		push_error("剧情事件数据结构或版本无效。")
		return
	var records: Variant = parsed.get("records", null)
	if not (records is Array):
		push_error("剧情事件数据缺少 records 数组。")
		return
	for record_variant in records:
		if not (record_variant is Dictionary):
			push_error("剧情事件定义必须是对象。")
			continue
		var event_id := str(record_variant.get("id", ""))
		if event_id.is_empty() or event_definitions.has(event_id):
			push_error("剧情事件 ID 为空或重复：" + event_id)
			continue
		event_definitions[event_id] = record_variant.duplicate(true)

func _run_npc_story_event(npc_id: String) -> String:
	var event_id := ""
	if npc_id == "wang":
		event_id = "wang_old_chess_friend"
	if event_id.is_empty() or not event_definitions.has(event_id):
		return ""
	_sync_quest_state_from_legacy()
	var relation: Dictionary = relationships.get(npc_id, {})
	quest_state.relationships[npc_id] = int(relation.get("familiarity", 0))
	var resolved: Dictionary = event_runtime.resolve_event(event_definitions[event_id], quest_state)
	if not resolved.get("ok", false):
		push_error("剧情事件解析失败：" + str(resolved.get("error", "")))
		return ""
	if not resolved.get("started", false):
		return ""
	var executed: Dictionary = quest_action_executor.execute(resolved.get("actions", []), quest_state, quest_system)
	if not executed.get("ok", false):
		push_error("剧情事件执行失败：" + str(executed.get("error", "")))
		return ""
	relation["familiarity"] = int(quest_state.relationships.get(npc_id, relation.get("familiarity", 0)))
	relationships[npc_id] = relation
	if not memories.has("王大爷提起了多年未见的老棋友"):
		memories.append("王大爷提起了多年未见的老棋友")
	_save_game()
	return "王大爷聊起一位多年没见的老棋友，说起当年在厂门口下棋的日子，眼神里多了几分怀念。你答应替他向街坊打听打听。公告栏上也许会有新的纸条。"

func _sync_quest_state_from_legacy() -> void:
	if quest_state == null:
		return
	var season_id := "spring"
	if calendar_month >= 6 and calendar_month <= 8:
		season_id = "summer"
	elif calendar_month >= 9 and calendar_month <= 11:
		season_id = "autumn"
	elif calendar_month == 12 or calendar_month <= 2:
		season_id = "winter"
	quest_state.calendar["absolute_day"] = maxi(0, day - 1)
	quest_state.calendar["season"] = season_id
	quest_state.calendar["day_of_season"] = calendar_day
	quest_state.calendar["minutes_of_day"] = minutes
	quest_state.player["money"] = cash
	quest_state.player["health"] = health
	quest_state.player["energy"] = energy
	quest_state.inventory = bag.duplicate(true)

func _record_quest_progress(event_type: String, target_id: String, amount: int = 1) -> void:
	if quest_system == null or quest_state == null or target_id.is_empty():
		return
	_sync_quest_state_from_legacy()
	var updated: Array[String] = quest_system.record_progress(event_type, target_id, amount, quest_state)
	if not updated.is_empty():
		_save_game()

func _show_quest_board() -> void:
	if quest_system == null or quest_state == null:
		_show_dialogue("街道公告栏", "公告栏上的纸条被风吹得轻轻作响。")
		return
	var lines: PackedStringArray = ["街道上最近有些互相帮忙的小事。愿意搭把手的话，可以揭下一张纸条。"]
	var quest_ids: Array = quest_system.definitions.keys()
	quest_ids.sort()
	for quest_id_variant in quest_ids:
		var quest_id := str(quest_id_variant)
		var definition: Dictionary = quest_system.get_definition(quest_id)
		var entry: Variant = quest_state.quests.get(quest_id, {})
		var status := str(entry.get("status", "available")) if entry is Dictionary else "available"
		if status == "completed":
			lines.append("已办妥：" + str(definition.get("title", quest_id)))
		elif status == "active":
			var progress: Dictionary = entry.get("progress", {})
			var objective_text := PackedStringArray()
			for objective_variant in definition.get("objectives", []):
				var objective: Dictionary = objective_variant
				var current := int(progress.get(str(objective.get("id", "")), 0))
				objective_text.append("%s %d/%d" % [str(objective.get("target_id", "")), current, int(objective.get("required", 1))])
			lines.append("正在帮忙：" + str(definition.get("title", quest_id)) + "（" + "，".join(objective_text) + "）")
		elif quest_system.can_start(quest_id, quest_state):
			lines.append("可接：" + str(definition.get("title", quest_id)) + "——" + str(definition.get("description", "")))
	_show_dialogue("街道公告栏", "\n".join(lines))
	for quest_id_variant in quest_ids:
		var quest_id := str(quest_id_variant)
		var definition: Dictionary = quest_system.get_definition(quest_id)
		var title := str(definition.get("title", quest_id))
		var entry: Variant = quest_state.quests.get(quest_id, {})
		var status := str(entry.get("status", "available")) if entry is Dictionary else "available"
		if status == "active" and quest_system.is_ready_to_complete(quest_id, quest_state):
			var complete_button := Button.new()
			complete_button.text = "交付：" + title
			complete_button.custom_minimum_size = Vector2(190, 42)
			complete_button.pressed.connect(_complete_quest_from_board.bind(quest_id))
			dialogue_actions.add_child(complete_button)
		elif status == "available" and quest_system.can_start(quest_id, quest_state):
			var accept_button := Button.new()
			accept_button.text = "接下：" + title
			accept_button.custom_minimum_size = Vector2(190, 42)
			accept_button.pressed.connect(_accept_quest_from_board.bind(quest_id))
			dialogue_actions.add_child(accept_button)

func _accept_quest_from_board(quest_id: String) -> void:
	var result: Dictionary = quest_system.start_quest(quest_id, quest_state)
	if not result.get("ok", false):
		_show_dialogue("街道公告栏", str(result.get("error", "这张纸条暂时接不了。")))
		return
	_save_game()
	_show_quest_board()

func _complete_quest_from_board(quest_id: String) -> void:
	_sync_quest_state_from_legacy()
	var result: Dictionary = quest_action_executor.execute([
		{"command": "complete_quest", "args": {"quest_id": quest_id}}
	], quest_state, quest_system)
	if not result.get("ok", false):
		_show_dialogue("街道公告栏", str(result.get("error", "事情还没办妥。")))
		return
	cash = float(quest_state.player.get("money", cash))
	bag = quest_state.inventory.duplicate(true)
	_save_game()
	_show_dialogue("街道公告栏", "事情办妥了。街坊们记得你的这份热心，日子就是这样一点点暖起来的。")
	_update_hud()

func _refresh_story_stage() -> void:
	var next_stage := 0
	if first_shop_purchase_done:
		next_stage = 1
		if met_npcs.has("wang"):
			next_stage = 2
		if met_npcs.has("wang") and met_npcs.has("laoliu"):
			next_stage = 3
		if met_npcs.has("wang") and met_npcs.has("laoliu") and met_npcs.has("zhao"):
			next_stage = 4
		if met_npcs.has("wang") and met_npcs.has("laoliu") and met_npcs.has("zhao") and zhao_repair_learned:
			next_stage = 5
	story_stage = next_stage
	if story_stage == 3 and not memories.has("在清河老街认识了街坊"):
		memories.append("在清河老街认识了街坊")
