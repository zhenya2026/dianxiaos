extends SceneTree

const DayCycle = preload("res://scripts/systems/world_day_cycle.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var base := {
		"year": 1982, "month": 3, "date_day": 1,
		"absolute_day": 1, "energy": 17, "health": 96,
		"shop_stock": {"白菜": 0, "旧商品": 4},
		"unrelated": {"keep": true}
	}
	var first: Dictionary = DayCycle.advance_day(base)
	assert(first.year == 1982 and first.month == 3 and first.date_day == 2)
	assert(first.absolute_day == 2)
	assert(first.energy == 100 and first.health == 100)
	assert(first.shop_stock["白菜"] == 10 and not first.shop_stock.has("旧商品"))
	assert(first.unrelated.keep)
	assert(base.date_day == 1 and base.energy == 17, "The reducer must not mutate the input snapshot.")

	var month_end: Dictionary = DayCycle.advance_day({
		"year": 1982, "month": 3, "date_day": 31,
		"absolute_day": 31, "energy": 0, "health": 40
	})
	assert(month_end.month == 4 and month_end.date_day == 1)
	assert(month_end.energy == 100 and month_end.health == 45)

	var year_end: Dictionary = DayCycle.advance_day({
		"year": 1982, "month": 12, "date_day": 31,
		"absolute_day": 306, "energy": 0, "health": 100
	})
	assert(year_end.year == 1983 and year_end.month == 1 and year_end.date_day == 1)
	assert(year_end.health == 100, "Health must never exceed its cap.")

	print("World day cycle tests passed.")
	quit()
