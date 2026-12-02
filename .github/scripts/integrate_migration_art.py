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
func _make_npc_frames(index: int) -> SpriteFrames:
	var sheets: Array[Texture2D] = [GIRL_WALK_TEX, MAN_WALK_TEX, WANG_WALK_TEX, MAN_WALK_TEX, GIRL_WALK_TEX, MAN_WALK_TEX]
	var cells: Array[Vector2i] = [Vector2i(323,384), Vector2i(369,402), Vector2i(322,372), Vector2i(369,402), Vector2i(323,384), Vector2i(369,402)]
	var sheet: Texture2D = sheets[clampi(index, 0, sheets.size() - 1)]
	var cell: Vector2i = cells[clampi(index, 0, cells.size() - 1)]
	var frames := SpriteFrames.new()
	var directions := ["down", "up", "right", "left"]
	for row_index in range(4):
		var animation_name: String = "walk_" + directions[row_index]
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, 7.0)
		frames.set_animation_loop(animation_name, true)
		for col in range(1, 5):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(Vector2i((col - 1) * cell.x, row_index * cell.y), cell)
			frames.add_frame(animation_name, atlas)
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

# NPC sprites use individual migration sheets, not the old generated colour-block atlas.
src = src.replace('sprite.scale = Vector2(0.82, 0.82)', 'sprite.scale = Vector2(0.25, 0.25)')
src = src.replace('sprite.position = Vector2(0, -34)', 'sprite.position = Vector2(0, -48)')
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
main.write_text(src, encoding="utf-8")
print("Integrated supplied 1982 scene plates and 5x4 character walk sheets; retained source aspect ratio.")
