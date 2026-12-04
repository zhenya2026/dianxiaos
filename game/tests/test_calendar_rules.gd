extends SceneTree

const CalendarRules = preload("res://scripts/calendar_rules.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	assert(CalendarRules.is_leap_year(2000), "Gregorian century years divisible by 400 are leap years.")
	assert(not CalendarRules.is_leap_year(1900), "Gregorian century years not divisible by 400 are common years.")
	assert(CalendarRules.is_leap_year(1984))
	assert(not CalendarRules.is_leap_year(1982))
	assert(CalendarRules.days_in_month(1982, 2) == 28)
	assert(CalendarRules.days_in_month(1984, 2) == 29)
	assert(CalendarRules.days_in_month(1982, 13) == 0)
	assert(CalendarRules.next_date(1982, 3, 31) == {"year":1982, "month":4, "day":1})
	assert(CalendarRules.next_date(1982, 12, 31) == {"year":1983, "month":1, "day":1})
	assert(CalendarRules.next_date(2000, 2, 28) == {"year":2000, "month":2, "day":29})
	assert(CalendarRules.next_date(1900, 2, 28) == {"year":1900, "month":3, "day":1})
	assert(CalendarRules.season_name(3) == "春季")
	assert(CalendarRules.season_name(6) == "夏季")
	assert(CalendarRules.season_name(9) == "秋季")
	assert(CalendarRules.season_name(12) == "冬季")
	print("Calendar date and season tests passed.")
	quit()
