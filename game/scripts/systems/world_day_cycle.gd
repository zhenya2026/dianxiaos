extends RefCounted
## Pure reducer for the predictable part of a new in-game day.
## Random weather, farming growth, memories and presentation remain owned by their systems.

const CalendarRules = preload("res://scripts/calendar_rules.gd")

static func advance_day(snapshot: Dictionary) -> Dictionary:
	var next := snapshot.duplicate(true)
	var year := int(next.get("year", 1982))
	var month := int(next.get("month", 3))
	var date_day := int(next.get("date_day", 1))
	var absolute_day := int(next.get("absolute_day", 1))
	var health := int(next.get("health", 100))

	var next_date: Dictionary = CalendarRules.next_date(year, month, date_day)
	next["year"] = int(next_date.year)
	next["month"] = int(next_date.month)
	next["date_day"] = int(next_date.day)
	next["absolute_day"] = maxi(1, absolute_day) + 1
	next["energy"] = 100
	next["health"] = mini(100, maxi(0, health) + 5)
	next["shop_stock"] = {
		"白菜": 10,
		"玉米面": 8,
		"鸡蛋": 6,
		"土豆": 10,
		"窝头": 20,
		"白菜种子": 8,
		"土豆种": 8,
		"葱种": 8
	}
	return next
