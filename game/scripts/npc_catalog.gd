extends RefCounted
## 清河居民主表加载器。角色身份/外观/出生点与日程数据分离。

const CHARACTERS_PATH := "res://data/npc/characters.json"
const SCHEDULE_INDEX_PATH := "res://data/npc/schedules/index.json"

static var _loaded := false
static var _load_ok := false
static var _load_error := ""
static var _characters: Array = []
static var _by_name: Dictionary = {}
static var _by_id: Dictionary = {}

static func characters() -> Array:
	_ensure_loaded()
	return _characters.duplicate(true) if _load_ok else []

static func character_for_name(display_name: String) -> Dictionary:
	_ensure_loaded()
	var entry: Variant = _by_name.get(display_name, {})
	return entry.duplicate(true) if entry is Dictionary else {}

static func character_for_id(npc_id: String) -> Dictionary:
	_ensure_loaded()
	var entry: Variant = _by_id.get(npc_id, {})
	return entry.duplicate(true) if entry is Dictionary else {}

static func gift_profile_for_id(npc_id: String) -> Dictionary:
	var entry := character_for_id(npc_id)
	var profile: Variant = entry.get("gift_profile", {})
	return profile.duplicate(true) if profile is Dictionary else {}

static func validate() -> bool:
	_ensure_loaded()
	return _load_ok and _characters.size() == 7

static func load_error() -> String:
	_ensure_loaded()
	return _load_error

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var root: Variant = _read_json(CHARACTERS_PATH)
	if not (root is Dictionary) or int(root.get("schema_version", 0)) != 1:
		_fail("居民主表格式无效或 schema_version 不受支持。")
		return
	if str(root.get("coordinate_space", "")) != "world_px":
		_fail("居民主表必须明确声明 world_px 坐标单位。")
		return
	var schedule_index: Variant = _read_json(SCHEDULE_INDEX_PATH)
	if not (schedule_index is Dictionary):
		_fail("无法读取居民日程索引。")
		return
	var schedule_entries: Variant = schedule_index.get("npcs", null)
	if not (schedule_entries is Array):
		_fail("居民日程索引缺少 npcs 数组。")
		return
	var schedule_names: Dictionary = {}
	for entry_variant in schedule_entries:
		if not (entry_variant is Dictionary):
			_fail("居民日程索引存在无效条目。")
			return
		var entry: Dictionary = entry_variant
		schedule_names[str(entry.get("id", ""))] = str(entry.get("display_name", ""))

	var entries: Variant = root.get("characters", null)
	if not (entries is Array) or entries.size() != 7:
		_fail("当前居民主表必须包含七名已登记居民。")
		return
	for entry_variant in entries:
		if not (entry_variant is Dictionary):
			_fail("居民主表包含非对象条目。")
			return
		var entry: Dictionary = entry_variant
		var npc_id := str(entry.get("id", ""))
		var display_name := str(entry.get("display_name", ""))
		var role := str(entry.get("role", ""))
		var schedule_id := str(entry.get("schedule_id", ""))
		var movement := str(entry.get("movement", ""))
		var sprite_path := str(entry.get("sprite_path", ""))
		var gift_profile: Variant = entry.get("gift_profile", {})
		if not (gift_profile is Dictionary) or str(gift_profile.get("favorite_item", "")).is_empty() or str(gift_profile.get("memory", "")).is_empty() or str(gift_profile.get("response", "")).is_empty():
			_fail("居民礼物偏好/个人反馈数据不完整：" + npc_id)
			return
		if npc_id.is_empty() or display_name.is_empty() or role.is_empty() or sprite_path.is_empty():
			_fail("居民主表存在缺少 id、display_name、role 或 sprite_path 的条目。")
			return
		if _by_id.has(npc_id) or _by_name.has(display_name):
			_fail("居民主表存在重复 ID 或姓名：" + npc_id)
			return
		if not schedule_names.has(schedule_id) or str(schedule_names[schedule_id]) != display_name:
			_fail("居民主表与日程索引引用不一致：" + npc_id)
			return
		if movement not in ["scheduled", "static"]:
			_fail("居民移动类型无效：" + npc_id)
			return
		if not ResourceLoader.exists(sprite_path):
			_fail("居民素材不存在：" + sprite_path)
			return
		if not _valid_point(entry.get("spawn_world_px", null)) or not _valid_point(entry.get("initial_target_world_px", null)):
			_fail("居民出生点或初始目标坐标无效：" + npc_id)
			return
		var width := float(entry.get("display_width_px", 0))
		var height := float(entry.get("display_height_px", 0))
		if width <= 0.0 or height <= 0.0:
			_fail("居民显示尺寸必须大于零：" + npc_id)
			return
		if movement == "scheduled":
			var cell: Variant = entry.get("cell_px", null)
			if not (cell is Array) or cell.size() != 2 or int(cell[0]) <= 0 or int(cell[1]) <= 0:
				_fail("行走居民缺少有效 cell_px：" + npc_id)
				return
		_characters.append(entry)
		_by_id[npc_id] = entry
		_by_name[display_name] = entry
	_load_ok = true

static func _valid_point(value: Variant) -> bool:
	if not (value is Array) or value.size() != 2:
		return false
	if typeof(value[0]) not in [TYPE_INT, TYPE_FLOAT] or typeof(value[1]) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	return Vector2(float(value[0]), float(value[1])).is_finite()

static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		_fail("找不到居民数据文件：" + path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_fail("无法打开居民数据文件：" + path)
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed == null:
		_fail("居民数据 JSON 解析失败：" + path)
	return parsed

static func _fail(message: String) -> void:
	_load_error = message
	_load_ok = false
	push_error(message)
