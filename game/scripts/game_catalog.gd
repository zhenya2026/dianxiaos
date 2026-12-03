extends RefCounted
## 清河生活模拟数据目录：食品效果、供销社商品、集市售价和烹饪配方。

const CATALOG_PATH := "res://data/economy/catalog.json"

static var _loaded := false
static var _load_ok := false
static var _load_error := ""
static var _catalog: Dictionary = {}

static func validate() -> bool:
	_ensure_loaded()
	return _load_ok

static func load_error() -> String:
	_ensure_loaded()
	return _load_error

static func food_effects() -> Dictionary:
	_ensure_loaded()
	return _section("food_effects")

static func department_goods() -> Dictionary:
	_ensure_loaded()
	return _section("department_goods")

static func market_sell_prices() -> Dictionary:
	_ensure_loaded()
	return _section("market_sell_prices")

static func cooking_recipes() -> Dictionary:
	_ensure_loaded()
	return _section("cooking_recipes")

static func _section(section_name: String) -> Dictionary:
	var value: Variant = _catalog.get(section_name, {})
	return value.duplicate(true) if value is Dictionary else {}

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(CATALOG_PATH):
		_fail("找不到生活模拟数据目录：" + CATALOG_PATH)
		return
	var file := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		_fail("无法打开生活模拟数据目录：" + CATALOG_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary) or int(parsed.get("schema_version", 0)) != 1:
		_fail("生活模拟数据 JSON 格式无效或版本不受支持。")
		return
	for section_name in ["food_effects", "department_goods", "market_sell_prices", "cooking_recipes"]:
		if not (parsed.get(section_name, null) is Dictionary):
			_fail("生活模拟数据缺少对象：" + section_name)
			return
	_catalog = parsed
	if not _validate_prices(_catalog["department_goods"]) or not _validate_prices(_catalog["market_sell_prices"]):
		_fail("商品价格必须为正数。")
		return
	for item_name in _catalog["food_effects"]:
		var effect: Variant = _catalog["food_effects"][item_name]
		if not (effect is Dictionary) or not effect.has("energy") or not effect.has("health") or str(effect.get("memory", "")).is_empty():
			_fail("食品效果字段不完整：" + str(item_name))
			return
	for recipe_id in _catalog["cooking_recipes"]:
		var recipe: Variant = _catalog["cooking_recipes"][recipe_id]
		if not (recipe is Dictionary) or not (recipe.get("ingredients", null) is Dictionary) or recipe["ingredients"].is_empty():
			_fail("烹饪配方缺少原料：" + str(recipe_id))
			return
		if str(recipe.get("output", "")).is_empty() or int(recipe.get("count", 0)) <= 0 or int(recipe.get("energy_cost", -1)) < 0:
			_fail("烹饪配方产出或消耗无效：" + str(recipe_id))
			return
		if str(recipe.get("memory", "")).is_empty() or str(recipe.get("result", "")).is_empty():
			_fail("烹饪配方缺少反馈文本：" + str(recipe_id))
			return
	_load_ok = true

static func _validate_prices(prices: Dictionary) -> bool:
	if prices.is_empty():
		return false
	for item_name in prices:
		var price: Variant = prices[item_name]
		if typeof(price) not in [TYPE_INT, TYPE_FLOAT] or float(price) <= 0.0:
			return false
	return true

static func _fail(message: String) -> void:
	_load_error = message
	_load_ok = false
	push_error(message)
