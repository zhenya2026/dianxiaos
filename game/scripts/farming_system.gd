extends RefCounted
## 原创清河菜园系统。逻辑与存档状态独立于地图渲染和主场景 UI。

const CATALOG_PATH := "res://data/farming/crops.json"
const VALID_SEASONS := ["spring", "summer", "autumn", "winter"]

var crops: Dictionary = {}
var load_error := ""

func _init() -> void:
	_load_catalog()

func is_valid() -> bool:
	return load_error.is_empty() and not crops.is_empty()

func create_plot(plot_id: String) -> Dictionary:
	return {
		"plot_id": plot_id,
		"crop_id": "",
		"planted_day": -1,
		"growth": 0,
		"watered_day": -1,
		"ready": false
	}

func plant(plot: Dictionary, crop_id: String, absolute_day: int, season: String) -> Dictionary:
	if not is_valid():
		return _result(false, "菜种资料尚未准备好。")
	if not crops.has(crop_id):
		return _result(false, "没有这种种子。")
	if not str(plot.get("crop_id", "")).is_empty():
		return _result(false, "这块地已经种了东西。")
	if absolute_day < 0 or season not in VALID_SEASONS:
		return _result(false, "日期或季节无效。")
	var crop: Dictionary = crops[crop_id]
	if season not in crop.get("seasons", []):
		return _result(false, "%s不适合在这个季节播种。" % str(crop.get("name", "作物")))
	plot["crop_id"] = crop_id
	plot["planted_day"] = absolute_day
	plot["growth"] = 0
	plot["watered_day"] = -1
	plot["ready"] = false
	return _result(true, "你把%s种进了菜畦。" % str(crop.get("name", "种子")))

func water(plot: Dictionary, absolute_day: int) -> Dictionary:
	if str(plot.get("crop_id", "")).is_empty():
		return _result(false, "这块地还没有种东西。")
	if bool(plot.get("ready", false)):
		return _result(false, "作物已经成熟，不需要再浇水。")
	if int(plot.get("watered_day", -1)) == absolute_day:
		return _result(false, "今天已经浇过水了。")
	plot["watered_day"] = absolute_day
	return _result(true, "泥土湿润了，记得明天再来看看。")

func advance_day(plot: Dictionary, new_absolute_day: int, weather: String = "晴") -> Dictionary:
	if str(plot.get("crop_id", "")).is_empty() or bool(plot.get("ready", false)):
		return _result(false, "这块地今天没有需要生长的作物。")
	var crop: Dictionary = crops.get(str(plot.get("crop_id", "")), {})
	if crop.is_empty():
		return _result(false, "存档里的作物编号不存在。")
	var watered_yesterday := int(plot.get("watered_day", -1)) == new_absolute_day - 1
	var rain := weather in ["小雨", "阵雨", "大雨"]
	if watered_yesterday or rain:
		plot["growth"] = mini(int(crop.get("growth_days", 1)), int(plot.get("growth", 0)) + 1)
		plot["ready"] = int(plot["growth"]) >= int(crop.get("growth_days", 1))
	plot["watered_day"] = -1
	if bool(plot.get("ready", false)):
		return _result(true, "%s成熟了，可以收获了！" % str(crop.get("name", "作物")))
	return _result(watered_yesterday or rain, "作物又长了一天。" if watered_yesterday or rain else "土地有些干，今天没有长大。")

func harvest(plot: Dictionary) -> Dictionary:
	var crop_id := str(plot.get("crop_id", ""))
	if crop_id.is_empty() or not bool(plot.get("ready", false)):
		return _result(false, "作物还没有成熟。")
	var crop: Dictionary = crops.get(crop_id, {})
	if crop.is_empty():
		return _result(false, "找不到这株作物的资料。")
	var yield_count := randi_range(int(crop.get("yield_min", 1)), int(crop.get("yield_max", 1)))
	var reward := {
		"item": str(crop.get("harvest_item", "")),
		"count": yield_count,
		"sell_price": float(crop.get("sell_price", 0.0))
	}
	var plot_id := str(plot.get("plot_id", ""))
	plot.clear()
	plot.merge(create_plot(plot_id), true)
	return {"ok": true, "message": "收下了%s。" % str(crop.get("name", "作物")), "reward": reward}

func progress(plot: Dictionary) -> float:
	var crop: Dictionary = crops.get(str(plot.get("crop_id", "")), {})
	if crop.is_empty():
		return 0.0
	return clampf(float(plot.get("growth", 0)) / float(maxi(1, int(crop.get("growth_days", 1)))), 0.0, 1.0)

func validate_plot(plot: Dictionary) -> bool:
	var crop_id := str(plot.get("crop_id", ""))
	if crop_id.is_empty():
		return int(plot.get("growth", 0)) == 0 and not bool(plot.get("ready", false))
	if not crops.has(crop_id):
		return false
	var crop: Dictionary = crops[crop_id]
	var growth := int(plot.get("growth", -1))
	return growth >= 0 and growth <= int(crop.get("growth_days", 0)) and bool(plot.get("ready", false)) == (growth >= int(crop.get("growth_days", 0)))

func serialize_plots(plots: Array) -> Array:
	var saved: Array = []
	for plot_variant in plots:
		if not (plot_variant is Dictionary) or not validate_plot(plot_variant):
			continue
		saved.append(plot_variant.duplicate(true))
	return saved

func restore_plots(saved_plots: Array) -> Array:
	var restored: Array = []
	for plot_variant in saved_plots:
		if not (plot_variant is Dictionary):
			continue
		var plot: Dictionary = plot_variant.duplicate(true)
		if validate_plot(plot):
			restored.append(plot)
	return restored

func _load_catalog() -> void:
	if not FileAccess.file_exists(CATALOG_PATH):
		load_error = "找不到作物资料：" + CATALOG_PATH
		return
	var file := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		load_error = "无法读取作物资料：" + CATALOG_PATH
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary) or int(parsed.get("schema_version", 0)) != 1 or not (parsed.get("crops", null) is Dictionary):
		load_error = "作物资料格式无效。"
		return
	var parsed_crops: Dictionary = parsed["crops"]
	for crop_id in parsed_crops:
		var crop: Variant = parsed_crops[crop_id]
		if not (crop is Dictionary):
			load_error = "作物条目不是对象：" + str(crop_id)
			return
		if str(crop.get("name", "")).is_empty() or str(crop.get("seed_name", "")).is_empty() or str(crop.get("harvest_item", "")).is_empty():
			load_error = "作物缺少名称或产物：" + str(crop_id)
			return
		if int(crop.get("growth_days", 0)) <= 0 or float(crop.get("seed_cost", 0.0)) <= 0.0 or float(crop.get("sell_price", 0.0)) <= 0.0:
			load_error = "作物生长天数或价格无效：" + str(crop_id)
			return
		if int(crop.get("yield_min", 0)) <= 0 or int(crop.get("yield_max", 0)) < int(crop.get("yield_min", 0)):
			load_error = "作物收获数量范围无效：" + str(crop_id)
			return
		var seasons: Variant = crop.get("seasons", null)
		if not (seasons is Array) or seasons.is_empty():
			load_error = "作物季节列表无效：" + str(crop_id)
			return
		for season in seasons:
			if str(season) not in VALID_SEASONS:
				load_error = "作物包含未知季节：" + str(crop_id)
				return
	crops = parsed_crops.duplicate(true)

func _result(ok: bool, message: String) -> Dictionary:
	return {"ok": ok, "message": message}
