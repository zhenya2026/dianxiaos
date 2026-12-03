extends RefCounted
## 清河河岸钓鱼判定。以独立数据表定义鱼种、季节、时段、天气和技能门槛。

const CATALOG_PATH := "res://data/fishing/fish.json"
var fish_catalog: Dictionary = {}
var load_error := ""

func _init() -> void:
	_load_catalog()

func is_valid() -> bool:
	return load_error.is_empty() and not fish_catalog.is_empty()

func resolve_cast(season: String, minute_of_day: int, weather: String, skill: int, bite_roll: float, fish_roll: float) -> Dictionary:
	if not is_valid():
		return {"ok": false, "message": "鱼类资料尚未准备好。"}
	if season not in ["spring", "summer", "autumn", "winter"] or minute_of_day < 0 or minute_of_day >= 1440:
		return {"ok": false, "message": "现在不适合判断鱼情。"}
	var candidates: Array[Dictionary] = []
	var total_weight := 0.0
	for fish_id in fish_catalog:
		var fish: Dictionary = fish_catalog[fish_id]
		if season not in fish.get("seasons", []):
			continue
		if minute_of_day < int(fish.get("time_start", 0)) or minute_of_day > int(fish.get("time_end", 1439)):
			continue
		if weather not in fish.get("weather", []):
			continue
		if skill < int(fish.get("min_skill", 0)):
			continue
		candidates.append({"id": str(fish_id), "data": fish})
		total_weight += float(fish.get("weight", 0.0))
	if candidates.is_empty():
		return {"ok": false, "message": "水面很静，今天这个时段鱼不太咬钩。"}
	var bite_chance := clampf(0.48 + float(skill) * 0.08, 0.0, 0.85)
	if bite_roll > bite_chance:
		return {"ok": false, "message": "浮漂轻轻动了一下，又恢复了平静。再等等吧。"}
	var target := clampf(fish_roll, 0.0, 0.999999) * total_weight
	for candidate in candidates:
		var fish: Dictionary = candidate.data
		target -= float(fish.get("weight", 0.0))
		if target < 0.0:
			return {
				"ok": true,
				"fish_id": str(candidate.id),
				"name": str(fish.get("name", "河鱼")),
				"sell_price": float(fish.get("sell_price", 0.0)),
				"message": "你收起鱼竿，钓上了一条%s！" % str(fish.get("name", "河鱼"))
			}
	var last: Dictionary = candidates.back()
	var last_fish: Dictionary = last.data
	return {"ok": true, "fish_id": str(last.id), "name": str(last_fish.name), "sell_price": float(last_fish.sell_price), "message": "你钓上了一条%s！" % str(last_fish.name)}

func _load_catalog() -> void:
	if not FileAccess.file_exists(CATALOG_PATH):
		load_error = "找不到鱼类资料：" + CATALOG_PATH
		return
	var file := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		load_error = "无法读取鱼类资料。"
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary) or int(parsed.get("schema_version", 0)) != 1 or not (parsed.get("fish", null) is Dictionary):
		load_error = "鱼类资料格式无效。"
		return
	for fish_id in parsed.fish:
		var fish: Variant = parsed.fish[fish_id]
		if not (fish is Dictionary) or str(fish.get("name", "")).is_empty() or float(fish.get("weight", 0.0)) <= 0.0 or float(fish.get("sell_price", 0.0)) <= 0.0:
			load_error = "鱼类条目无效：" + str(fish_id)
			return
		if not (fish.get("seasons", null) is Array) or not (fish.get("weather", null) is Array):
			load_error = "鱼类季节或天气资料无效：" + str(fish_id)
			return
	fish_catalog = parsed.fish.duplicate(true)
