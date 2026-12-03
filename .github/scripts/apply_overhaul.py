from pathlib import Path
import re, math
from PIL import Image, ImageDraw

ROOT = Path(".")
ASSETS = ROOT / "assets"
ASSETS.mkdir(exist_ok=True)
main_path = ROOT / "scripts/main.gd"
src = main_path.read_text(encoding="utf-8")
def make_bg(kind):
    W, H = 836, 470
    im = Image.new("RGB", (W, H), "#b8ad88")
    d = ImageDraw.Draw(im)
    # Warm 1980s hand-painted pixel-art palette, with deliberately broad walkable paths.
    d.rectangle((0,0,W,H), fill="#b9b08e")
    d.rectangle((0,0,W,118), fill="#c6b18a")
    d.rectangle((0,118,W,H), fill="#b8ad88")
    # distant wall and roofs
    d.rectangle((0,0,W,42), fill="#8b7964")
    for x in range(-20,W,90):
        d.rectangle((x,0,x+76,22), fill="#765f50")
        d.line((x,0,x+76,0), fill="#d0b38b", width=3)
    if kind == "courtyard":
        # U-shaped residential buildings around a broad central yard
        d.rectangle((28,52,300,190), fill="#b66f4d", outline="#624b3e", width=4)
        d.rectangle((540,48,808,194), fill="#c07a52", outline="#624b3e", width=4)
        d.rectangle((270,36,565,116), fill="#a75f43", outline="#624b3e", width=4)
        for x in range(48,290,62):
            d.rectangle((x,78,x+34,128), fill="#6f8c88", outline="#584b40", width=3)
            d.line((x+17,78,x+17,128), fill="#d9c49a", width=2)
        for x in range(560,790,62):
            d.rectangle((x,78,x+34,128), fill="#718d89", outline="#584b40", width=3)
            d.line((x+17,78,x+17,128), fill="#d9c49a", width=2)
        d.rectangle((342,58,490,116), fill="#d0a06b", outline="#624b3e", width=3)
        d.rectangle((388,70,440,116), fill="#5e5145")
        # stone yard and paths
        d.rectangle((0,198,W,H), fill="#b7a887")
        d.polygon([(330,175),(510,175),(836,470),(0,470)], fill="#cdbb98")
        for y in range(220,460,34):
            for x in range((y//34%2)*22,836,58):
                d.rectangle((x,y,x+24,y+12), outline="#aa9877", width=1)
        # communal water tap, wash line, benches, bicycles, trees
        d.rectangle((394,205,414,248), fill="#647d78", outline="#4b5145", width=2)
        d.line((404,205,404,190), fill="#4b5145", width=4)
        d.line((70,175,760,175), fill="#554e42", width=2)
        for x in range(110,720,115):
            d.line((x,176,x+10,212), fill="#eee0c4", width=2)
            d.rectangle((x+5,190,x+32,208), fill=["#bd5145","#5b7690","#d1b76d"][x%3], outline="#665848")
        d.rectangle((90,320,190,334), fill="#76563f", outline="#4d4035", width=2)
        d.rectangle((610,300,710,314), fill="#76563f", outline="#4d4035", width=2)
        for x,y in [(45,250),(760,255),(55,410),(770,405)]:
            d.rectangle((x-5,y,x+5,y+42), fill="#76513b")
            d.ellipse((x-27,y-38,x+27,y+12), fill="#557451", outline="#405c43", width=2)
            d.ellipse((x-18,y-48,x+20,y-4), fill="#6f8757")
        # doorway labels and details
        for x in [65,580,700]:
            d.rectangle((x,138,x+32,184), fill="#65483a", outline="#d1ae7c", width=3)
        for x in range(25,810,40):
            d.point((x,225+(x%5)*7), fill="#8c8067")
    else:
        # County market: shopfronts on both sides, open central aisle
        d.rectangle((16,48,275,190), fill="#b66e4d", outline="#5d493b", width=4)
        d.rectangle((560,48,820,190), fill="#b97850", outline="#5d493b", width=4)
        for x in [36,120,204,580,664,748]:
            d.rectangle((x,80,x+54,142), fill="#67817d", outline="#56483b", width=3)
            d.line((x+27,80,x+27,142), fill="#d8c39c", width=2)
        d.rectangle((0,200,W,H), fill="#b9aa87")
        d.polygon([(300,170),(540,170),(836,470),(0,470)], fill="#cdbb98")
        # colorful awnings and stalls
        for x, col in [(55,"#a94d3e"),(235,"#d0a14f"),(550,"#66866f"),(720,"#9d5545")]:
            d.rectangle((x,160,x+110,205), fill="#76513b", outline="#4e4136", width=3)
            for j in range(0,110,22):
                d.polygon([(x+j,160),(x+j+22,160),(x+j+15,188),(x+j-7,188)], fill=col if (j//22)%2==0 else "#e0c89d")
            d.rectangle((x+8,190,x+102,202), fill="#8e6748")
            for k in range(4):
                bx=x+12+k*22
                d.rectangle((bx,172,bx+12,187), fill=["#c18b45","#7f9a71","#bd6551","#d4bd82"][k], outline="#51473b")
        # baskets, crates, handcarts
        for x,y in [(180,280),(230,305),(610,280),(675,320),(95,360),(740,390)]:
            d.rectangle((x,y,x+36,y+28), fill="#9a7048", outline="#594532", width=2)
            d.line((x,y+8,x+36,y+8), fill="#d1aa70", width=2)
            d.line((x+12,y,x+12,y+28), fill="#6f523a", width=2)
        d.rectangle((380,315,455,338), fill="#6b5740", outline="#463d32", width=2)
        d.ellipse((385,332,405,352), fill="#3f3c35")
        d.ellipse((430,332,450,352), fill="#3f3c35")
        # overhead bunting
        d.line((0,120,836,110), fill="#554c40", width=2)
        for x in range(20,830,42):
            d.polygon([(x,116),(x+18,116),(x+9,138)], fill=["#b64f40","#d1b65e","#63816d"][x//42%3])
    # crisp pixel-art grain and foreground edge
    for x in range(8,W,23):
        for y in range(215,H,29):
            if (x*7+y*3)%5==0:
                d.rectangle((x,y,x+2,y+2), fill="#a99b7c")
    d.rectangle((0,H-8,W,H), fill="#786b56")
    return im.resize((1672,941), Image.Resampling.NEAREST)

make_bg("courtyard").save(ASSETS / "qinghe_courtyard.png")
make_bg("market").save(ASSETS / "qinghe_market.png")

# Six individually designed 80x112 pixel characters; transparent background.
sheet = Image.new("RGBA", (80*4,112*6), (0,0,0,0))
def character(index, kind, pose=0):
    im = Image.new("RGBA",(80,112),(0,0,0,0)); d=ImageDraw.Draw(im)
    # soft ground shadow
    d.ellipse((19,99,62,108), fill=(40,34,27,75))
    skin="#e5b78e"; dark="#342d29"
    if kind=="shopgirl":
        coat="#b94e43"; lower="#6b4c52"; hair="#29242a"
    elif kind=="neighbor":
        coat="#80634b"; lower="#55483e"; hair="#b9b4a4"
    elif kind=="worker":
        coat="#527b8b"; lower="#394f5a"; hair="#302b27"
    elif kind=="elder":
        coat="#c4a77a"; lower="#77705c"; hair="#c9c4b3"
    elif kind=="student":
        coat="#526d8c"; lower="#455a79"; hair="#29242a"
    else:
        coat="#4d7180"; lower="#394c55"; hair="#302b27"
    # Four distinct walk-cycle poses; keep the ground anchor fixed.
    leg_offsets = [(-5, 4), (-2, -2), (4, -4), (2, 2)]
    left_dx, right_dx = leg_offsets[pose % 4]
    d.rectangle((29+left_dx,78,38+left_dx,99), fill="#4a3e36")
    d.rectangle((45+right_dx,78,54+right_dx,99), fill="#4a3e36")
    d.rectangle((25+left_dx,96,40+left_dx,103), fill="#302b28")
    d.rectangle((43+right_dx,96,59+right_dx,103), fill="#302b28")
    # torso silhouette, collar, sleeves
    d.polygon([(26,42),(54,42),(64,78),(17,78)], fill=coat, outline="#3c3730")
    d.rectangle((34,43,47,53), fill=skin)
    d.polygon([(30,43),(40,53),(34,58),(25,46)], fill="#e2d3b5")
    d.polygon([(49,43),(40,53),(47,58),(56,46)], fill="#e2d3b5")
    d.rectangle((37,56,42,74), fill="#d4c49c")
    # face and ears
    d.ellipse((24,8,56,43), fill=skin, outline="#44372f", width=2)
    d.rectangle((20,21,25,31), fill=skin); d.rectangle((55,21,60,31), fill=skin)
    # hair / cap / headwear
    if kind=="worker":
        d.rectangle((21,7,59,17), fill="#405d68", outline="#293b42", width=2)
        d.rectangle((17,15,63,20), fill="#405d68")
    elif kind=="neighbor":
        d.pieslice((22,4,58,39),180,360,fill="#b7b4a8",outline="#5b554c")
        d.rectangle((23,21,28,35), fill=hair); d.rectangle((52,21,57,35), fill=hair)
    elif kind=="elder":
        d.pieslice((22,5,58,39),180,360,fill="#d0cbbd",outline="#716b60")
        d.rectangle((22,20,28,34), fill=hair); d.rectangle((52,20,58,34), fill=hair)
    elif kind=="shopgirl":
        d.pieslice((20,2,60,40),180,360,fill=hair,outline="#1f1c20")
        d.ellipse((17,16,29,29),fill=hair); d.ellipse((51,16,63,29),fill=hair)
        d.rectangle((24,6,56,13),fill=hair)
    elif kind=="student":
        d.pieslice((20,2,60,40),180,360,fill=hair,outline="#1f1c20")
        d.rectangle((18,20,25,50),fill=hair); d.rectangle((55,20,62,50),fill=hair)
        d.rectangle((24,5,55,12),fill=hair)
    else:
        d.pieslice((21,3,59,39),180,360,fill=hair,outline="#1f1c20")
    # eyes, nose, mouth
    d.point((34,27), fill="#302824"); d.point((47,27), fill="#302824")
    d.line((39,32,42,33), fill="#9c6b55", width=1)
    # role-specific accessories
    if kind=="shopgirl":
        d.polygon([(24,48),(55,48),(59,78),(20,78)], fill="#7d4240", outline="#3f302e")
        d.rectangle((33,57,47,73), fill="#e1c79b")
        d.rectangle((36,59,44,64), fill="#b34c40")
    elif kind=="worker" or kind=="foreman":
        d.rectangle((20,53,60,76), outline="#d4c69c", width=2)
        d.rectangle((48,58,54,65), fill="#d2b35e")
        d.rectangle((27,60,34,67), fill="#d2b35e")
    elif kind=="student":
        d.polygon([(30,43),(50,43),(45,54),(35,54)], fill="#b94e43")
        d.rectangle((30,54,51,60), fill="#b94e43")
    elif kind=="elder":
        d.line((62,60,67,101), fill="#684d37", width=3)
        d.rectangle((28,52,51,74), fill="#d4c4a0")
    else:
        d.rectangle((25,56,54,72), fill="#8d765c")
    return im
kinds=["shopgirl","neighbor","worker","elder","student","foreman"]
for i,k in enumerate(kinds):
    for frame in range(4):
        sheet.alpha_composite(character(i,k,frame),(frame*80,i*112))
sheet.save(ASSETS/"qinghe_npc_sheet.png")

# project orientation: 0 is landscape in Godot 4.x.
project = ROOT/"project.godot"
p = project.read_text(encoding="utf-8")
p = re.sub(r'(?m)^window/handheld/orientation=.*$', 'window/handheld/orientation=0', p)
project.write_text(p, encoding="utf-8")

# New textures and NPC atlas.
src = src.replace(
    'const FACTORY_TEX: Texture2D = preload("res://assets/qinghe_factory.png")',
    'const FACTORY_TEX: Texture2D = preload("res://assets/qinghe_factory.png")\nconst COURTYARD_TEX: Texture2D = preload("res://assets/qinghe_courtyard.png")\nconst MARKET_TEX: Texture2D = preload("res://assets/qinghe_market.png")\nconst NPC_SHEET: Texture2D = preload("res://assets/qinghe_npc_sheet.png")'
)
src = src.replace('player_anim.scale = Vector2(0.23, 0.23)', 'player_anim.scale = Vector2(0.29, 0.29)')
src = src.replace('shape.radius = 11', 'shape.radius = 14').replace('shape.height = 35', 'shape.height = 42')

# Replace NPC construction and create a six-character atlas with independent appearances.
pattern = r'func _build_npcs\(\) -> void:.*?(?=func _build_camera\(\) -> void:)'
replacement = '''func _make_npc_frames(index: int) -> SpriteFrames:
	var frames := SpriteFrames.new()
	for animation_name in ["idle", "walk_down", "walk_left", "walk_right", "walk_up"]:
		frames.add_animation(animation_name)
		frames.set_animation_loop(animation_name, true)
		var frame_count := 2 if animation_name == "idle" else 4
		frames.set_animation_speed(animation_name, 2.0 if animation_name == "idle" else 7.0)
		for frame_index in range(frame_count):
			var atlas := AtlasTexture.new()
			atlas.atlas = NPC_SHEET
			atlas.region = Rect2(Vector2(frame_index * 80, index * 112), Vector2(80, 112))
			frames.add_frame(animation_name, atlas)
	return frames

func _build_npcs() -> void:
	var index := 0
	for def in npc_defs:
		var npc := Node2D.new()
		npc.name = str(def.name)
		npc.position = def.pos
		npc.z_index = 0
		npc.set_meta("definition", def)
		npc.set_meta("daily_schedule", _load_npc_daily_schedule(str(def.name)))
		npc.set_meta("origin", def.pos)
		npc.set_meta("wander_target", def.pos)
		npc.set_meta("wander_timer", randf_range(1.0, 4.0))
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = _make_npc_frames(index)
		sprite.animation = "idle"
		sprite.position = Vector2(0, -34)
		sprite.scale = Vector2(0.82, 0.82)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		npc.add_child(sprite)
		var shadow := Polygon2D.new()
		shadow.polygon = PackedVector2Array([Vector2(-15,9),Vector2(0,4),Vector2(15,9),Vector2(0,14)])
		shadow.color = Color(0.12,0.10,0.08,0.28)
		npc.add_child(shadow)
		var activity_label := Label.new()
		activity_label.name = "ActivityLabel"
		activity_label.position = Vector2(-52, -104)
		activity_label.size = Vector2(104, 20)
		activity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		activity_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		activity_label.add_theme_font_size_override("font_size", 12)
		activity_label.add_theme_color_override("font_color", Color("#fff1cf"))
		activity_label.add_theme_color_override("font_outline_color", Color("#3b3028"))
		activity_label.add_theme_constant_override("outline_size", 3)
		activity_label.visible = false
		npc.add_child(activity_label)
		add_child(npc)
		npc_nodes.append(npc)
		index += 1

'''
src, n = re.subn(pattern, replacement, src, flags=re.S)
if n != 1: raise SystemExit(f"NPC block replacement count {n}")

# Use a unique factory foreman sprite instead of the protagonist.
src = src.replace('sprite.sprite_frames = _make_frames(0)\n\tsprite.animation = "idle"\n\tsprite.scale = Vector2(0.19,0.19)',
                  'sprite.sprite_frames = _make_npc_frames(5)\n\tsprite.animation = "idle"\n\tsprite.position = Vector2(0, -34)\n\tsprite.scale = Vector2(0.82,0.82)')

# Add map access and landscape-friendly room for the action stack.
src = src.replace('actions.offset_top = -285', 'actions.offset_top = -350')
src = src.replace('_add_button(actions, "任务日志", _open_quest_log, Vector2(116,36))',
                  '_add_button(actions, "场景地图", _open_area_map, Vector2(116,36))\n\t_add_button(actions, "任务日志", _open_quest_log, Vector2(116,36))')

# Replace point-only movement test with axis-separated movement and obstacle margins.
src = src.replace('''		var intended := player.position + input_vec.normalized() * (RUN_SPEED if running and stamina > 1.0 else WALK_SPEED) * delta
		if not _is_blocked(intended):
			player.velocity = input_vec.normalized() * speed
			player.move_and_slide()
		else:
			player.velocity = Vector2.ZERO''',
'''		var movement := input_vec.normalized() * speed * delta
		var next_x := player.position + Vector2(movement.x, 0)
		if not _is_blocked(next_x):
			player.position.x = next_x.x
		var next_y := player.position + Vector2(0, movement.y)
		if not _is_blocked(next_y):
			player.position.y = next_y.y
		player.velocity = movement / maxf(delta, 0.001)''')

# Give all maps independent obstacle layouts and expand static obstacles by the player's footprint.
old = '''	if current_zone == "factory":
		# 工厂院内留出中间通道和南侧大门出口。
		obstacles = [Rect2(0, 0, 590, 235), Rect2(1120, 0, 552, 295), Rect2(1360, 500, 312, 300)]
	else:
		obstacles = [
			Rect2(420, 35, 520, 300),
			Rect2(1030, 70, 390, 285),
			Rect2(0, 600, 430, 330),
			Rect2(520, 820, 900, 120)
		]
	for area in obstacles:
		if area.has_point(pos):
			return true'''
new = '''	if current_zone == "factory":
		obstacles = [Rect2(0, 0, 590, 235), Rect2(1120, 0, 552, 295), Rect2(1360, 500, 312, 300)]
	elif current_zone == "courtyard":
		obstacles = [Rect2(28, 52, 272, 138), Rect2(540, 48, 268, 146), Rect2(270, 36, 295, 82), Rect2(390, 190, 30, 55)]
	elif current_zone == "market":
		obstacles = [Rect2(16, 48, 259, 145), Rect2(560, 48, 260, 145), Rect2(55, 160, 110, 45), Rect2(235, 160, 110, 45), Rect2(550, 160, 110, 45), Rect2(720, 160, 110, 45)]
	else:
		obstacles = [
			Rect2(420, 35, 520, 300), Rect2(1030, 70, 390, 285),
			Rect2(0, 600, 430, 330), Rect2(520, 820, 900, 120),
			Rect2(300, 420, 28, 34), Rect2(980, 420, 22, 24)
		]
	for area in obstacles:
		if area.grow(15).has_point(pos):
			return true'''
if old not in src: raise SystemExit("Could not locate obstacle block")
src = src.replace(old,new)

# Add explorable courtyard and market map selection before the quest log.
marker = 'func _open_quest_log() -> void:'
area_code = '''func _open_area_map() -> void:
	_show_modal("青河县 · 区域地图")
	var box := _modal_box()
	for item in [
		{"label":"青河县主街", "zone":"street"},
		{"label":"居民大院", "zone":"courtyard"},
		{"label":"县城集市", "zone":"market"},
		{"label":"青河机械厂", "zone":"factory"}
	]:
		var zone_name: String = item.zone
		var button := Button.new()
		button.text = str(item.label)
		button.custom_minimum_size = Vector2(250, 42)
		button.pressed.connect(func(): _switch_extra_zone(zone_name))
		box.add_child(button)
	_add_modal_close(box)

func _switch_extra_zone(zone_name: String) -> void:
	_close_modal()
	if zone_name == "factory":
		if current_zone != "street":
			_switch_extra_zone("street")
		_enter_factory()
		return
	for npc in npc_nodes:
		npc.visible = zone_name == "street"
	if zone_name == "street":
		current_zone = "street"
		world_sprite.texture = WORLD_TEX
		player.position = Vector2(820, 555)
		var street_positions := [Vector2(930,475),Vector2(510,465),Vector2(1090,650),Vector2(1280,470),Vector2(1370,540)]
		for i in range(mini(npc_nodes.size(), street_positions.size())):
			npc_nodes[i].position = street_positions[i]
	elif zone_name == "courtyard":
		current_zone = "courtyard"
		for npc in npc_nodes:
			npc.visible = npc.name in ["王大爷", "方婶", "小明"]
		world_sprite.texture = COURTYARD_TEX
		player.position = Vector2(420, 390)
		var courtyard_positions := [Vector2(650,390),Vector2(300,360),Vector2(600,390),Vector2(200,410),Vector2(470,300)]
		for i in range(mini(npc_nodes.size(), courtyard_positions.size())):
			npc_nodes[i].position = courtyard_positions[i]
	elif zone_name == "market":
		current_zone = "market"
		for npc in npc_nodes:
			npc.visible = npc.name == "刘大爷"
		world_sprite.texture = MARKET_TEX
		player.position = Vector2(420, 550)
		var market_positions := [Vector2(130,260),Vector2(310,350),Vector2(700,260),Vector2(600,410),Vector2(480,520)]
		for i in range(mini(npc_nodes.size(), market_positions.size())):
			npc_nodes[i].position = market_positions[i]
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WORLD_SIZE.x)
	camera.limit_bottom = int(WORLD_SIZE.y)
	_rebuild_world_colliders()
	_say("青河县", "你来到了新的街区。四处走走，和街坊聊聊，看看这里有什么新鲜事。")
	_show_toast("已抵达：" + str(zone_name))

'''
if marker not in src: raise SystemExit("Quest log marker missing")
src = src.replace(marker, area_code + marker, 1)


# Further presentation pass: enlarge the player and put action icons along the bottom.
src = src.replace('player_anim.scale = Vector2(0.23, 0.23)', 'player_anim.scale = Vector2(0.48, 0.48)')
src = src.replace('var actions := VBoxContainer.new()', 'var actions := HBoxContainer.new()')
src = src.replace('actions.anchor_left = 1.0\n\tactions.anchor_right = 1.0', 'actions.anchor_left = 0.5\n\tactions.anchor_right = 0.5')
src = src.replace('actions.offset_left = -132\n\tactions.offset_right = -10\n\tactions.offset_top = -285\n\tactions.offset_bottom = -10', 'actions.offset_left = -250\n\tactions.offset_right = 250\n\tactions.offset_top = -76\n\tactions.offset_bottom = -8')
src = src.replace('_add_button(actions, "交谈 / 互动", _interact, Vector2(116,48))', '_add_icon_button(actions, "✋", "交谈互动", _interact)')
src = src.replace('var run_button := _add_button(actions, "按住奔跑", func(): running = true, Vector2(116,40))', 'var run_button := _add_icon_button(actions, "➤", "按住奔跑", func(): running = true)')
src = src.replace('_add_button(actions, "商店 / 集市", _open_nearby_store, Vector2(116,40))', '_add_icon_button(actions, "▤", "商店集市", _open_nearby_store)')
src = src.replace('_add_button(actions, "背包", _open_inventory, Vector2(116,40))', '_add_icon_button(actions, "▣", "背包", _open_inventory)')
src = src.replace('_add_button(actions, "生活", _open_life_menu, Vector2(116,40))', '_add_icon_button(actions, "⌂", "生活", _open_life_menu)')
src = src.replace('_add_button(actions, "任务日志", _open_quest_log, Vector2(116,36))', '_add_icon_button(actions, "☷", "任务日志", _open_quest_log)')
src = src.replace('_add_button(actions, "存档", _save_game, Vector2(116,36))', '_add_icon_button(actions, "💾", "存档", _save_game)')
src = src.replace('func _add_button(parent: Control, text_value: String, callback: Callable, min_size: Vector2) -> Button:', '''func _add_icon_button(parent: Control, glyph: String, hint: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = glyph
	button.tooltip_text = hint
	button.custom_minimum_size = Vector2(58, 58)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _add_button(parent: Control, text_value: String, callback: Callable, min_size: Vector2) -> Button:''')


# Add living foliage and small flying birds to the scene.
ambient_code = """extends Node2D
var elapsed := 0.0
func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()
func _draw() -> void:
	for tree_index in 4:
		var center: Vector2 = [Vector2(90, 500), Vector2(1510, 510), Vector2(115, 815), Vector2(1540, 790)][tree_index]
		for leaf_index in 12:
			var angle := float(leaf_index) * 0.52
			var sway := sin(elapsed * 1.9 + angle + tree_index) * 9.0
			var point: Vector2 = center + Vector2(cos(angle) * 24.0 + sway, sin(angle) * 18.0)
			draw_rect(Rect2(point, Vector2(9, 6)), Color("#6f8e55") if leaf_index % 2 == 0 else Color("#91a96a"))
	for bird_index in 3:
		var bx := fposmod(elapsed * (52.0 + bird_index * 19.0) + bird_index * 390.0, 1900.0) - 100.0
		var by := 135.0 + sin(elapsed * 1.5 + bird_index * 2.0) * 22.0 + bird_index * 30.0
		var flap := sin(elapsed * 14.0 + bird_index) * 7.0
		draw_line(Vector2(bx - 10, by), Vector2(bx, by + flap), Color("#403b35"), 3.0)
		draw_line(Vector2(bx, by + flap), Vector2(bx + 10, by), Color("#403b35"), 3.0)
"""
(ASSETS / "ambient_motion.gd").write_text(ambient_code, encoding="utf-8")
src = src.replace('''	ambient.color = Color(1.0, 0.97, 0.88)
	add_child(ambient)''', '''	ambient.color = Color(1.0, 0.97, 0.88)
	add_child(ambient)
	var nature := Node2D.new()
	nature.set_script(load("res://assets/ambient_motion.gd"))
	nature.z_index = 5
	add_child(nature)''')


# ===== Gameplay foundation pass: physical world bodies, prologue, quest guidance =====
# Player movement must rely on Godot physics instead of the previous point-only test.
src = src.replace('''\t\tvar intended := player.position + input_vec.normalized() * (RUN_SPEED if running and stamina > 1.0 else WALK_SPEED) * delta
\t\tif not _is_blocked(intended):
\t\t\tplayer.velocity = input_vec.normalized() * speed
\t\t\tplayer.move_and_slide()
\t\telse:
\t\t\tplayer.velocity = Vector2.ZERO''', '''\t\tplayer.velocity = input_vec.normalized() * speed
\t\tplayer.move_and_slide()''')

# Build physical StaticBody2D colliders for every major obstacle in each explorable area.
src = src.replace('\t_build_world()\n\t_build_player()', '\t_build_world()\n\t_rebuild_world_colliders()\n\t_build_player()', 1)
src = src.replace('''\t\tadd_child(npc)
\t\tnpc_nodes.append(npc)''', '''\t\tvar npc_body := StaticBody2D.new()
\t\tnpc_body.name = "NPCPhysicalBody"
\t\tvar npc_shape := CollisionShape2D.new()
\t\tvar npc_capsule := CapsuleShape2D.new()
\t\tnpc_capsule.radius = 10.0
\t\tnpc_capsule.height = 30.0
\t\tnpc_shape.shape = npc_capsule
\t\tnpc_shape.position = Vector2(0, 3)
\t\tnpc_body.add_child(npc_shape)
\t\tnpc.add_child(npc_body)
\t\tadd_child(npc)
\t\tnpc_nodes.append(npc)''', 1)

# Add right-side quest and tutorial guidance.
src = src.replace('var hint_label: Label', 'var hint_label: Label\nvar quest_hint_label: Label\nvar guide_hint_label: Label', 1)
ui_anchor = '\thint_label = hint\n'
ui_insert = '''\thint_label = hint
\tvar quest_panel := _panel(root, Vector2(0, 112), Vector2(238, 178))
\tquest_panel.anchor_left = 1.0
\tquest_panel.anchor_right = 1.0
\tquest_panel.offset_left = -248
\tquest_panel.offset_right = -10
\tquest_panel.offset_top = 82
\tquest_panel.offset_bottom = 260
\tvar quest_box := VBoxContainer.new()
\tquest_panel.add_child(quest_box)
\tvar quest_title := Label.new()
\tquest_title.text = "📜 今日目标"
\tquest_title.add_theme_color_override("font_color", Color("f0d69e"))
\tquest_title.add_theme_font_size_override("font_size", 16)
\tquest_box.add_child(quest_title)
\tquest_hint_label = Label.new()
\tquest_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
\tquest_hint_label.add_theme_font_size_override("font_size", 13)
\tquest_box.add_child(quest_hint_label)
\tvar guide_title := Label.new()
\tguide_title.text = "新手指引"
\tguide_title.add_theme_color_override("font_color", Color("9fd0b0"))
\tquest_box.add_child(guide_title)
\tguide_hint_label = Label.new()
\tguide_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
\tguide_hint_label.add_theme_font_size_override("font_size", 12)
\tquest_box.add_child(guide_hint_label)
'''
if ui_anchor not in src: raise SystemExit("UI hint anchor missing")
src = src.replace(ui_anchor, ui_insert, 1)
src = src.replace('\t_update_hud()\n\t_check_time_rollover()', '\t_update_hud()\n\t_update_quest_guide()\n\t_check_time_rollover()', 1)

# First-launch story: a two-page prologue before control is handed to the player.
src = src.replace('\t_load_game_if_exists()\n', '\t_load_game_if_exists()\n\t_show_prologue()\n', 1)
extra = '''
func _update_quest_guide() -> void:
\tif quest_hint_label == null or guide_hint_label == null:
\t\treturn
\tif quest_stage <= 0:
\t\tquest_hint_label.text = "主线·初来乍到\\n和街坊老周聊聊，打听县城里的工作机会。\\n\\n支线·熟悉街坊\\n向小芳问问供销社近况。"
\telif quest_stage == 1:
\t\tquest_hint_label.text = "主线·找份工作\\n去机械厂找王师傅，了解临时帮工的要求。\\n\\n支线·街坊闲谈\\n和陈大爷聊聊青河县的旧事。"
\telse:
\t\tquest_hint_label.text = "主线·站稳脚跟\\n继续完成机械厂工作，积累收入和经验。\\n\\n支线·经营生活\\n购买生活用品，照顾饥饿与心情。"
\tguide_hint_label.text = "左下摇杆移动；靠近人物后点互动。\\n长按奔跑消耗体力；背包查看物品。"

func _show_prologue() -> void:
\tgame_paused = true
\tmodal_layer.visible = true
\tfor child in modal_layer.get_children():
\t\tchild.queue_free()
\tvar shade := ColorRect.new()
\tshade.color = Color(0.035, 0.045, 0.04, 0.96)
\tshade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
\tmodal_layer.add_child(shade)
\tvar card := PanelContainer.new()
\tcard.anchor_left = 0.12
\tcard.anchor_right = 0.88
\tcard.anchor_top = 0.13
\tcard.anchor_bottom = 0.87
\tshade.add_child(card)
\tvar column := VBoxContainer.new()
\tcolumn.add_theme_constant_override("separation", 14)
\tcard.add_child(column)
\tvar title := Label.new()
\ttitle.text = "胡同里的春天 · 1982"
\ttitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
\ttitle.add_theme_font_size_override("font_size", 26)
\ttitle.add_theme_color_override("font_color", Color("f0d69e"))
\tcolumn.add_child(title)
\tvar picture := ColorRect.new()
\tpicture.custom_minimum_size = Vector2(0, 150)
\tpicture.color = Color("9a7958")
\tcolumn.add_child(picture)
\tvar story := Label.new()
\tstory.name = "PrologueText"
\tstory.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
\tstory.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
\tstory.add_theme_font_size_override("font_size", 17)
\tstory.text = "林建国，二十四岁。你在外地做临时工的活计结束了，手头只攒下二十元钱。家里来信说，青河县机械厂正在招临时帮工。你收拾起旧行李，坐了一夜慢车，终于在1982年3月1日清晨抵达青河县。\\n\\n陌生的街道、热气腾腾的早点摊，还有刚刚苏醒的小城——你决定从这里重新开始。"
\tcolumn.add_child(story)
\tvar hint := Label.new()
\thint.text = "先读完这段经历，再开始你的新生活。"
\thint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
\tcolumn.add_child(hint)
\tvar start := Button.new()
\tstart.text = "开始在青河县生活"
\tstart.custom_minimum_size = Vector2(0, 52)
\tstart.pressed.connect(func():
\t\tmodal_layer.visible = false
\t\tgame_paused = false
\t\t_say("青河县街道", "新的生活开始了。先去找老周打听工作吧。")
\t\t_show_toast("主线任务已更新")
\t)
\tcolumn.add_child(start)

func _rebuild_world_colliders() -> void:
\tfor old_body in get_tree().get_nodes_in_group("world_obstacles"):
\t\told_body.queue_free()
\tvar areas: Array[Rect2] = []
\tif current_zone == "factory":
\t\tareas = [Rect2(0, 0, 590, 235), Rect2(1120, 0, 552, 295), Rect2(1360, 500, 312, 300)]
\telif current_zone == "courtyard":
\t\tareas = [Rect2(28, 52, 272, 138), Rect2(540, 48, 268, 146), Rect2(270, 36, 295, 82), Rect2(390, 190, 30, 55)]
\telif current_zone == "market":
\t\tareas = [Rect2(16, 48, 259, 145), Rect2(560, 48, 260, 145), Rect2(55, 160, 110, 45), Rect2(235, 160, 110, 45), Rect2(550, 160, 110, 45), Rect2(720, 160, 110, 45)]
\telse:
\t\tareas = [Rect2(420, 35, 520, 300), Rect2(1030, 70, 390, 285), Rect2(0, 600, 430, 330), Rect2(520, 820, 900, 120)]
\tfor area in areas:
\t\tvar body := StaticBody2D.new()
\t\tbody.name = "WorldObstacle"
\t\tbody.add_to_group("world_obstacles")
\t\tbody.position = area.position + area.size * 0.5
\t\tvar shape_node := CollisionShape2D.new()
\t\tvar rect_shape := RectangleShape2D.new()
\t\trect_shape.size = area.size
\t\tshape_node.shape = rect_shape
\t\tbody.add_child(shape_node)
\t\tadd_child(body)

'''
src = src.replace('func _build_world() -> void:', extra + 'func _build_world() -> void:', 1)
src = src.replace('\t_say("青河县", "你来到了新的街区。四处走走，和街坊聊聊，看看这里有什么新鲜事。")', '\t_rebuild_world_colliders()\n\t_say("青河县", "你来到了新的街区。四处走走，和街坊聊聊，看看这里有什么新鲜事。")', 1)


# The earlier collision pass used axis-stepping. Replace it with CharacterBody2D physics.
src = src.replace('''\t\tvar movement := input_vec.normalized() * speed * delta
\t\tvar next_x := player.position + Vector2(movement.x, 0)
\t\tif not _is_blocked(next_x):
\t\t\tplayer.position.x = next_x.x
\t\tvar next_y := player.position + Vector2(0, movement.y)
\t\tif not _is_blocked(next_y):
\t\t\tplayer.position.y = next_y.y
\t\tplayer.velocity = movement / maxf(delta, 0.001)''', '''\t\tplayer.velocity = input_vec.normalized() * speed
\t\tplayer.move_and_slide()''')


# ===== Exact-anchor gameplay pass for the current source project =====
# The original project already uses CharacterBody2D, but its old point-test
# bypassed the collision solver. Keep the actual solver as the movement authority.
src = src.replace('''\t\tvar intended := player.position + input_vec.normalized() * (RUN_SPEED if running and stamina > 1.0 else WALK_SPEED) * delta
\t\tif not _is_blocked(intended):
\t\t\tplayer.velocity = input_vec.normalized() * speed
\t\t\tplayer.move_and_slide()
\t\telse:
\t\t\tplayer.velocity = Vector2.ZERO''', '''\t\tplayer.velocity = input_vec.normalized() * speed
\t\tplayer.move_and_slide()''', 1)

# Put solid bodies into the actual scene tree before player movement starts.
src = src.replace('''\ty_sort_enabled = true
\t_build_world()
\t_build_player()''', '''\ty_sort_enabled = true
\t_build_world()
\t_rebuild_world_colliders()
\t_build_player()''', 1)

# Give NPCs physical bodies so the player cannot walk through them.
src = src.replace('''\t\tnpc.add_child(shadow)
\t\tadd_child(npc)''', '''\t\tnpc.add_child(shadow)
\t\tvar npc_body := StaticBody2D.new()
\t\tnpc_body.name = "NPCPhysicalBody"
\t\tvar npc_shape := CollisionShape2D.new()
\t\tvar npc_capsule := CapsuleShape2D.new()
\t\tnpc_capsule.radius = 10.0
\t\tnpc_capsule.height = 30.0
\t\tnpc_shape.shape = npc_capsule
\t\tnpc_shape.position = Vector2(0, 3)
\t\tnpc_body.add_child(npc_shape)
\t\tnpc.add_child(npc_body)
\t\tadd_child(npc)''', 1)

# Quest and tutorial labels are attached to the real UI build method.

src = src.replace('''\troot.add_child(hint)
\thint_label = hint
\ttoast_label = Label.new()''', '''\troot.add_child(hint)
\thint_label = hint
\tvar quest_panel := _panel(root, Vector2(0, 112), Vector2(238, 188))
\tquest_panel.anchor_left = 1.0
\tquest_panel.anchor_right = 1.0
\tquest_panel.offset_left = -248
\tquest_panel.offset_right = -10
\tquest_panel.offset_top = 82
\tquest_panel.offset_bottom = 270
\tvar quest_box := VBoxContainer.new()
\tquest_panel.add_child(quest_box)
\tvar quest_title := Label.new()
\tquest_title.text = "📜 今日目标"
\tquest_title.add_theme_color_override("font_color", Color("f0d69e"))
\tquest_box.add_child(quest_title)
\tquest_hint_label = Label.new()
\tquest_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
\tquest_hint_label.add_theme_font_size_override("font_size", 13)
\tquest_box.add_child(quest_hint_label)
\tvar guide_title := Label.new()
\tguide_title.text = "新手指引"
\tguide_title.add_theme_color_override("font_color", Color("9fd0b0"))
\tquest_box.add_child(guide_title)
\tguide_hint_label = Label.new()
\tguide_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
\tguide_hint_label.add_theme_font_size_override("font_size", 12)
\tquest_box.add_child(guide_hint_label)
\ttoast_label = Label.new()''', 1)

# Add the story overlay only after save data has been restored.
src = src.replace('''\t_load_game_if_exists()

func _build_world() -> void:''', '''\t_load_game_if_exists()
\t_show_prologue()

func _build_world() -> void:''', 1)

# Keep the quest panel refreshed as the day and mission state change.
src = src.replace('''\t_update_hud()
\t_check_time_rollover()''', '''\t_update_hud()
\t_update_quest_guide()
\t_check_time_rollover()''', 1)

extra = '''
func _update_quest_guide() -> void:
\tif quest_hint_label == null or guide_hint_label == null:
\t\treturn
\tif quest_stage <= 0:
\t\tquest_hint_label.text = "主线·初来乍到\\n和街坊老周聊聊，打听县城里的工作机会。\\n\\n支线·熟悉街坊\\n向小芳问问供销社近况。"
\telif quest_stage == 1:
\t\tquest_hint_label.text = "主线·找份工作\\n去机械厂找王师傅，了解临时帮工的要求。\\n\\n支线·街坊闲谈\\n和陈大爷聊聊青河县的旧事。"
\telse:
\t\tquest_hint_label.text = "主线·站稳脚跟\\n继续完成机械厂工作，积累收入和经验。\\n\\n支线·经营生活\\n购买生活用品，照顾饥饿与心情。"
\tguide_hint_label.text = "左下摇杆移动；靠近人物后点击互动。\\n长按奔跑消耗体力；注意饥饿和休息。"

func _show_prologue() -> void:
\tgame_paused = true
\tmodal_layer.visible = true
\tfor child in modal_layer.get_children():
\t\tchild.queue_free()
\tvar shade := ColorRect.new()
\tshade.color = Color(0.035, 0.045, 0.04, 0.96)
\tshade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
\tmodal_layer.add_child(shade)
\tvar card := PanelContainer.new()
\tcard.anchor_left = 0.12
\tcard.anchor_right = 0.88
\tcard.anchor_top = 0.13
\tcard.anchor_bottom = 0.87
\tshade.add_child(card)
\tvar column := VBoxContainer.new()
\tcolumn.add_theme_constant_override("separation", 14)
\tcard.add_child(column)
\tvar title := Label.new()
\ttitle.text = "胡同里的春天 · 1982"
\ttitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
\ttitle.add_theme_font_size_override("font_size", 26)
\ttitle.add_theme_color_override("font_color", Color("f0d69e"))
\tcolumn.add_child(title)
\tvar story := Label.new()
\tstory.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
\tstory.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
\tstory.add_theme_font_size_override("font_size", 17)
\tstory.text = "林建国，二十四岁。你在外地做临时工的活计结束了，手头只攒下二十元钱。家里来信说，青河县机械厂正在招临时帮工。你收拾起旧行李，坐了一夜慢车，终于在1982年3月1日清晨抵达青河县。\\n\\n陌生的街道、热气腾腾的早点摊，还有刚刚苏醒的小城——你决定从这里重新开始。"
\tcolumn.add_child(story)
\tvar hint := Label.new()
\thint.text = "读完人物经历后，点击下方按钮开始游戏。"
\thint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
\tcolumn.add_child(hint)
\tvar start := Button.new()
\tstart.text = "开始在青河县生活"
\tstart.custom_minimum_size = Vector2(0, 52)
\tstart.pressed.connect(func():
\t\tmodal_layer.visible = false
\t\tgame_paused = false
\t\t_say("青河县街道", "新的生活开始了。先去找老周打听工作吧。")
\t\t_show_toast("主线任务已更新")
\t)
\tcolumn.add_child(start)

func _rebuild_world_colliders() -> void:
\tfor old_body in get_tree().get_nodes_in_group("generated_world_collider"):
\t\told_body.queue_free()
\tvar areas: Array[Rect2] = [
\t\tRect2(420, 35, 520, 300),
\t\tRect2(1030, 70, 390, 285),
\t\tRect2(0, 600, 430, 330),
\t\tRect2(520, 820, 900, 120)
\t]
\tfor area in areas:
\t\tvar body := StaticBody2D.new()
\t\tbody.name = "WorldObstacle"
\t\tbody.add_to_group("generated_world_collider")
\t\tbody.position = area.position + area.size * 0.5
\t\tvar shape_node := CollisionShape2D.new()
\t\tvar rect_shape := RectangleShape2D.new()
\t\trect_shape.size = area.size
\t\tshape_node.shape = rect_shape
\t\tbody.add_child(shape_node)
\t\tadd_child(body)

'''
src = src.replace('func _build_world() -> void:', extra + 'func _build_world() -> void:', 1)


# Rebuild the correct obstacle set whenever the player changes between street and factory.
src = src.replace('''\tworld_sprite.texture = FACTORY_TEX
\tplayer.position = Vector2(835, 760)''', '''\tworld_sprite.texture = FACTORY_TEX
\t_rebuild_world_colliders()
\tplayer.position = Vector2(835, 760)''', 1)
src = src.replace('''\tworld_sprite.texture = WORLD_TEX
\tplayer.position = Vector2(1570, 470)''', '''\tworld_sprite.texture = WORLD_TEX
\t_rebuild_world_colliders()
\tplayer.position = Vector2(1570, 470)''', 1)
# Factory foreman is also a solid character, not a walk-through decoration.
src = src.replace('''\tforeman.add_child(sprite)
\tadd_child(foreman)''', '''\tforeman.add_child(sprite)
\tvar foreman_body := StaticBody2D.new()
\tvar foreman_shape := CollisionShape2D.new()
\tvar foreman_capsule := CapsuleShape2D.new()
\tforeman_capsule.radius = 10.0
\tforeman_capsule.height = 30.0
\tforeman_shape.shape = foreman_capsule
\tforeman_body.add_child(foreman_shape)
\tforeman.add_child(foreman_body)
\tadd_child(foreman)''', 1)



# Keep physical collision geometry aligned with the active explorable zone.
# These are walk-blocking building/stall footprints, not broad invisible walls.
_zone_collider_patch = r"""
const NPC_NAV_CELL_SIZE: float = 32.0
var npc_navigation_grid: AStarGrid2D

func _rebuild_npc_navigation_grid(areas: Array[Rect2]) -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, ceili(WORLD_SIZE.x / NPC_NAV_CELL_SIZE), ceili(WORLD_SIZE.y / NPC_NAV_CELL_SIZE))
	grid.cell_size = Vector2(NPC_NAV_CELL_SIZE, NPC_NAV_CELL_SIZE)
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in range(grid.region.position.y, grid.region.position.y + grid.region.size.y):
		for x in range(grid.region.position.x, grid.region.position.x + grid.region.size.x):
			var center := Vector2((float(x) + 0.5) * NPC_NAV_CELL_SIZE, (float(y) + 0.5) * NPC_NAV_CELL_SIZE)
			for area in areas:
				if area.has_point(center):
					grid.set_point_solid(Vector2i(x, y), true)
					break
	npc_navigation_grid = grid

func _nearest_walkable_nav_cell(world_position: Vector2) -> Vector2i:
	if npc_navigation_grid == null:
		return Vector2i(-1, -1)
	var raw := Vector2i(
		clampi(int(floor(world_position.x / NPC_NAV_CELL_SIZE)), 0, npc_navigation_grid.region.size.x - 1),
		clampi(int(floor(world_position.y / NPC_NAV_CELL_SIZE)), 0, npc_navigation_grid.region.size.y - 1)
	)
	if not npc_navigation_grid.is_point_solid(raw):
		return raw
	for radius in range(1, 10):
		var best := Vector2i(-1, -1)
		var best_distance := INF
		for y in range(raw.y - radius, raw.y + radius + 1):
			for x in range(raw.x - radius, raw.x + radius + 1):
				if abs(x - raw.x) != radius and abs(y - raw.y) != radius:
					continue
				var candidate := Vector2i(x, y)
				if not npc_navigation_grid.is_in_boundsv(candidate) or npc_navigation_grid.is_point_solid(candidate):
					continue
				var distance := Vector2(candidate - raw).length_squared()
				if distance < best_distance:
					best = candidate
					best_distance = distance
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)

func _build_npc_nav_path(from_position: Vector2, to_position: Vector2) -> PackedVector2Array:
	if npc_navigation_grid == null:
		return PackedVector2Array()
	var start_cell := _nearest_walkable_nav_cell(from_position)
	var end_cell := _nearest_walkable_nav_cell(to_position)
	if start_cell.x < 0 or end_cell.x < 0:
		return PackedVector2Array()
	var points: PackedVector2Array = npc_navigation_grid.get_point_path(start_cell, end_cell)
	return points

func _rebuild_world_colliders() -> void:
	for old_body in get_tree().get_nodes_in_group("generated_world_collider"):
		old_body.queue_free()
	var areas: Array[Rect2] = []
	match current_zone:
		"factory":
			areas = [
				Rect2(0, 0, 1672, 336),
				Rect2(0, 676, 1672, 18),
				Rect2(0, 0, 34, 694), Rect2(1638, 0, 34, 694),
				Rect2(303, 312, 252, 146),
				Rect2(1100, 316, 396, 118),
				Rect2(40, 424, 326, 160)
			]
		"courtyard":
			areas = [
				Rect2(0, 0, 1672, 352),
				Rect2(0, 676, 1672, 18),
				Rect2(0, 0, 34, 694), Rect2(1638, 0, 34, 694),
				Rect2(1280, 312, 366, 266),
				Rect2(106, 541, 219, 106)
			]
		"market":
			areas = [
				Rect2(0, 0, 1672, 478),
				Rect2(0, 676, 1672, 18),
				Rect2(0, 0, 34, 694), Rect2(1638, 0, 34, 694)
			]
		"school":
			areas = [
				Rect2(0, 0, 1672, 338),
				Rect2(0, 676, 1672, 18),
				Rect2(0, 0, 34, 694), Rect2(1638, 0, 34, 694),
				Rect2(760, 308, 262, 130),
				Rect2(0, 516, 229, 182),
				Rect2(1460, 516, 224, 182)
			]
		_:
			areas = [
				Rect2(0, 0, 600, 365),
				Rect2(600, 0, 280, 330),
				Rect2(880, 0, 270, 365),
				Rect2(1150, 0, 220, 335),
				Rect2(1370, 0, 302, 365),
				Rect2(0, 676, 1672, 18),
				Rect2(0, 0, 34, 694), Rect2(1638, 0, 34, 694),
				Rect2(13, 326, 239, 148),
				Rect2(328, 346, 89, 103),
				Rect2(373, 286, 164, 98),
				Rect2(968, 306, 174, 98),
				Rect2(1388, 316, 119, 88),
				Rect2(1183, 536, 334, 166),
				Rect2(0, 576, 589, 122),
				Rect2(548, 571, 154, 127),
				Rect2(673, 536, 474, 162),
				Rect2(173, 343, 84, 84),
				Rect2(1045, 300, 60, 60),
				Rect2(1480, 355, 60, 60),
				Rect2(1523, 415, 64, 64),
				Rect2(1148, 666, 44, 44)
			]
	for area in areas:
		var body := StaticBody2D.new()
		body.name = "WorldObstacle"
		body.add_to_group("generated_world_collider")
		body.position = area.position + area.size * 0.5
		var shape_node := CollisionShape2D.new()
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = area.size
		shape_node.shape = rect_shape
		body.add_child(shape_node)
		add_child(body)
	_rebuild_npc_navigation_grid(areas)
	# A zone change rebuilds the grid; force every visible NPC to calculate a fresh route.
	for npc in npc_nodes:
		npc.set_meta("activity_key", "")
"""
src, _collider_patch_count = re.subn(
    r'(?ms)^func _rebuild_world_colliders\(\) -> void:.*?(?=^func |\Z)',
    lambda _m: _zone_collider_patch,
    src,
    count=1
)
if _collider_patch_count != 1:
    raise SystemExit("Could not replace world collider builder safely.")


# Give each named resident a time-of-day routine instead of random wandering all day.
_npc_schedule_code = r"""
const NPC_SCHEDULE_SCRIPT = preload("res://scripts/systems/npc_schedule.gd")
const NPC_ACTIVITY_CATALOG = preload("res://scripts/systems/npc_activity_catalog.gd")
const STRIDE_SYNC_SCRIPT = preload("res://scripts/systems/stride_sync.gd")
var npc_schedule_resolver = NPC_SCHEDULE_SCRIPT.new()
# Stride-sync state for the player: accumulated travel distance (px) driving
# walk frames, plus the last observed player position. See stride_sync.gd.
var _player_stride_distance := 0.0
var _player_stride_last_pos := Vector2.ZERO
var _player_stride_pos_valid := false
# 1982-03-01 is Monday; advance the weekday as the in-game clock crosses midnight.
var npc_schedule_weekday: int = 1
var npc_schedule_last_minute: int = -1

func _load_npc_daily_schedule(npc_name: String) -> Array[Dictionary]:
	var id_by_name := {
		"王大爷": "wang", "方婶": "fang", "小明": "xiaoming",
		"赵师傅": "zhao", "刘大爷": "laoliu"
	}
	var npc_id: String = str(id_by_name.get(npc_name, ""))
	if npc_id.is_empty():
		return []
	var file := FileAccess.open("res://data/npcs/major_npcs.json", FileAccess.READ)
	if file == null:
		push_warning("Major NPC schedule data is unavailable.")
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return []
	for entry in parsed.get("npcs", []):
		if str(entry.get("id", "")) == npc_id:
			var result: Array[Dictionary] = []
			for item in entry.get("schedule", []):
				if item is Dictionary:
					result.append(item.duplicate(true))
			return result
	return []

func _npc_position_for_location(location: String, home: Vector2) -> Vector2:
	match current_zone:
		"courtyard":
			var courtyard_points := {
				"courtyard": Vector2(470, 390),
				"courtyard_wang_home": Vector2(650, 270),
				"courtyard_fang_home": Vector2(300, 360),
				"courtyard_xiaoming_home": Vector2(600, 390),
				"courtyard_chess_corner": Vector2(650, 390)
			}
			return courtyard_points.get(location, home)
		"street":
			if location == "old_street":
				return Vector2(930, 475)
			return home
		"school":
			if location == "school" or location.begins_with("courtyard"):
				return Vector2(1010, 500)
			return home
		"factory":
			var factory_points := {
				"factory_residential_block": Vector2(470, 420),
				"factory_workshop": Vector2(1510, 520),
				"factory_canteen": Vector2(1200, 520)
			}
			return factory_points.get(location, home)
		"market":
			if location == "market":
				return Vector2(420, 410)
			if location == "market_residential_lane":
				return Vector2(100, 400)
			return home
	return home

func _npc_idle_animation_for_activity(activity_name: String) -> String:
	return NPC_ACTIVITY_CATALOG.facing_animation(activity_name)

func _sync_player_stride() -> void:
	# The base project picks player_anim's animation elsewhere; this hook only
	# advances the walk frame from the distance actually travelled this frame.
	# Stopping (animation back to a non-walk one) clears the accumulated
	# distance so the next step starts from the neutral frame, while changing
	# direction mid-walk keeps the distance and therefore the phase.
	if player == null or player_anim == null or player_anim.sprite_frames == null:
		return
	var current_pos: Vector2 = player.position
	if not _player_stride_pos_valid:
		_player_stride_last_pos = current_pos
		_player_stride_pos_valid = true
		return
	var travelled := current_pos.distance_to(_player_stride_last_pos)
	_player_stride_last_pos = current_pos
	var current_animation := String(player_anim.animation)
	if current_animation.begins_with("walk_"):
		if travelled > 0.001:
			_player_stride_distance += travelled
			player_anim.frame = STRIDE_SYNC_SCRIPT.frame_index(_player_stride_distance, player_anim.sprite_frames.get_frame_count(current_animation))
		# Freeze on the distance-driven frame; if the player is pushing
		# against an obstacle (no travel), the frame must not advance.
		player_anim.pause()
	else:
		_player_stride_distance = 0.0

func _update_npc_ai(delta: float) -> void:
	_sync_player_stride()
	var resolver = npc_schedule_resolver
	var minute_of_day: int = posmod(int(minutes), 1440)
	if npc_schedule_last_minute >= 0 and npc_schedule_last_minute - minute_of_day > 720:
		npc_schedule_weekday = (npc_schedule_weekday + 1) % 7
	npc_schedule_last_minute = minute_of_day
	var weekday: int = npc_schedule_weekday
	for npc in npc_nodes:
		if not npc.visible:
			continue
		var home: Vector2 = npc.get_meta("origin", npc.position)
		var schedule: Array[Dictionary] = npc.get_meta("daily_schedule", [])
		var fallback := {"location": "", "activity": "stay_nearby"}
		var activity: Dictionary = resolver.resolve_activity(schedule, minute_of_day, weekday, "spring", "clear", fallback)
		var location: String = str(activity.get("location", ""))
		var anchor: Vector2 = _npc_position_for_location(location, home)
		var activity_name: String = str(activity.get("activity", "stay_nearby"))
		var activity_key: String = location + ":" + activity_name
		var activity_label := npc.get_node_or_null("ActivityLabel") as Label
		if str(npc.get_meta("activity_key", "")) != activity_key:
			npc.set_meta("activity_key", activity_key)
			npc.set_meta("activity_name", activity_name)
			npc.set_meta("schedule_anchor", anchor)
			npc.set_meta("nav_path", _build_npc_nav_path(npc.position, anchor))
			npc.set_meta("nav_path_index", 0)
			npc.set_meta("route_blocked", false)
			if activity_label != null:
				activity_label.text = NPC_ACTIVITY_CATALOG.activity_label(activity_name)
				activity_label.visible = not activity_label.text.is_empty()
				npc.set_meta("activity_label_timer", 2.8)
		if activity_label != null and activity_label.visible:
			var label_timer: float = float(npc.get_meta("activity_label_timer", 0.0)) - delta
			npc.set_meta("activity_label_timer", label_timer)
			if label_timer <= 0.0:
				activity_label.visible = false
		var path: PackedVector2Array = npc.get_meta("nav_path", PackedVector2Array())
		var path_index: int = int(npc.get_meta("nav_path_index", 0))
		while path_index < path.size() and npc.position.distance_to(path[path_index]) < 7.0:
			path_index += 1
		npc.set_meta("nav_path_index", path_index)
		var sprite := npc.get_child(0) as AnimatedSprite2D
		if path_index < path.size():
			var next_point: Vector2 = path[path_index]
			var movement: Vector2 = next_point - npc.position
			var position_before: Vector2 = npc.position
			npc.position = npc.position.move_toward(next_point, 24.0 * delta)
			npc.position.x = clampf(npc.position.x, 24.0, WORLD_SIZE.x - 24.0)
			npc.position.y = clampf(npc.position.y, 150.0, WORLD_SIZE.y - 28.0)
			# Stride sync (anti foot-sliding): the walk frame advances only
			# with the distance actually travelled, one frame per
			# STRIDE_PX_PER_FRAME pixels, instead of the fixed 7 fps rate
			# baked into the SpriteFrames. Changing direction keeps the
			# accumulated distance, so the phase is not reset mid-stride.
			var stride_distance: float = float(npc.get_meta("stride_distance", 0.0)) + npc.position.distance_to(position_before)
			npc.set_meta("stride_distance", stride_distance)
			var walk_animation := "walk_down"
			if absf(movement.x) > absf(movement.y):
				walk_animation = "walk_right" if movement.x >= 0 else "walk_left"
			else:
				walk_animation = "walk_down" if movement.y >= 0 else "walk_up"
			if sprite.animation != walk_animation:
				sprite.animation = walk_animation
			sprite.frame = STRIDE_SYNC_SCRIPT.frame_index(stride_distance, sprite.sprite_frames.get_frame_count(walk_animation))
			sprite.pause()
		else:
			var idle_animation := _npc_idle_animation_for_activity(str(npc.get_meta("activity_name", "")))
			var was_walking := sprite.animation != idle_animation
			if sprite.animation != idle_animation or sprite.is_playing():
				sprite.play(idle_animation)
				if idle_animation != "idle":
					sprite.stop()
			if was_walking:
				# Stopped: return to the neutral frame and clear the stride
				# phase so the next departure starts from the neutral frame.
				npc.set_meta("stride_distance", 0.0)
				sprite.frame = 0
"""
src, _npc_schedule_count = re.subn(
    r'(?ms)^func _update_npc_ai\(delta: float\) -> void:.*?(?=^func |\Z)',
    lambda _m: _npc_schedule_code,
    src,
    count=1
)
if _npc_schedule_count != 1:
    raise SystemExit("Could not replace NPC routine safely.")

# Remove the temporary factory foreman when leaving, avoiding invisible stale NPCs
# and duplicate foremen after repeated visits.
_leave_factory_patch = '''func _leave_factory() -> void:
	current_zone = "street"
	world_sprite.texture = WORLD_TEX
	player.position = Vector2(1570, 470)
	for npc in npc_nodes:
		if npc.name == "赵班长":
			npc.queue_free()
			npc_nodes.erase(npc)
		else:
			npc.visible = true
	camera.limit_right = int(WORLD_SIZE.x)
	camera.limit_bottom = int(WORLD_SIZE.y)
	_rebuild_world_colliders()
	_say("青河县主街", "你回到了县城主街。街坊们仍在忙碌，集市上叫卖声不断。")
'''
src, _leave_factory_count = re.subn(
    r'(?ms)^func _leave_factory\(\) -> void:.*?(?=^func |\Z)',
    lambda _m: _leave_factory_patch,
    src,
    count=1
)
if _leave_factory_count != 1:
    raise SystemExit("Could not replace factory exit safely.")

# Replace the prototype cast with the authored residents whose schedules and stories are data-driven.
_npc_defs_patch = '''var npc_defs := [
	{"name":"王大爷", "job":"退休工人", "pos":Vector2(930, 475), "tint":Color(0.78,0.70,0.57), "schedule":"wang", "lines":["棋盘就在这儿。你要是不赶时间，陪我坐一会儿。"]},
	{"name":"方婶", "job":"街坊邻居", "pos":Vector2(510, 465), "tint":Color(0.82,0.66,0.58), "schedule":"fang", "lines":["刚忙完手头的活。进屋坐坐吧，水还热着。"]},
	{"name":"小明", "job":"街坊家的孩子", "pos":Vector2(1150, 500), "tint":Color(0.55,0.68,0.82), "schedule":"xiaoming", "lines":["你来啦！我刚才在院子里转了一圈。"]},
	{"name":"赵师傅", "job":"国营机械厂老工人", "pos":Vector2(1280, 470), "tint":Color(0.55,0.68,0.76), "schedule":"zhao", "lines":["做事别毛躁。先看清楚问题，再动手。"]},
	{"name":"刘大爷", "job":"自由市场摊主", "pos":Vector2(1430, 500), "tint":Color(0.76,0.63,0.46), "schedule":"laoliu", "lines":["看看有什么需要的？熟客我给你算实在价。"]}
]
'''
src, _npc_defs_count = re.subn(r'(?ms)^var npc_defs := \[.*?^\]', lambda _m: _npc_defs_patch, src, count=1)
if _npc_defs_count != 1:
    raise SystemExit('Could not replace prototype NPC cast with authored residents.')
src = src.replace('var relationships: Dictionary = {"小芳": 0, "老周": 0, "王师傅": 0, "陈大爷": 0, "赵班长": 0}', 'var relationships: Dictionary = {"王大爷": 0, "方婶": 0, "小明": 0, "赵师傅": 0, "刘大爷": 0}\nvar recorded_memories: Array[Dictionary] = []')
src = src.replace('const NPC_ACTIVITY_CATALOG = preload("res://scripts/systems/npc_activity_catalog.gd")', 'const NPC_ACTIVITY_CATALOG = preload("res://scripts/systems/npc_activity_catalog.gd")\nconst NPC_INTERACTION_CATALOG = preload("res://scripts/systems/npc_interaction_catalog.gd")\nconst RELATIONSHIP_MODEL_SCRIPT = preload("res://scripts/systems/relationship_model.gd")\nvar relationship_model = RELATIONSHIP_MODEL_SCRIPT.new()')


# Connect the authored resident data to the actual first-version interaction loop.
def _replace_generated_function(source, function_name, replacement):
    pattern = rf"(?ms)^func {re.escape(function_name)}\(.*?(?=^func |\Z)"
    updated, count = re.subn(pattern, lambda _m: replacement.strip() + "\n", source, count=1)
    if count != 1:
        raise SystemExit(f"Could not replace generated function: {function_name}")
    return updated

_interact_runtime = r'''func _interact() -> void:
	var npc := _nearest_npc()
	if npc != null:
		current_npc = npc
		var def: Dictionary = npc.get_meta("definition", {})
		var npc_name: String = str(def.get("name", npc.name))
		var id_by_name := {"王大爷":"wang", "方婶":"fang", "小明":"xiaoming", "赵师傅":"zhao", "刘大爷":"laoliu"}
		var npc_id: String = str(id_by_name.get(npc_name, ""))
		var first_meeting := int(relationships.get(npc_name, 0)) <= 0
		var activity_name: String = str(npc.get_meta("activity_name", "default"))
		var interaction: Dictionary = NPC_INTERACTION_CATALOG.get_interaction(npc_id, activity_name, first_meeting)
		if interaction.is_empty():
			interaction = NPC_INTERACTION_CATALOG.get_interaction(npc_id, "default", first_meeting)
		if interaction.is_empty():
			_say(npc_name, "对方暂时没有想说的话。")
			return
		_say(npc_name + " · " + str(def.get("job", "街坊")), str(interaction.get("text", "")))
		var world_day_id: int = year * 10000 + month * 100 + day
		if first_meeting:
			relationships[npc_name] = 1
			var memory_id: String = str(interaction.get("memory_id", ""))
			relationship_model.apply_interaction(npc_id, "first_meeting", 1.0, memory_id, world_day_id)
			if not memory_id.is_empty():
				var already_recorded := false
				for memory in recorded_memories:
					if str(memory.get("id", "")) == memory_id:
						already_recorded = true
						break
				if not already_recorded:
					recorded_memories.append({
						"id": memory_id,
						"title": "初识" + npc_name,
						"description": str(interaction.get("text", "")),
						"day": day,
						"month": month,
						"year": year,
						"zone": current_zone
					})
					_show_toast("记忆册新增：初识" + npc_name)
		else:
			var relationship_record: Dictionary = relationship_model.get_relationship(npc_id)
			if int(relationship_record.get("last_interaction_day", -1)) != world_day_id:
				relationship_model.apply_interaction(npc_id, "conversation", 1.0, "", world_day_id)
			if relationships.get("王大爷", 0) > 0 and relationships.get("方婶", 0) > 0 and relationships.get("刘大爷", 0) > 0:
				quest_stage = maxi(quest_stage, 1)
			if npc_name == "赵师傅":
				quest_stage = maxi(quest_stage, 2)
		_update_quest_guide()
		return
	if current_zone == "factory":
		if player.position.distance_to(Vector2(950, 620)) < 145:
			_leave_factory()
		else:
			_say("青河机械厂", "车间里机器轰鸣。走近赵师傅，和他聊聊今天的活儿。")
	elif current_zone == "street":
		if player.position.distance_to(Vector2(690, 300)) < 190:
			_open_shop()
		elif player.position.distance_to(Vector2(1180, 300)) < 170:
			_say("百货商店", "柜台里摆着布料、暖水瓶、搪瓷盆和日用品。店员正在整理货架。")
		elif player.position.distance_to(Vector2(1370, 540)) < 190:
			_open_market()
		elif player.position.distance_to(Vector2(1570, 470)) < 180:
			_enter_factory()
		else:
			_say("提示", "附近没有可以互动的人或商铺。走近一些再试试。")
	elif current_zone == "courtyard":
		if player.position.distance_to(Vector2(650, 390)) < 150:
			_say("院里的棋桌", "石桌上摆着一副旧象棋。棋子被摸得发亮，像是有很多人曾在这里坐过。")
		elif player.position.distance_to(Vector2(404, 220)) < 130:
			_say("居民大院", "晾衣绳轻轻晃着，水龙头滴答作响。院子里有种熟悉的烟火气。")
		else:
			_say("居民大院", "院里有人家正在做饭，远处传来收音机的声音。")
	elif current_zone == "market":
		if player.position.distance_to(Vector2(420, 410)) < 230:
			_open_market()
		else:
			_say("县城集市", "摊贩们正忙着招呼客人，空气里混着蔬菜和煤炉的味道。")
	elif current_zone == "school":
		_say("青河县学校", "下课铃声刚刚响过，操场上还有孩子们的说笑声。")
'''

_enter_factory_runtime = r'''func _enter_factory() -> void:
	if current_zone != "street":
		return
	current_zone = "factory"
	world_sprite.texture = FACTORY_TEX
	player.position = Vector2(950, 452)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WORLD_SIZE.x)
	camera.limit_bottom = int(WORLD_SIZE.y)
	for npc in npc_nodes:
		npc.visible = npc.name == "赵师傅"
		if npc.name == "赵师傅":
			npc.position = Vector2(1010, 405)
			npc.set_meta("activity_key", "")
	_rebuild_world_colliders()
	_say("青河机械厂", "你走进了机械厂大门。赵师傅正在车间门口检查工具。")
	_show_toast("新区域：青河机械厂")
'''

_leave_factory_runtime = r'''func _leave_factory() -> void:
	current_zone = "street"
	world_sprite.texture = WORLD_TEX
	player.position = Vector2(1570, 470)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WORLD_SIZE.x)
	camera.limit_bottom = int(WORLD_SIZE.y)
	for npc in npc_nodes:
		npc.visible = true
		npc.position = npc.get_meta("origin", npc.position)
		npc.set_meta("activity_key", "")
	_rebuild_world_colliders()
	_say("青河县主街", "你回到了县城主街。街坊们仍在忙碌，集市上叫卖声不断。")
'''

_work_runtime = r'''func _work() -> void:
	if int(relationships.get("赵师傅", 0)) <= 0:
		_say("生活", "你还没有在厂里认识人。先去机械厂找赵师傅聊聊。")
		_close_modal()
		return
	if current_zone != "factory":
		_say("赵师傅", "想接厂里的零工，先到机械厂来找我。")
		_close_modal()
		return
	if minutes < 420.0 or minutes > 1020.0:
		_say("赵师傅", "现在不是上工时间。早上七点到下午五点之间再来吧。")
		_close_modal()
		return
	if factory_shift_done:
		_say("赵师傅", "今天的活已经干完了，明天再来吧。")
		_close_modal()
		return
	minutes += 180.0
	cash += 2.50
	factory_shift_done = true
	var work_day_id: int = year * 10000 + month * 100 + day
	relationship_model.apply_interaction("zhao", "kept_promise", 1.0, "zhao_first_shift", work_day_id)
	var shift_memory_exists := false
	for memory in recorded_memories:
		if str(memory.get("id", "")) == "zhao_first_shift":
			shift_memory_exists = true
			break
	if not shift_memory_exists:
		recorded_memories.append({
			"id": "zhao_first_shift",
			"title": "在机械厂挣到第一份工钱",
			"description": "赵师傅把两块五工钱交到你手里。你第一次觉得，自己在清河的日子开始有了着落。",
			"day": day,
			"month": month,
			"year": year,
			"zone": "factory"
		})
	stamina = maxf(8.0, stamina - 28.0)
	hunger = minf(100.0, hunger + 12.0)
	_say("赵师傅", "今天干得不错，这是两块五工钱。工具记得归位，明天还可以接着来。")
	_show_toast("机械厂零工完成：+¥2.50")
	_update_hud()
	_update_quest_guide()
	_close_modal()
'''

_quest_guide_runtime = r'''func _update_quest_guide() -> void:
	if quest_hint_label == null or guide_hint_label == null:
		return
	if int(relationships.get("王大爷", 0)) <= 0 or int(relationships.get("方婶", 0)) <= 0:
		quest_hint_label.text = "主线·初来乍到\n去居民大院认识王大爷和方婶，听听街坊们的近况。\n\n支线·熟悉清河\n有空去集市找刘大爷聊聊。"
	elif int(relationships.get("刘大爷", 0)) <= 0:
		quest_hint_label.text = "主线·街坊邻里\n去县城集市认识刘大爷，了解清河的日常。"
	elif int(relationships.get("赵师傅", 0)) <= 0:
		quest_hint_label.text = "主线·厂区的故事\n前往青河机械厂，认识赵师傅，问问临时帮工的事。"
	elif not factory_shift_done:
		quest_hint_label.text = "主线·站稳脚跟\n在机械厂生活菜单中接一份零工，挣到第一笔工钱。"
	else:
		quest_hint_label.text = "主线·新的日子\n今天的零工已经完成。回到街坊中生活，继续认识清河的人。"
	guide_hint_label.text = "左下摇杆移动；靠近人物后点击互动。\n右下按钮可打开地图、背包、生活菜单和记忆册。"
'''

_quest_log_runtime = r'''func _open_quest_log() -> void:
	_show_modal("人生任务 · 1982年春")
	var box := _modal_box()
	var entries := [
		"主线：在青河县安顿下来。",
		"① 认识王大爷：%s" % ("已完成" if int(relationships.get("王大爷", 0)) > 0 else "未完成"),
		"② 认识方婶：%s" % ("已完成" if int(relationships.get("方婶", 0)) > 0 else "未完成"),
		"③ 认识刘大爷：%s" % ("已完成" if int(relationships.get("刘大爷", 0)) > 0 else "未完成"),
		"④ 在机械厂认识赵师傅：%s" % ("已完成" if int(relationships.get("赵师傅", 0)) > 0 else "未完成"),
		"⑤ 完成一次机械厂零工：%s" % ("已完成" if factory_shift_done else "未完成"),
		"记忆册：已记录 %d 段生活片段。" % recorded_memories.size()
	]
	for entry in entries:
		var label := Label.new()
		label.text = entry
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
	_add_modal_close(box)
'''

_memory_book_runtime = r'''func _open_memory_book() -> void:
	_show_modal("记忆册 · 平凡日子里的相遇")
	var box := _modal_box()
	if recorded_memories.is_empty():
		var empty_label := Label.new()
		empty_label.text = "这里还空着。去认识街坊、一起做些事情，生活会慢慢留下值得记住的片段。"
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(empty_label)
	else:
		for memory in recorded_memories:
			var entry := VBoxContainer.new()
			box.add_child(entry)
			var title := Label.new()
			title.text = str(memory.get("title", "一段日子"))
			title.add_theme_color_override("font_color", Color("efce68"))
			entry.add_child(title)
			var date_label := Label.new()
			date_label.text = "%d年%d月%d日" % [int(memory.get("year", year)), int(memory.get("month", month)), int(memory.get("day", day))]
			entry.add_child(date_label)
			var body := Label.new()
			body.text = str(memory.get("description", ""))
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			entry.add_child(body)
	_add_modal_close(box)
'''


_open_nearby_store_runtime = r'''func _open_nearby_store() -> void:
	if current_zone == "market":
		_open_market()
		return
	if current_zone == "factory":
		if player.position.distance_to(Vector2(950, 620)) < 145:
			_leave_factory()
		else:
			_say("机械厂", "这里是生产区域。走近赵师傅，和他商量今天的工作。")
		return
	if player.position.distance_to(Vector2(690, 300)) < 220:
		_open_shop()
	elif player.position.distance_to(Vector2(1370, 540)) < 220:
		_open_market()
	elif player.position.distance_to(Vector2(1180, 300)) < 210:
		_say("百货商店", "店员正在整理柜台。百货商品目录会在后续版本开放。")
	elif player.position.distance_to(Vector2(1570, 470)) < 180:
		_enter_factory()
	else:
		_say("提示", "走近供销社、集市或机械厂入口，再打开商店 / 互动。")
'''

_life_menu_runtime = r'''func _open_life_menu() -> void:
	_show_modal("生活安排")
	var box := _modal_box()
	var actions := [
		["吃饭（街边面摊）· ¥0.30", func(): _eat_meal()],
		["休息一会儿 · 恢复体力", func(): _rest()],
		["去机械厂打零工 · ¥2.50", func(): _work()],
		["回家睡觉 · 推进到次日", func(): _sleep()]
	]
	for action in actions:
		var button := Button.new()
		button.text = action[0]
		button.pressed.connect(action[1])
		box.add_child(button)
	var relationship_button := Button.new()
	relationship_button.text = "查看街坊关系"
	relationship_button.pressed.connect(_open_relationships)
	box.add_child(relationship_button)
	_add_modal_close(box)'''

_relationships_runtime = r'''func _open_relationships() -> void:
	_show_modal("街坊关系 · 熟悉、信任与亲近")
	var box := _modal_box()
	var id_by_name := {"王大爷":"wang", "方婶":"fang", "小明":"xiaoming", "赵师傅":"zhao", "刘大爷":"laoliu"}
	for npc_name in ["王大爷", "方婶", "小明", "赵师傅", "刘大爷"]:
		var npc_id: String = str(id_by_name[npc_name])
		var record: Dictionary = relationship_model.get_relationship(npc_id)
		var stage_names := {"stranger":"陌生", "acquaintance":"认识", "friend":"朋友", "close_friend":"亲近", "confidant":"知己"}
		var label := Label.new()
		label.text = "%s · %s\n熟悉 %.0f  信任 %.0f  亲近 %.0f  尊重 %.0f" % [
			npc_name,
			str(stage_names.get(str(record.get("stage", "stranger")), "陌生")),
			float(record.get("familiarity", 0.0)),
			float(record.get("trust", 0.0)),
			float(record.get("closeness", 0.0)),
			float(record.get("respect", 0.0))
		]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
	_add_modal_close(box)'''

_nearby_hint_runtime = r'''func _update_nearby_hint() -> void:
	var npc := _nearest_npc()
	if npc != null:
		var def: Dictionary = npc.get_meta("definition", {})
		hint_label.text = "附近：%s · %s" % [str(def.get("name", npc.name)), str(def.get("job", "街坊"))]
		return
	match current_zone:
		"factory":
			if player.position.distance_to(Vector2(950, 620)) < 145:
				hint_label.text = "附近：机械厂出口 · 点击互动返回县城"
			else:
				hint_label.text = "青河机械厂 · 找赵师傅聊聊工作"
		"courtyard":
			if player.position.distance_to(Vector2(650, 390)) < 150:
				hint_label.text = "附近：院里的棋桌 · 可以看看旧棋盘"
			else:
				hint_label.text = "居民大院 · 听听街坊的家常"
		"market":
			hint_label.text = "县城集市 · 靠近菜摊可以买些食材"
		"school":
			hint_label.text = "青河县学校 · 下课后可以找小明聊聊"
		_:
			if player.position.distance_to(Vector2(690, 300)) < 180:
				hint_label.text = "附近：供销社 · 点击互动购买日用品"
			elif player.position.distance_to(Vector2(1180, 300)) < 170:
				hint_label.text = "附近：百货商店 · 日用百货"
			elif player.position.distance_to(Vector2(1370, 540)) < 170:
				hint_label.text = "附近：县城集市 · 点击互动买菜"
			else:
				hint_label.text = "自由探索 · 青河县主街"
'''

_switch_extra_zone_runtime = r'''func _switch_extra_zone(zone_name: String) -> void:
	_close_modal()
	if zone_name == "factory":
		if current_zone != "street":
			_switch_extra_zone("street")
		_enter_factory()
		return
	if zone_name not in ["street", "courtyard", "school", "market"]:
		return
	for npc in npc_nodes:
		npc.visible = zone_name == "street"
	match zone_name:
		"street":
			current_zone = "street"
			world_sprite.texture = WORLD_TEX
			player.position = Vector2(890, 512)
			var street_positions := [Vector2(930,475), Vector2(510,465), Vector2(1150,500), Vector2(1280,470), Vector2(1430,500)]
			for street_index in range(mini(npc_nodes.size(), street_positions.size())):
				npc_nodes[street_index].position = street_positions[street_index]
		"courtyard":
			current_zone = "courtyard"
			world_sprite.texture = HOME_TEX
			player.position = Vector2(420, 390)
			var courtyard_positions := [Vector2(650,390), Vector2(300,360), Vector2(600,390), Vector2(200,410), Vector2(470,300)]
			for courtyard_index in range(mini(npc_nodes.size(), courtyard_positions.size())):
				npc_nodes[courtyard_index].position = courtyard_positions[courtyard_index]
				npc_nodes[courtyard_index].visible = npc_nodes[courtyard_index].name in ["王大爷", "方婶", "小明"]
		"school":
			current_zone = "school"
			world_sprite.texture = SCHOOL_TEX
			player.position = Vector2(835, 470)
			for resident in npc_nodes:
				resident.visible = resident.name == "小明"
				if resident.name == "小明":
					resident.position = Vector2(1010, 500)
		"market":
			current_zone = "market"
			world_sprite.texture = MARKET_ART_TEX
			player.position = Vector2(420, 550)
			for resident in npc_nodes:
				resident.visible = resident.name == "刘大爷"
				if resident.name == "刘大爷":
					resident.position = Vector2(480, 520)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WORLD_SIZE.x)
	camera.limit_bottom = int(WORLD_SIZE.y)
	_rebuild_world_colliders()
	_say("青河县", "你来到了新的街区。四处走走，和街坊聊聊，看看这里有什么新鲜事。")
	_show_toast("已抵达：" + str(zone_name))
'''

for _name, _body in [
    ("_interact", _interact_runtime),
    ("_update_nearby_hint", _nearby_hint_runtime),
    ("_switch_extra_zone", _switch_extra_zone_runtime),
    ("_open_nearby_store", _open_nearby_store_runtime),
    ("_open_life_menu", _life_menu_runtime),
    ("_enter_factory", _enter_factory_runtime),
    ("_leave_factory", _leave_factory_runtime),
    ("_work", _work_runtime),
    ("_update_quest_guide", _quest_guide_runtime),
    ("_open_quest_log", _quest_log_runtime),
]:
    src = _replace_generated_function(src, _name, _body)

if "func _open_memory_book() -> void:" not in src:
    src = src.replace("func _open_quest_log() -> void:", _memory_book_runtime + "\nfunc _open_quest_log() -> void:", 1)

if "func _open_relationships() -> void:" not in src:
    src = src.replace("func _open_memory_book() -> void:", _relationships_runtime + "\nfunc _open_memory_book() -> void:", 1)

src = src.replace('_add_icon_button(actions, "☷", "任务日志", _open_quest_log)', '_add_icon_button(actions, "☷", "任务日志", _open_quest_log)\n\t_add_icon_button(actions, "📖", "记忆册", _open_memory_book)')
src = src.replace('"factory_shift_done": factory_shift_done, "zone": current_zone}', '"factory_shift_done": factory_shift_done, "zone": current_zone, "recorded_memories": recorded_memories, "relationship_model": relationship_model.to_dict()}')
src = src.replace('factory_shift_done = bool(data.get("factory_shift_done", false))', 'factory_shift_done = bool(data.get("factory_shift_done", false))\n\trecorded_memories.clear()\n\tfor memory in data.get("recorded_memories", []):\n\t\tif memory is Dictionary:\n\t\t\trecorded_memories.append(memory.duplicate(true))\n\tif data.get("relationship_model", {}) is Dictionary:\n\t\trelationship_model.from_dict(data.get("relationship_model", {}))')
src = src.replace('player.position.distance_to(Vector2(835,850)) < 180', 'player.position.distance_to(Vector2(950,620)) < 145')

# Remove duplicate top-level GDScript function definitions created by repeated patch passes.
# Keep the first implementation of each function and retain all following unique methods.
_func_matches = list(re.finditer(r"(?m)^func ([A-Za-z_][A-Za-z0-9_]*)\(", src))
if _func_matches:
    _parts = []
    _seen_funcs = set()
    _cursor = 0
    for _i, _match in enumerate(_func_matches):
        _parts.append(src[_cursor:_match.start()])
        _end = _func_matches[_i + 1].start() if _i + 1 < len(_func_matches) else len(src)
        _name = _match.group(1)
        if _name not in _seen_funcs:
            _parts.append(src[_match.start():_end])
            _seen_funcs.add(_name)
        _cursor = _end
    _parts.append(src[_cursor:])
    src = "".join(_parts)


# Keep the mobile action dock compact and on the lower-right, clear of the movement joystick.
src = src.replace('actions.anchor_left = 0.5\n\tactions.anchor_right = 0.5', 'actions.anchor_left = 1.0\n\tactions.anchor_right = 1.0')
src = src.replace('actions.offset_left = -250\n\tactions.offset_right = 250\n\tactions.offset_top = -76\n\tactions.offset_bottom = -8', 'actions.offset_left = -520\n\tactions.offset_right = -10\n\tactions.offset_top = -56\n\tactions.offset_bottom = -8')
src = src.replace('actions.offset_left = -132\n\tactions.offset_right = -10\n\tactions.offset_top = -350\n\tactions.offset_bottom = -10', 'actions.offset_left = -520\n\tactions.offset_right = -10\n\tactions.offset_top = -56\n\tactions.offset_bottom = -8')
src = src.replace('button.custom_minimum_size = Vector2(58, 58)', 'button.custom_minimum_size = Vector2(46, 46)')
src = src.replace('var content := VBoxContainer.new()\n\tcontent.name = "ModalContent"\n\tcontent.size_flags_vertical = Control.SIZE_EXPAND_FILL\n\tv.add_child(content)\n\tmodal_layer.set_meta("content", content)', 'var scroll := ScrollContainer.new()\n\tscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL\n\tscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED\n\tv.add_child(scroll)\n\tvar content := VBoxContainer.new()\n\tcontent.name = "ModalContent"\n\tcontent.size_flags_horizontal = Control.SIZE_EXPAND_FILL\n\tscroll.add_child(content)\n\tmodal_layer.set_meta("content", content)')
src = src.replace('Vector2(116,36))', 'Vector2(82,46))')
src = src.replace('dialogue_panel.offset_top = -115\n\tdialogue_panel.offset_bottom = -12', 'dialogue_panel.offset_top = -170\n\tdialogue_panel.offset_bottom = -70')
src = src.replace('var picture := ColorRect.new()\n\tpicture.custom_minimum_size = Vector2(0, 150)\n\tpicture.color = Color("9a7958")', 'var picture := TextureRect.new()\n\tpicture.texture = HOME_TEX\n\tpicture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE\n\tpicture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED\n\tpicture.custom_minimum_size = Vector2(0, 150)')


# Align protagonist age and weekday numbering with the 1982-03-01 Monday start.
src = src.replace('var weekday := 0', 'var weekday := 1')
src = src.replace('["一","二","三","四","五","六","日"][weekday]', '["日","一","二","三","四","五","六"][weekday]')
src = src.replace('林建国  18岁', '林建国  24岁')
src = src.replace('weekday = (weekday + 1) % 7', 'weekday = (weekday + 1) % 7\n\tnpc_schedule_weekday = weekday\n\tnpc_schedule_last_minute = -1')
src = src.replace('"recorded_memories": recorded_memories, "relationship_model": relationship_model.to_dict()}', '"recorded_memories": recorded_memories, "relationship_model": relationship_model.to_dict(), "save_version": 2}')
src = src.replace('if str(data.get("zone", "street")) == "factory":\n\t\t_enter_factory()', 'var saved_zone: String = str(data.get("zone", "street"))\n\tif saved_zone == "factory":\n\t\t_enter_factory()\n\telif saved_zone in ["courtyard", "market", "school"]:\n\t\t_switch_extra_zone(saved_zone)')
src = src.replace('weekday = int(data.get("weekday",0))', 'weekday = int(data.get("weekday",1))\n\tif int(data.get("save_version", 1)) < 2:\n\t\tweekday = posmod(weekday + 1, 7)\n\tnpc_schedule_weekday = weekday\n\tnpc_schedule_last_minute = posmod(int(minutes), 1440)')

main_path.write_text(src, encoding="utf-8")
print("Overhaul applied: landscape, larger player, custom NPC atlas, collision margins, courtyard and market maps.")
