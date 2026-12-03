from pathlib import Path
import re

ROOT = Path(".")
ASSET = ROOT / "assets"
MIG = ASSET / "migration"
main = ROOT / "scripts/main.gd"
src = main.read_text(encoding="utf-8")

required = [
    "reference-scene-live.jpg", "scene-school.jpg", "scene-home.jpg",
    "scene-factory.jpg", "scene-market.jpg", "walk-player.png",
    "walk-wang.png", "walk-xiaoming.png", "walk-boy.png",
    "walk-man.png", "walk-girl.png"
]
missing = [name for name in required if not (MIG / name).is_file()]
if missing:
    raise SystemExit("Missing migration art: " + ", ".join(missing))

# Keep the source image dimensions and aspect ratio: all supplied scene plates are 1672x694.
constants = {
    'const WORLD_TEX: Texture2D = preload("res://assets/qinghe_street.png")':
        'const WORLD_TEX: Texture2D = preload("res://assets/migration/reference-scene-live.jpg")',
    'const FACTORY_TEX: Texture2D = preload("res://assets/qinghe_factory.png")':
        'const FACTORY_TEX: Texture2D = preload("res://assets/migration/scene-factory.jpg")',
}
for old, new in constants.items():
    if old not in src:
        raise SystemExit("Expected texture constant not found: " + old)
    src = src.replace(old, new, 1)

extra_constants = '''
const HOME_TEX: Texture2D = preload("res://assets/migration/scene-home.jpg")
const SCHOOL_TEX: Texture2D = preload("res://assets/migration/scene-school.jpg")
const MARKET_ART_TEX: Texture2D = preload("res://assets/migration/scene-market.jpg")
const PLAYER_WALK_TEX: Texture2D = preload("res://assets/migration/walk-player.png")
const WANG_WALK_TEX: Texture2D = preload("res://assets/migration/walk-wang.png")
const XIAOMING_WALK_TEX: Texture2D = preload("res://assets/migration/walk-xiaoming.png")
const BOY_WALK_TEX: Texture2D = preload("res://assets/migration/walk-boy.png")
const MAN_WALK_TEX: Texture2D = preload("res://assets/migration/walk-man.png")
const GIRL_WALK_TEX: Texture2D = preload("res://assets/migration/walk-girl.png")
'''
anchor = 'const JOYSTICK_SCRIPT = preload("res://scripts/joystick.gd")'
if anchor not in src:
    raise SystemExit("Joystick constant anchor missing")
src = src.replace(anchor, extra_constants + "\n" + anchor, 1)
src = re.sub(r'(?m)^const WORLD_SIZE := Vector2\(1672, 941\)$',
             'const WORLD_SIZE := Vector2(1672, 694)', src, count=1)

# The player sheet is 5 columns (idle + four steps) by 4 directions.
player_frames = r"""
func _make_frames(_row: int) -> SpriteFrames:
	var frames := SpriteFrames.new()
	var cell := Vector2i(376, 444)
	var directions := ["down", "up", "right", "left"]
	for row_index in range(4):
		var animation_name: String = "walk_" + directions[row_index]
		frames.add_animation(animation_name)
		# Fixed rate only as a fallback: at runtime the walk frames are
		# advanced by travel distance (see scripts/systems/stride_sync.gd,
		# wired in by apply_overhaul.py), not by this speed.
		frames.set_animation_speed(animation_name, 8.0)
		frames.set_animation_loop(animation_name, true)
		for col in range(1, 5):
			var atlas := AtlasTexture.new()
			atlas.atlas = PLAYER_WALK_TEX
			atlas.region = Rect2(Vector2i((col - 1) * cell.x, row_index * cell.y), cell)
			frames.add_frame(animation_name, atlas)
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 1.0)
	frames.set_animation_loop("idle", true)
	var idle := AtlasTexture.new()
	idle.atlas = PLAYER_WALK_TEX
	idle.region = Rect2(Vector2i(0, 0), cell)
	frames.add_frame("idle", idle)
	return frames
"""
src, count = re.subn(r'(?ms)^func _make_frames\(row: int\) -> SpriteFrames:.*?(?=^func )',
                     lambda _: player_frames + "\n", src, count=1)
if count != 1:
    raise SystemExit("Could not replace player animation builder")

npc_frames = r"""
func _npc_art_profile(npc_name: String) -> Dictionary:
	if npc_name.contains("王"):
		return {"sheet": WANG_WALK_TEX, "cell": Vector2i(322, 372), "width": 70.0, "height": 110.0}
	if npc_name.contains("小明"):
		return {"sheet": XIAOMING_WALK_TEX, "cell": Vector2i(282, 339), "width": 55.0, "height": 106.0}
	if npc_name.contains("男孩"):
		return {"sheet": BOY_WALK_TEX, "cell": Vector2i(207, 270), "width": 69.0, "height": 92.0}
	if npc_name.contains("姑娘") or npc_name.contains("女孩") or npc_name.contains("方婶"):
		return {"sheet": GIRL_WALK_TEX, "cell": Vector2i(323, 384), "width": 50.0, "height": 104.0}
	return {"sheet": MAN_WALK_TEX, "cell": Vector2i(369, 402), "width": 64.0, "height": 112.0}

func _make_npc_frames(sheet: Texture2D, cell: Vector2i) -> SpriteFrames:
	var frames := SpriteFrames.new()
	var directions := ["down", "up", "right", "left"]
	for row_index in range(4):
		var animation_name: String = "walk_" + directions[row_index]
		frames.add_animation(animation_name)
		# Same fallback note as the player sheet: runtime walk frames are
		# distance-driven via stride_sync.gd, not this fixed rate.
		frames.set_animation_speed(animation_name, 7.0)
		frames.set_animation_loop(animation_name, true)
		for col in range(1, 5):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(Vector2i((col - 1) * cell.x, row_index * cell.y), cell)
			frames.add_frame(animation_name, atlas)
	for row_index in range(4):
		var idle_name: String = "idle_" + directions[row_index]
		frames.add_animation(idle_name)
		frames.set_animation_loop(idle_name, true)
		var idle_frame := AtlasTexture.new()
		idle_frame.atlas = sheet
		idle_frame.region = Rect2(Vector2i(0, row_index * cell.y), cell)
		frames.add_frame(idle_name, idle_frame)
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 1.0)
	frames.set_animation_loop("idle", true)
	var idle := AtlasTexture.new()
	idle.atlas = sheet
	idle.region = Rect2(Vector2i.ZERO, cell)
	frames.add_frame("idle", idle)
	return frames
"""
src, npc_count = re.subn(r'(?ms)^func _make_npc_frames\(index: int\) -> SpriteFrames:.*?(?=^func )',
                         lambda _: npc_frames + "\n", src, count=1)
if npc_count != 1:
    raise SystemExit("Could not replace NPC animation builder")


# Replace the player anchor/scale to match the 112px native-height reference character.
src = src.replace('player_anim.position = Vector2(0, -3)', 'player_anim.position = Vector2(0, -56)')
src = src.replace('player_anim.scale = Vector2(0.48, 0.48)', 'player_anim.scale = Vector2(0.25, 0.25)')
src = src.replace('player_anim.scale = Vector2(0.29, 0.29)', 'player_anim.scale = Vector2(0.25, 0.25)')
src = src.replace('player_anim.scale = Vector2(0.23, 0.23)', 'player_anim.scale = Vector2(0.25, 0.25)')

# NPC sprites use identity-matched migration sheets and their authored native heights.
src = src.replace('sprite.sprite_frames = _make_npc_frames(index)', '''var art_profile: Dictionary = _npc_art_profile(str(def.name))
		sprite.sprite_frames = _make_npc_frames(art_profile.sheet, art_profile.cell)
		sprite.position = Vector2(0, -float(art_profile.height) * 0.5)
		sprite.scale = Vector2(float(art_profile.width) / float(art_profile.cell.x), float(art_profile.height) / float(art_profile.cell.y))''')
src = src.replace(
    'sprite.position = Vector2(0, -34)',
    'sprite.position = Vector2(0, -float(art_profile.height) * 0.5)',
    1
)
src = src.replace(
    'sprite.scale = Vector2(0.82, 0.82)',
    'sprite.scale = Vector2(float(art_profile.width) / float(art_profile.cell.x), float(art_profile.height) / float(art_profile.cell.y))',
    1
)
src = src.replace(
    'sprite.sprite_frames = _make_npc_frames(5)',
    'sprite.sprite_frames = _make_npc_frames(MAN_WALK_TEX, Vector2i(369, 402))'
)
src = src.replace(
    'sprite.position = Vector2(0, -34)\n\tsprite.scale = Vector2(0.82,0.82)',
    'sprite.position = Vector2(0, -56)\n\tsprite.scale = Vector2(64.0 / 369.0, 112.0 / 402.0)'
)
src = src.replace('sprite.modulate = def.tint', 'sprite.modulate = Color.WHITE')

# Rebind the two extra-area textures to the supplied period-art scenes.
src = src.replace('world_sprite.texture = COURTYARD_TEX', 'world_sprite.texture = HOME_TEX')
src = src.replace('world_sprite.texture = MARKET_TEX', 'world_sprite.texture = MARKET_ART_TEX')
src = src.replace('world_sprite.texture = FACTORY_TEX', 'world_sprite.texture = FACTORY_TEX')
# Move out-of-bounds schedule anchors into the supplied scene's 694px world.
src = src.replace('Vector2(1510, 720)', 'Vector2(1510, 520)')
src = src.replace('Vector2(550, 700)', 'Vector2(550, 520)')
src = src.replace('Vector2(470, 690)', 'Vector2(470, 520)')
src = src.replace('Vector2(820, 555)', 'Vector2(890, 512)')
src = src.replace('Vector2(835, 760)', 'Vector2(950, 452)')
src = src.replace('Vector2(1570, 470)', 'Vector2(1570, 470)')

# The opening story is for a new save only; existing saves go straight back into play.
src = src.replace(
    '\t_load_game_if_exists()\n\t_show_prologue()',
    '\tvar has_existing_save := FileAccess.file_exists(SAVE_PATH)\n\t_load_game_if_exists()\n\tif not has_existing_save:\n\t\t_show_prologue()'
)
# Expose the supplied school scene as a real explorable destination.
area_list_old = '''{"label":"县城集市", "zone":"market"},
		{"label":"青河机械厂", "zone":"factory"}'''
area_list_new = '''{"label":"县城集市", "zone":"market"},
		{"label":"青河县学校", "zone":"school"},
		{"label":"青河机械厂", "zone":"factory"}'''
if area_list_old not in src:
    raise SystemExit("Could not expose the school in the area map.")
src = src.replace(area_list_old, area_list_new, 1)

market_branch = '''	elif zone_name == "market":
		current_zone = "market"'''
school_branch = '''	elif zone_name == "school":
		current_zone = "school"
		world_sprite.texture = SCHOOL_TEX
		player.position = Vector2(835, 470)
		for npc in npc_nodes:
			npc.visible = npc.name == "小明"
			if npc.name == "小明":
				npc.position = Vector2(1010, 500)
	elif zone_name == "market":
		current_zone = "market"'''
# The generated district switch may already use a match statement with a school case.
# Only patch the older if/elif form when no school case is present.
if '"school":' not in src and 'elif zone_name == "school":' not in src:
    if market_branch not in src:
        raise SystemExit("Could not wire the school scene switch.")
    src = src.replace(market_branch, school_branch, 1)

main.write_text(src, encoding="utf-8")
print("Integrated supplied 1982 scene plates and 5x4 character walk sheets; retained source aspect ratio.")
