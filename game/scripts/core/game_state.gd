extends RefCounted
class_name GameState
## 纯运行时状态容器；不持有节点引用，便于存档、测试和版本迁移。

const CURRENT_SCHEMA_VERSION := 3

var schema_version := CURRENT_SCHEMA_VERSION
var calendar: Dictionary = {"absolute_day": 0, "season": "spring", "day_of_season": 1, "minutes_of_day": 360}
var player: Dictionary = {"position": [0.0, 0.0], "energy": 100, "health": 100, "money": 0}
var inventory: Dictionary = {}
var relationships: Dictionary = {}
var quests: Dictionary = {}
var world_flags: Dictionary = {}
var system_data: Dictionary = {}

func to_dictionary() -> Dictionary:
	return {
		"schema_version": CURRENT_SCHEMA_VERSION,
		"calendar": calendar.duplicate(true),
		"player": player.duplicate(true),
		"inventory": inventory.duplicate(true),
		"relationships": relationships.duplicate(true),
		"quests": quests.duplicate(true),
		"world_flags": world_flags.duplicate(true),
		"system_data": system_data.duplicate(true)
	}

func from_dictionary(data: Dictionary) -> bool:
	var version := int(data.get("schema_version", 0))
	if version < 1 or version > CURRENT_SCHEMA_VERSION:
		return false
	var required := ["calendar", "player", "inventory", "relationships", "quests", "world_flags"]
	for key in required:
		if not (data.get(key, null) is Dictionary):
			return false
	calendar = data["calendar"].duplicate(true)
	player = data["player"].duplicate(true)
	inventory = data["inventory"].duplicate(true)
	relationships = data["relationships"].duplicate(true)
	quests = data["quests"].duplicate(true)
	world_flags = data["world_flags"].duplicate(true)
	system_data = data.get("system_data", {}).duplicate(true) if data.get("system_data", {}) is Dictionary else {}
	schema_version = CURRENT_SCHEMA_VERSION
	return true
