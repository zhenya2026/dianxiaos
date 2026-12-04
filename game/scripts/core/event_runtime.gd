extends RefCounted
class_name GameEventRuntime
## 数据驱动事件解释器。
## 只解析条件并产出有序动作，不直接操纵场景节点；由游戏系统消费 actions。

const SUPPORTED_COMMANDS := [
	"set_flag", "give_item", "remove_item", "modify_relationship",
	"start_quest", "complete_quest", "warp", "play_animation", "set_weather"
]
const SUPPORTED_CONDITIONS := [
	"flag_true", "flag_false", "season_is", "day_at_least",
	"relationship_at_least", "has_item", "choice_is"
]
const SUPPORTED_SEASONS := ["spring", "summer", "autumn", "winter"]

var last_error := ""

func resolve_event(event_data: Dictionary, state: GameState, context: Dictionary = {}) -> Dictionary:
	last_error = ""
	var event_id := str(event_data.get("id", ""))
	if event_id.is_empty():
		return _failure("事件缺少稳定 ID。")
	if int(event_data.get("schema_version", 0)) != 1:
		return _failure("事件版本不受支持：" + event_id)
	var conditions: Variant = event_data.get("conditions", [])
	if not (conditions is Array):
		return _failure("事件 conditions 必须是数组：" + event_id)
	for condition_variant in conditions:
		if not (condition_variant is Dictionary):
			return _failure("事件条件必须是对象：" + event_id)
		var condition: Dictionary = condition_variant
		if not _validate_condition(condition):
			return _failure("%s：%s" % [event_id, last_error])
		if not _condition_matches(condition, state, context):
			return {"ok": true, "started": false, "event_id": event_id, "actions": []}
	var steps: Variant = event_data.get("steps", [])
	if not (steps is Array) or steps.is_empty():
		return _failure("事件 steps 不能为空：" + event_id)
	var actions: Array[Dictionary] = []
	for step_variant in steps:
		if not (step_variant is Dictionary):
			return _failure("事件步骤必须是对象：" + event_id)
		var step: Dictionary = step_variant
		var command := str(step.get("command", ""))
		if command not in SUPPORTED_COMMANDS:
			return _failure("事件包含不支持的命令：%s/%s" % [event_id, command])
		var args: Variant = step.get("args", {})
		if not (args is Dictionary):
			return _failure("事件命令参数必须是对象：%s/%s" % [event_id, command])
		if not _validate_command(command, args):
			return _failure("事件命令参数无效：%s/%s" % [event_id, command])
		actions.append({"command": command, "args": args.duplicate(true)})
	return {"ok": true, "started": true, "event_id": event_id, "actions": actions}

func _validate_condition(condition: Dictionary) -> bool:
	var kind := str(condition.get("type", ""))
	if kind not in SUPPORTED_CONDITIONS:
		last_error = "不支持的事件条件：" + kind
		return false
	if kind in ["flag_true", "flag_false", "relationship_at_least", "has_item"]:
		if str(condition.get("key", "")).is_empty():
			last_error = "事件条件缺少 key：" + kind
			return false
	if kind == "season_is" and str(condition.get("value", "")) not in SUPPORTED_SEASONS:
		last_error = "事件季节条件无效。"
		return false
	if kind in ["day_at_least", "relationship_at_least"]:
		if not _is_number(condition.get("value", null)) or float(condition.get("value", -1)) < 0:
			last_error = "事件数值条件必须是非负数：" + kind
			return false
	if kind == "has_item":
		if not _is_number(condition.get("count", 1)) or int(condition.get("count", 1)) < 1:
			last_error = "物品数量条件必须是正整数。"
			return false
	if kind == "choice_is" and str(condition.get("value", "")).is_empty():
		last_error = "选项条件缺少 value。"
		return false
	return true

func _is_number(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT]

func _condition_matches(condition: Dictionary, state: GameState, context: Dictionary) -> bool:
	var kind := str(condition.get("type", ""))
	var key := str(condition.get("key", ""))
	match kind:
		"flag_true":
			return bool(state.world_flags.get(key, false))
		"flag_false":
			return not bool(state.world_flags.get(key, false))
		"season_is":
			return str(state.calendar.get("season", "")) == str(condition.get("value", ""))
		"day_at_least":
			return int(state.calendar.get("absolute_day", 0)) >= int(condition.get("value", 0))
		"relationship_at_least":
			return int(state.relationships.get(key, 0)) >= int(condition.get("value", 0))
		"has_item":
			return int(state.inventory.get(key, 0)) >= int(condition.get("count", 1))
		"choice_is":
			return str(context.get("choice_id", "")) == str(condition.get("value", ""))
	return false

func _validate_command(command: String, args: Dictionary) -> bool:
	match command:
		"set_flag":
			return not str(args.get("key", "")).is_empty() and args.has("value")
		"give_item", "remove_item":
			return not str(args.get("item_id", "")).is_empty() and int(args.get("count", 0)) > 0
		"modify_relationship":
			return not str(args.get("npc_id", "")).is_empty() and args.has("delta")
		"start_quest", "complete_quest":
			return not str(args.get("quest_id", "")).is_empty()
		"warp":
			return not str(args.get("map_id", "")).is_empty() and args.get("spawn_id", null) is String
		"play_animation":
			return not str(args.get("actor_id", "")).is_empty() and not str(args.get("animation", "")).is_empty()
		"set_weather":
			return str(args.get("weather", "")) in ["sunny", "cloudy", "rain", "snow", "wind"]
	return false

func _failure(message: String) -> Dictionary:
	last_error = message
	return {"ok": false, "started": false, "event_id": "", "actions": [], "error": message}
