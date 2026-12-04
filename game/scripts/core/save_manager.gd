extends RefCounted
class_name GameSaveManager
## 带版本保护的原子存档。先写临时文件，成功后再替换正式存档。

const CURRENT_SCHEMA_VERSION := 3
const DEFAULT_SLOT := "slot_1"

var last_error := ""

func save_state(state: GameState, slot_id: String = DEFAULT_SLOT) -> bool:
	last_error = ""
	if state == null or not _valid_slot(slot_id):
		last_error = "存档状态或槽位编号无效。"
		return false
	var path := _slot_path(slot_id)
	var absolute_directory := ProjectSettings.globalize_path("user://saves")
	var directory_error := DirAccess.make_dir_recursive_absolute(absolute_directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		last_error = "无法创建存档目录，错误码：%d" % directory_error
		return false
	var temp_path := path + ".tmp"
	var config := ConfigFile.new()
	config.set_value("meta", "schema_version", CURRENT_SCHEMA_VERSION)
	config.set_value("meta", "saved_at_unix", int(Time.get_unix_time_from_system()))
	config.set_value("state", "payload", state.to_dictionary())
	var error := config.save(temp_path)
	if error != OK:
		last_error = "临时存档写入失败，错误码：%d" % error
		return false
	var absolute_temp := ProjectSettings.globalize_path(temp_path)
	var absolute_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		var backup_path := absolute_path + ".bak"
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(backup_path)
		var backup_error := DirAccess.rename_absolute(absolute_path, backup_path)
		if backup_error != OK:
			last_error = "旧存档备份失败，错误码：%d" % backup_error
			return false
	var rename_error := DirAccess.rename_absolute(absolute_temp, absolute_path)
	if rename_error != OK:
		last_error = "临时存档替换失败，错误码：%d" % rename_error
		return false
	return true

func load_state(slot_id: String = DEFAULT_SLOT) -> GameState:
	last_error = ""
	if not _valid_slot(slot_id):
		last_error = "存档槽位编号无效。"
		return null
	var path := _slot_path(slot_id)
	if not FileAccess.file_exists(path):
		last_error = "存档不存在。"
		return null
	var config := ConfigFile.new()
	var error := config.load(path)
	if error != OK:
		last_error = "存档文件无法读取，错误码：%d" % error
		return null
	var version := int(config.get_value("meta", "schema_version", 0))
	if version < 1 or version > CURRENT_SCHEMA_VERSION:
		last_error = "存档版本不兼容，已阻止覆盖。"
		return null
	var payload: Variant = config.get_value("state", "payload", null)
	if not (payload is Dictionary):
		last_error = "存档内容结构无效。"
		return null
	var state := GameState.new()
	if not state.from_dictionary(payload):
		last_error = "存档数据校验失败。"
		return null
	return state

func _slot_path(slot_id: String) -> String:
	return "user://saves/%s.cfg" % slot_id

func _valid_slot(slot_id: String) -> bool:
	return not slot_id.is_empty() and slot_id.length() <= 32 and slot_id.is_valid_filename()
