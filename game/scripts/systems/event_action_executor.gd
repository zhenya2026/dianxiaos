extends RefCounted
class_name GameEventActionExecutor
## 事件动作事务执行器。先在状态副本上执行全部动作，全部成功后才提交，避免半套剧情结果。

const VALID_WEATHER := ["sunny", "cloudy", "rain", "snow", "wind"]
const VALID_REWARD_TYPES := ["item", "money", "flag", "relationship"]

func execute(actions: Array, state: GameState, quest_system: GameQuestSystem = null) -> Dictionary:
	if state == null:
		return _failure("事件执行缺少游戏状态。")
	var working_state := GameState.new()
	if not working_state.from_dictionary(state.to_dictionary()):
		return _failure("无法创建事件事务状态副本。")
	var presentation_effects: Array[Dictionary] = []
	for action_variant in actions:
		if not (action_variant is Dictionary):
			return _failure("事件动作必须是对象。")
		var action: Dictionary = action_variant
		var command := str(action.get("command", ""))
		var args: Variant = action.get("args", {})
		if not (args is Dictionary):
			return _failure("事件动作参数必须是对象：" + command)
		var result := _apply_action(command, args, working_state, quest_system)
		if not result.get("ok", false):
			return _failure(str(result.get("error", "事件动作执行失败：" + command)))
		for effect_variant in result.get("effects", []):
			if effect_variant is Dictionary:
				presentation_effects.append(effect_variant.duplicate(true))
	if not state.from_dictionary(working_state.to_dictionary()):
		return _failure("事件事务提交失败，原状态未被主动覆盖。")
	return {"ok": true, "effects": presentation_effects}

func _apply_action(command: String, args: Dictionary, state: GameState, quest_system: GameQuestSystem) -> Dictionary:
	match command:
		"set_flag":
			var key := str(args.get("key", ""))
			if key.is_empty() or typeof(args.get("value", null)) != TYPE_BOOL:
				return _action_failure("set_flag 参数无效。")
			state.world_flags[key] = args["value"]
		"give_item":
			var item_id := str(args.get("item_id", ""))
			var count := _positive_integer(args.get("count", null))
			if item_id.is_empty() or count < 1:
				return _action_failure("give_item 参数无效。")
			state.inventory[item_id] = int(state.inventory.get(item_id, 0)) + count
		"remove_item":
			var remove_id := str(args.get("item_id", ""))
			var remove_count := _positive_integer(args.get("count", null))
			if remove_id.is_empty() or remove_count < 1 or int(state.inventory.get(remove_id, 0)) < remove_count:
				return _action_failure("remove_item 物品数量不足或参数无效：" + remove_id)
			state.inventory[remove_id] = int(state.inventory.get(remove_id, 0)) - remove_count
			if int(state.inventory[remove_id]) == 0:
				state.inventory.erase(remove_id)
		"modify_relationship":
			var npc_id := str(args.get("npc_id", ""))
			if npc_id.is_empty() or not _is_number(args.get("delta", null)):
				return _action_failure("modify_relationship 参数无效。")
			state.relationships[npc_id] = clampi(int(state.relationships.get(npc_id, 0)) + int(args["delta"]), 0, 100)
		"start_quest":
			if quest_system == null:
				return _action_failure("未提供任务系统，无法启动任务。")
			var started := quest_system.start_quest(str(args.get("quest_id", "")), state)
			if not started.get("ok", false):
				return _action_failure(str(started.get("error", "任务启动失败。")))
		"complete_quest":
			if quest_system == null:
				return _action_failure("未提供任务系统，无法完成任务。")
			var completed := quest_system.complete_quest(str(args.get("quest_id", "")), state)
			if not completed.get("ok", false):
				return _action_failure(str(completed.get("error", "任务尚未完成。")))
			for reward_variant in completed.get("rewards", []):
				if not (reward_variant is Dictionary):
					return _action_failure("任务奖励格式无效。")
				var reward_result := _apply_reward(reward_variant, state)
				if not reward_result.get("ok", false):
					return reward_result
		"warp":
			var map_id := str(args.get("map_id", ""))
			var spawn_id := str(args.get("spawn_id", ""))
			if map_id.is_empty() or spawn_id.is_empty():
				return _action_failure("warp 参数无效。")
			return {"ok": true, "effects": [{"type": "warp", "map_id": map_id, "spawn_id": spawn_id}]}
		"play_animation":
			var actor_id := str(args.get("actor_id", ""))
			var animation := str(args.get("animation", ""))
			if actor_id.is_empty() or animation.is_empty():
				return _action_failure("play_animation 参数无效。")
			return {"ok": true, "effects": [{"type": "play_animation", "actor_id": actor_id, "animation": animation}]}
		"set_weather":
			var weather := str(args.get("weather", ""))
			if weather not in VALID_WEATHER:
				return _action_failure("set_weather 天气类型无效。")
			state.system_data["weather"] = weather
			return {"ok": true, "effects": [{"type": "set_weather", "weather": weather}]}
		_:
			return _action_failure("事件命令不受支持：" + command)
	return {"ok": true, "effects": []}

func _apply_reward(reward: Dictionary, state: GameState) -> Dictionary:
	var reward_type := str(reward.get("type", ""))
	match reward_type:
		"item":
			var item_id := str(reward.get("item_id", ""))
			var amount := _positive_integer(reward.get("amount", null))
			if item_id.is_empty() or amount < 1:
				return _action_failure("任务物品奖励参数无效。")
			state.inventory[item_id] = int(state.inventory.get(item_id, 0)) + amount
		"money":
			if not _is_number(reward.get("amount", null)) or float(reward["amount"]) < 0:
				return _action_failure("任务金钱奖励参数无效。")
			state.player["money"] = float(state.player.get("money", 0)) + float(reward["amount"])
		"flag":
			var key := str(reward.get("key", ""))
			if key.is_empty() or typeof(reward.get("value", null)) != TYPE_BOOL:
				return _action_failure("任务标记奖励参数无效。")
			state.world_flags[key] = reward["value"]
		"relationship":
			var npc_id := str(reward.get("npc_id", ""))
			if npc_id.is_empty() or not _is_number(reward.get("amount", null)):
				return _action_failure("任务关系奖励参数无效。")
			state.relationships[npc_id] = clampi(int(state.relationships.get(npc_id, 0)) + int(reward["amount"]), 0, 100)
		_:
			return _action_failure("任务奖励类型不受支持：" + reward_type)
	return {"ok": true, "effects": []}

func _positive_integer(value: Variant) -> int:
	if typeof(value) != TYPE_INT:
		return 0
	return int(value) if int(value) > 0 else 0

func _is_number(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT]

func _action_failure(message: String) -> Dictionary:
	return {"ok": false, "error": message, "effects": []}

func _failure(message: String) -> Dictionary:
	return {"ok": false, "error": message, "effects": []}
