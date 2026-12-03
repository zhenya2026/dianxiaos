extends RefCounted
## 数据驱动的居民日程适配器。
## 当前 JSON 使用本项目既有场景的 world pixel 坐标；并非目标游戏原始日程格式。
## 保留 state_for(npc_name, minute_of_day) 作为旧主场景的兼容 API。

const DAY_MINUTES := 24 * 60
const INDEX_PATH := "res://data/npc/schedules/index.json"
const STRINGS_PATH := "res://data/strings/zh_CN.json"
const VALID_LOCATIONS := ["street", "home", "school", "market", "factory", "riverside", "station", "interior_home", "interior_factory", "interior_school"]

static var _load_state := 0
static var _load_error := ""
static var _routines: Dictionary = {}
static var _names_to_ids: Dictionary = {}
static var _activity_strings: Dictionary = {}

static func state_for(npc_name: String, minute_of_day: int) -> Dictionary:
	_ensure_loaded()
	var minute := posmod(minute_of_day, DAY_MINUTES)
	var npc_id := str(_names_to_ids.get(npc_name, ""))
	var routine: Array = _routines.get(npc_id, [])
	for entry_variant in routine:
		if not (entry_variant is Dictionary):
			continue
		var entry: Dictionary = entry_variant
		if minute >= int(entry.get("from_minute", -1)) and minute < int(entry.get("to_minute", -1)):
			var target_data: Array = entry.get("target_world_px", [])
			if target_data.size() != 2:
				break
			var activity_key := str(entry.get("activity_key", ""))
			return {
				"target": Vector2(float(target_data[0]), float(target_data[1])),
				"activity": str(_activity_strings.get(activity_key, "在附近活动")),
				"activity_key": activity_key,
				"location": str(entry.get("map_id", "street")),
				"pose": str(entry.get("pose", "idle")),
				"facing": str(entry.get("facing", "down")),
				"present": true
			}
	return {"target": Vector2.ZERO, "activity": "在附近活动", "activity_key": "npc.activity.unscheduled", "location": "street", "pose": "idle", "facing": "down", "present": true}

static func validate_routines() -> bool:
	_ensure_loaded()
	if _load_state != 2 or _routines.size() != 7:
		return false
	for npc_id in _routines:
		var routine: Array = _routines[npc_id]
		if routine.is_empty():
			return false
		if int(routine[0].get("from_minute", -1)) != 0:
			return false
		if int(routine[routine.size() - 1].get("to_minute", -1)) != DAY_MINUTES:
			return false
		for index in range(routine.size()):
			var entry: Dictionary = routine[index]
			var start_minute := int(entry.get("from_minute", -1))
			var end_minute := int(entry.get("to_minute", -1))
			if start_minute < 0 or end_minute > DAY_MINUTES or end_minute <= start_minute:
				return false
			if index > 0 and start_minute != int(routine[index - 1].get("to_minute", -1)):
				return false
			if str(entry.get("map_id", "")) not in VALID_LOCATIONS:
				return false
			var target_data: Variant = entry.get("target_world_px", null)
			if not (target_data is Array) or target_data.size() != 2:
				return false
			if typeof(target_data[0]) not in [TYPE_INT, TYPE_FLOAT] or typeof(target_data[1]) not in [TYPE_INT, TYPE_FLOAT]:
				return false
			if not Vector2(float(target_data[0]), float(target_data[1])).is_finite():
				return false
			var activity_key := str(entry.get("activity_key", ""))
			if activity_key.is_empty() or not _activity_strings.has(activity_key):
				return false
			if str(entry.get("pose", "")).is_empty() or str(entry.get("facing", "")) not in ["down", "up", "left", "right"]:
				return false
	return true

static func npc_ids() -> Array:
	_ensure_loaded()
	return _routines.keys()

static func load_error() -> String:
	_ensure_loaded()
	return _load_error

static func _ensure_loaded() -> void:
	if _load_state != 0:
		return
	_load_state = 1
	var strings_data: Variant = _read_json(STRINGS_PATH)
	if not (strings_data is Dictionary):
		_fail("本地化文件无效：" + STRINGS_PATH)
		return
	var strings_value: Variant = strings_data.get("strings", null)
	if not (strings_value is Dictionary):
		_fail("本地化文件缺少 strings 对象：" + STRINGS_PATH)
		return
	_activity_strings = strings_value

	var index_data: Variant = _read_json(INDEX_PATH)
	if not (index_data is Dictionary):
		_fail("居民日程索引无效：" + INDEX_PATH)
		return
	if str(index_data.get("time_unit", "")) != "minute_of_day" or str(index_data.get("coordinate_space", "")) != "world_px":
		_fail("居民日程索引的时间或坐标单位不受支持。")
		return
	var npc_entries: Variant = index_data.get("npcs", null)
	if not (npc_entries is Array) or npc_entries.is_empty():
		_fail("居民日程索引缺少 npcs 数组。")
		return

	for npc_entry_variant in npc_entries:
		if not (npc_entry_variant is Dictionary):
			_fail("居民日程索引包含非对象条目。")
			return
		var npc_entry: Dictionary = npc_entry_variant
		var npc_id := str(npc_entry.get("id", ""))
		var display_name := str(npc_entry.get("display_name", ""))
		var schedule_path := str(npc_entry.get("schedule_file", ""))
		if npc_id.is_empty() or display_name.is_empty() or schedule_path.is_empty():
			_fail("居民日程索引存在缺少 id、display_name 或 schedule_file 的条目。")
			return
		if _names_to_ids.has(display_name) or _routines.has(npc_id):
			_fail("居民日程索引存在重复名称或 ID：" + npc_id)
			return
		var schedule_data: Variant = _read_json(schedule_path)
		if not (schedule_data is Dictionary):
			_fail("居民日程文件无效：" + schedule_path)
			return
		if str(schedule_data.get("npc_id", "")) != npc_id:
			_fail("居民日程文件 ID 与索引不一致：" + schedule_path)
			return
		if str(schedule_data.get("display_name", "")) != display_name:
			_fail("居民日程文件姓名与索引不一致：" + schedule_path)
			return
		if str(schedule_data.get("time_unit", "")) != "minute_of_day" or str(schedule_data.get("coordinate_space", "")) != "world_px":
			_fail("居民日程文件的单位声明不一致：" + schedule_path)
			return
		var segments: Variant = schedule_data.get("segments", null)
		if not (segments is Array):
			_fail("居民日程文件缺少 segments 数组：" + schedule_path)
			return
		_routines[npc_id] = segments
		_names_to_ids[display_name] = npc_id

	_load_state = 2

static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		_fail("找不到数据文件：" + path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_fail("无法读取数据文件：" + path)
		return null
	var data: Variant = JSON.parse_string(file.get_as_text())
	if data == null:
		_fail("JSON 解析失败：" + path)
	return data

static func _fail(message: String) -> void:
	_load_error = message
	_load_state = 2
	push_error(message)
