extends SceneTree

const Catalog = preload("res://scripts/game_catalog.gd")

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	assert(Catalog.validate(), "Gameplay catalog validation failed: " + Catalog.load_error())
	var food := Catalog.food_effects()
	var goods := Catalog.department_goods()
	var sell_prices := Catalog.market_sell_prices()
	var recipes := Catalog.cooking_recipes()
	assert(food.has("窝头") and food.has("鸡蛋饼") and food.has("白菜炖土豆"), "Food effects should include all current prepared foods.")
	assert(goods.has("肥皂") and goods.has("暖水瓶"), "Department store goods should be data-driven.")
	assert(sell_prices.has("白菜") and sell_prices.has("鸡蛋"), "Market sell prices should be data-driven.")
	assert(recipes.has("wotou") and recipes.has("egg_pancake") and recipes.has("cabbage_stew"), "Cooking recipes should include all current dishes.")
	for recipe_id in recipes:
		var recipe: Dictionary = recipes[recipe_id]
		assert(not recipe.get("ingredients", {}).is_empty(), "Every recipe needs ingredients.")
		assert(int(recipe.get("count", 0)) > 0, "Every recipe needs a positive output count.")
	print("Data-driven gameplay catalog tests passed.")
	quit()
