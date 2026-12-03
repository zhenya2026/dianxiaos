extends Node2D

const WORLD_SIZE := Vector2(1672.0, 694.0)
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")
const SAVE_PATH := "user://qinghe_rebuild_save.cfg"

var player: CharacterBody2D
var actors: Node2D
var camera: Camera2D
var hud: CanvasLayer
var dialogue_panel: PanelContainer
var dialogue_text: Label
var clock_label: Label
var status_label: Label
var quest_label: Label
var minimap: TextureRect
var day := 1
var minutes := 8 * 60 + 30
var cash := 20.0
var health := 100
var energy := 100
var bag: Dictionary = {"玉米面": 1, "白菜": 1}
var memories: Array[String] = []
var npc_data: Array[Dictionary] = []
var elapsed := 0.0
var interaction_cooldown := 0.0
var current_dialogue := ""
var first_shop_purchase_done := false

func _ready() -> void:
	_build_world()
	_build_hud()
	_load_game()
	_update_hud()

func _process(delta: float) -> void:
	elapsed += delta
	interaction_cooldown = maxf(0.0, interaction_cooldown - delta)
	if elapsed >= 5.0:
		elapsed -= 5.0
		minutes += 1
		if minutes >= 24 * 60:
			minutes = 6 * 60
			day += 1
			energy = 100
			health = mini(100, health + 5)
		_update_hud()
	_update_npc_walk(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_interact()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		dialogue_panel.visible = false

func _build_world() -> void:
	var background := Sprite2D.new()
	background.texture = load("res://assets/migration/reference-scene-live.jpg")
	background.centered = false
	background.position = Vector2.ZERO
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(background)

	actors = Node2D.new()
	actors.name = "ActorsYSort"
	actors.y_sort_enabled = true
	add_child(actors)

	player = PLAYER_SCRIPT.new()
	player.name = "林建国"
	player.position = Vector2(835, 478)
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

	_add_collision(Vector2(0, 0), Vector2(1672, 205))
	_add_collision(Vector2(330, 190), Vector2(650, 190))
	_add_collision(Vector2(1080, 185), Vector2(350, 205))
	_add_collision(Vector2(0, 325), Vector2(300, 185))
	_add_collision(Vector2(1110, 485), Vector2(520, 170))
	_add_collision(Vector2(620, 570), Vector2(390, 124))
	_add_collision(Vector2(0, 620), Vector2(580, 74))
	_add_collision(Vector2(0, 205), Vector2(18, 489))
	_add_collision(Vector2(1654, 205), Vector2(18, 489))
	_add_collision(Vector2(0, 680), Vector2(1672, 14))

	_add_npc("王大爷", "王大爷", Vector2(510, 465), Vector2(565, 465), "res://assets/migration/walk-wang.png", Vector2i(322, 372), 70, 110)
	_add_npc("方婶", "方婶", Vector2(430, 500), Vector2(485, 500), "res://assets/migration/walk-girl.png", Vector2i(323, 384), 50, 104)
	_add_npc("小明", "小明", Vector2(1020, 470), Vector2(1080, 470), "res://assets/migration/walk-xiaoming.png", Vector2i(282, 339), 55, 106)
	_add_npc("刘大爷", "集市摊主", Vector2(1450, 455), Vector2(1500, 455), "res://assets/migration/walk-man.png", Vector2i(369, 402), 64, 112)

func _add_collision(position: Vector2, dimensions: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = position + dimensions * 0.5
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	shape_node.shape = shape
	body.add_child(shape_node)
	add_child(body)

func _add_npc(npc_name: String, role: String, start: Vector2, target: Vector2, sheet_path: String, cell: Vector2i, width: float, height: float) -> void:
	var body := CharacterBody2D.new()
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
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.position = Vector2(0, -height * 0.5)
	sprite.scale = Vector2(width / float(cell.x), height / float(cell.y))
	sprite.sprite_frames = _make_npc_frames(load(sheet_path), cell)
	sprite.play("idle_down")
	body.add_child(sprite)
	actors.add_child(body)
	npc_data.append({"node":body, "target":target, "origin":start, "phase":randf_range(0.0, 2.0), "role":role})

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

func _update_npc_walk(delta: float) -> void:
	for item in npc_data:
		var body: CharacterBody2D = item.node
		var target: Vector2 = item.target
		var direction := (target - body.position)
		if direction.length() < 8.0:
			item.target = item.origin if target != item.origin else item.origin + Vector2(95, 0)
			continue
		direction = direction.normalized()
		body.velocity = direction * 24.0
		body.move_and_slide()
		var sprite: AnimatedSprite2D = body.get_node("Sprite")
		var face := "right" if direction.x >= 0 else "left"
		sprite.play("walk_" + face)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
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
	minimap.texture = load("res://assets/migration/reference-scene-live.jpg")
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
	quest_label.add_theme_font_size_override("font_size", 17)
	quest.add_child(quest_label)

	var joystick := JOYSTICK_SCRIPT.new()
	joystick.position = Vector2(28, 490)
	joystick.size = Vector2(205, 205)
	joystick.vector_changed.connect(_on_joystick_changed)
	root.add_child(joystick)

	var interact_button := _make_button(root, "对话", Vector2(1135, 520), Vector2(112, 82))
	interact_button.pressed.connect(_interact)
	var bag_button := _make_button(root, "背包", Vector2(1135, 615), Vector2(112, 82))
	bag_button.pressed.connect(_show_bag)
	var memory_button := _make_button(root, "记忆册", Vector2(1000, 615), Vector2(120, 82))
	memory_button.pressed.connect(_show_memories)
	var save_button := _make_button(root, "保存", Vector2(865, 615), Vector2(120, 82))
	save_button.pressed.connect(_save_and_notify)

	dialogue_panel = PanelContainer.new()
	dialogue_panel.anchor_left = 0.5
	dialogue_panel.anchor_right = 0.5
	dialogue_panel.anchor_top = 1
	dialogue_panel.anchor_bottom = 1
	dialogue_panel.offset_left = -330
	dialogue_panel.offset_right = 330
	dialogue_panel.offset_top = -178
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
	var close_dialogue := Button.new()
	close_dialogue.text = "收起对话"
	close_dialogue.custom_minimum_size = Vector2(120, 36)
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
	button.add_theme_font_size_override("font_size", 22)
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
	player.set_virtual_input(value)

func _interact() -> void:
	if interaction_cooldown > 0.0:
		return
	if player.position.distance_to(Vector2(660, 390)) < 125.0:
		_buy_from_supply_coop()
		return
	var nearest: Dictionary = {}
	var best := 105.0
	for item in npc_data:
		var body: CharacterBody2D = item.node
		var distance := player.position.distance_to(body.position)
		if distance < best:
			best = distance
			nearest = item
	if nearest.is_empty():
		_show_dialogue("街巷", "前面是热闹的老街，供销社和百货商店都开着门。四处走走，看看有什么需要帮忙的。")
		return
	var body: CharacterBody2D = nearest.node
	var text := ""
	match body.name:
		"王大爷":
			text = "小林啊，今天天气不错。忙完了来陪我下盘棋，别总一个人闷着。"
		"方婶":
			text = "建国，早饭别总凑合。家里还有些白菜，晚上过来吃饭。"
		"小明":
			text = "建国哥！放学以后咱们去河边看看吧，我听说那边有好多小鱼。"
		_:
			text = "来看看吧，今天刚到了一批新鲜蔬菜，都是一早从郊外送来的。"
	_show_dialogue(body.name, text)
	var event_name := "初次认识：" + body.name
	if not memories.has(event_name):
		memories.append(event_name)

func _buy_from_supply_coop() -> void:
	if cash < 0.2:
		_show_dialogue("供销社售货员", "同志，白菜两毛钱一斤，你身上的钱不够了。")
		return
	cash -= 0.2
	bag["白菜"] = int(bag.get("白菜", 0)) + 1
	energy = mini(100, energy + 1)
	if not first_shop_purchase_done:
		first_shop_purchase_done = true
		quest_label.text = "主线任务已完成\n买到了今天要用的白菜"
		memories.append("第一次到供销社买菜")
	_show_dialogue("供销社售货员", "白菜给你装好了，一共两毛钱。慢走啊！")
	_update_hud()

func _save_and_notify() -> void:
	_save_game()
	_show_dialogue("记事本", "今天的生活已经记下了。下次回来，可以从这里继续。")

func _show_dialogue(speaker: String, text: String) -> void:
	dialogue_text.text = speaker + "\n" + text
	dialogue_panel.visible = true
	interaction_cooldown = 0.35

func _show_bag() -> void:
	var lines: PackedStringArray = []
	for key in bag.keys():
		lines.append(str(key) + " × " + str(bag[key]))
	_show_dialogue("背包", "\n".join(lines) if not lines.is_empty() else "背包里暂时没有物品。")

func _show_memories() -> void:
	_show_dialogue("记忆册", "\n".join(memories) if not memories.is_empty() else "还没有值得记下的回忆，慢慢来吧。")

func _update_hud() -> void:
	var hour := int(minutes / 60)
	var minute := minutes % 60
	status_label.text = "林建国  18岁\n♥ %d/100    ⚡ %d/100\n◉ %.2f元" % [health, energy, cash]
	clock_label.text = "1982年3月%d日  星期%d\n%02d:%02d 上午" % [day, (day - 1) % 7 + 1, hour, minute]
	quest_label.text = "主线任务\n" + ("已完成：买到白菜" if first_shop_purchase_done else "去供销社买些生活用品")

func _save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("world", "day", day)
	cfg.set_value("world", "minutes", minutes)
	cfg.set_value("player", "cash", cash)
	cfg.set_value("player", "health", health)
	cfg.set_value("player", "energy", energy)
	cfg.set_value("player", "position", player.position)
	cfg.set_value("player", "bag", bag)
	cfg.set_value("story", "memories", memories)
	cfg.set_value("story", "shop_purchase_done", first_shop_purchase_done)
	cfg.save(SAVE_PATH)

func _load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	day = int(cfg.get_value("world", "day", day))
	minutes = int(cfg.get_value("world", "minutes", minutes))
	cash = float(cfg.get_value("player", "cash", cash))
	health = int(cfg.get_value("player", "health", health))
	energy = int(cfg.get_value("player", "energy", energy))
	player.position = cfg.get_value("player", "position", player.position)
	bag = cfg.get_value("player", "bag", bag)
	memories = cfg.get_value("story", "memories", memories)
	first_shop_purchase_done = bool(cfg.get_value("story", "shop_purchase_done", false))
