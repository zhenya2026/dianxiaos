extends RefCounted
class_name GameQuestSystem
## 任务领域服务：管理任务生命周期与目标进度，不负责 UI、对白或直接发放奖励。

const VALID_OBJECTIVE_EVENTS := ["purchase", "collect", "talk", "work", "discover", "craft"]
var definitions: Dictionary = {}
var last_error := ""

func load_collection(path: String) -> bool:
	last_error = ""
	if not FileAccess.file_exists(path):
		return _fail("任务数据文件不存在：" + path)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _fail("任务数据文件无法打开：" + path)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return _fail("任务数据根节点必须是对象。")
	if int(parsed.get("schema_version", 0)) != 1:
		return _fail("任务数据 schema_version 不受支持。")
	var records: Variant = parsed.get("records", null)
	if not (records is Array):
		return _fail("任务数据缺少 records 数组。")
	return register_definitions(records)

func register_definitions(records: Array) -> bool:
	last_error = ""
	var next_definitions: Dictionary = {}
	for record_variant in records:
		if not (record_variant is Dictionary):
			return _fail("任务定义必须是对象。")
		var definition: Dictionary = record_variant
		var quest_id := str(definition.get("id", ""))
		if quest_id.is_empty() or next_definitions.has(quest_id):
			return _fail("任务 ID 为空或重复：" + quest_id)
		if not _validate_definition(definition):
			return false
		next_definitions[quest_id] = definition.duplicate(true)
	for quest_id in next_definitions:
		var prerequisites: Variant = next_definitions[quest_id].get("prerequisites", [])
		for prerequisite_variant in prerequisites:
			var prerequisite_id := str(prerequisite_variant)
			if not next_definitions.has(prerequisite_id):
				return _fail("任务前置引用不存在：%s -> %s" % [quest_id, prerequisite_id])
			if prerequisite_id == quest_id:
				return _fail("任务不能以前置条件引用自身：" + quest_id)
	var visiting: Dictionary = {}
	var visited: Dictionary = {}
	for quest_id in next_definitions:
		if _has_prerequisite_cycle(quest_id, next_definitions, visiting, visited):
			return _fail("任务前置条件存在循环引用：" + quest_id)
	definitions = next_definitions
	return true

func _validate_definition(definition: Dictionary) -> bool:
	var objectives: Variant = definition.get("objectives", null)
	if not (objectives is Array) or objectives.is_empty():
		return _fail("任务必须包含至少一个目标：" + str(definition.get("id", "")))
	var objective_ids: Dictionary = {}
	for objective_variant in objectives:
		if not (objective_variant is Dictionary):
			return _fail("任务目标必须是对象：" + str(definition.get("id", "")))
		var objective: Dictionary = objective_variant
		var objective_id := str(objective.get("id", ""))
		var event_type := str(objective.get("event", ""))
		var target_id := str(objective.get("target_id", ""))
		var required: Variant = objective.get("required", 1)
		if objective_id.is_empty() or objective_ids.has(objective_id):
			return _fail("任务目标 ID 为空或重复：" + str(definition.get("id", "")))
		if event_type not in VALID_OBJECTIVE_EVENTS or target_id.is_empty():
			return _fail("任务目标事件或目标 ID 无效：%s/%s" % [str(definition.get("id", "")), objective_id])
		if typeof(required) != TYPE_INT or int(required) < 1:
			return _fail("任务目标 required 必须是正整数：%s/%s" % [str(definition.get("id", "")), objective_id])
		objective_ids[objective_id] = true
	var prerequisites: Variant = definition.get("prerequisites", [])
	if not (prerequisites is Array):
		return _fail("任务 prerequisites 必须是数组：" + str(definition.get("id", "")))
	var rewards: Variant = definition.get("rewards", [])
	if not (rewards is Array):
		return _fail("任务 rewards 必须是数组：" + str(definition.get("id", "")))
	for reward_variant in rewards:
		if not (reward_variant is Dictionary):
			return _fail("任务奖励必须是对象：" + str(definition.get("id", "")))
		var reward: Dictionary = reward_variant
		var reward_type := str(reward.get("type", ""))
		match reward_type:
			"item":
				if str(reward.get("item_id", "")).is_empty() or not _is_positive_integer(reward.get("amount", null)):
					return _fail("任务物品奖励参数无效：" + str(definition.get("id", "")))
			"money":
				if not _is_number(reward.get("amount", null)) or float(reward.get("amount", -1)) < 0:
					return _fail("任务金钱奖励参数无效：" + str(definition.get("id", "")))
			"flag":
				if str(reward.get("key", "")).is_empty() or typeof(reward.get("value", null)) != TYPE_BOOL:
					return _fail("任务标记奖励参数无效：" + str(definition.get("id", "")))
			"relationship":
				if str(reward.get("npc_id", "")).is_empty() or not _is_number(reward.get("amount", null)):
					return _fail("任务关系奖励参数无效：" + str(definition.get("id", "")))
			_:
				return _fail("任务奖励类型无效：" + str(definition.get("id", "")))
	return true


func _has_prerequisite_cycle(quest_id: String, graph: Dictionary, visiting: Dictionary, visited: Dictionary) -> bool:
	if visited.has(quest_id):
		return false
	if visiting.has(quest_id):
		return true
	visiting[quest_id] = true
	var definition: Dictionary = graph[quest_id]
	for prerequisite_variant in definition.get("prerequisites", []):
		if _has_prerequisite_cycle(str(prerequisite_variant), graph, visiting, visited):
			return true
	visiting.erase(quest_id)
	visited[quest_id] = true
	return false

func _is_number(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT]

func _is_positive_integer(value: Variant) -> bool:
	return typeof(value) == TYPE_INT and int(value) > 0

func can_start(quest_id: String, state: GameState) -> bool:
	if state == null or not definitions.has(quest_id):
		return false
	var existing: Variant = state.quests.get(quest_id, {})
	var status := _entry_status(existing)
	if status in ["active", "completed", "failed"]:
		return false
	var definition: Dictionary = definitions[quest_id]
	for prerequisite_variant in definition.get("prerequisites", []):
		var prerequisite_id := str(prerequisite_variant)
		if _entry_status(state.quests.get(prerequisite_id, {})) != "completed":
			return false
	return true

func start_quest(quest_id: String, state: GameState) -> Dictionary:
	last_error = ""
	if not can_start(quest_id, state):
		return _failure("任务当前不可接取：" + quest_id)
	var progress: Dictionary = {}
	var definition: Dictionary = definitions[quest_id]
	for objective_variant in definition["objectives"]:
		var objective: Dictionary = objective_variant
		progress[str(objective["id"])] = 0
	state.quests[quest_id] = {
		"status": "active",
		"progress": progress,
		"accepted_day": int(state.calendar.get("absolute_day", 0))
	}
	return {"ok": true, "quest_id": quest_id, "status": "active"}

func record_progress(event_type: String, target_id: String, amount: int, state: GameState) -> Array[String]:
	var updated: Array[String] = []
	if state == null or event_type not in VALID_OBJECTIVE_EVENTS or target_id.is_empty() or amount <= 0:
		return updated
	for quest_id_variant in state.quests.keys():
		var quest_id := str(quest_id_variant)
		var entry: Variant = state.quests[quest_id]
		if _entry_status(entry) != "active" or not definitions.has(quest_id) or not (entry is Dictionary):
			continue
		var progress: Variant = entry.get("progress", {})
		if not (progress is Dictionary):
			continue
		var changed := false
		var definition: Dictionary = definitions[quest_id]
		for objective_variant in definition["objectives"]:
			var objective: Dictionary = objective_variant
			if str(objective["event"]) != event_type or str(objective["target_id"]) != target_id:
				continue
			var objective_id := str(objective["id"])
			var current := int(progress.get(objective_id, 0))
			var required := int(objective["required"])
			var next_value := mini(required, current + amount)
			if next_value != current:
				progress[objective_id] = next_value
				changed = true
		if changed:
			entry["progress"] = progress
			state.quests[quest_id] = entry
			updated.append(quest_id)
	return updated

func is_ready_to_complete(quest_id: String, state: GameState) -> bool:
	if state == null or not definitions.has(quest_id):
		return false
	var entry: Variant = state.quests.get(quest_id, {})
	if _entry_status(entry) != "active" or not (entry is Dictionary):
		return false
	var progress: Variant = entry.get("progress", {})
	if not (progress is Dictionary):
		return false
	for objective_variant in definitions[quest_id]["objectives"]:
		var objective: Dictionary = objective_variant
		if int(progress.get(str(objective["id"]), 0)) < int(objective["required"]):
			return false
	return true

func complete_quest(quest_id: String, state: GameState) -> Dictionary:
	last_error = ""
	if not is_ready_to_complete(quest_id, state):
		return _failure("任务目标尚未全部完成：" + quest_id)
	var entry: Dictionary = state.quests[quest_id]
	entry["status"] = "completed"
	entry["completed_day"] = int(state.calendar.get("absolute_day", 0))
	state.quests[quest_id] = entry
	var definition: Dictionary = definitions[quest_id]
	return {
		"ok": true,
		"quest_id": quest_id,
		"status": "completed",
		"rewards": definition.get("rewards", []).duplicate(true)
	}

func get_definition(quest_id: String) -> Dictionary:
	var definition: Variant = definitions.get(quest_id, {})
	return definition.duplicate(true) if definition is Dictionary else {}

func _entry_status(entry: Variant) -> String:
	if entry is Dictionary:
		return str(entry.get("status", "available"))
	if entry is String:
		return entry
	return "available"

func _failure(message: String) -> Dictionary:
	last_error = message
	return {"ok": false, "quest_id": "", "status": "", "rewards": [], "error": message}

func _fail(message: String) -> bool:
	last_error = message
	return false
