extends RefCounted
## 纯日历规则：不持有游戏状态、不依赖场景树，便于独立测试。

static func is_leap_year(year: int) -> bool:
	return year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)

static func days_in_month(year: int, month: int) -> int:
	if month < 1 or month > 12:
		return 0
	var month_lengths: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	if month == 2 and is_leap_year(year):
		return 29
	return month_lengths[month - 1]

static func next_date(year: int, month: int, day: int) -> Dictionary:
	if month < 1 or month > 12:
		return {"year":year, "month":1, "day":1}
	var safe_day := clampi(day, 1, days_in_month(year, month))
	if safe_day < days_in_month(year, month):
		return {"year":year, "month":month, "day":safe_day + 1}
	if month < 12:
		return {"year":year, "month":month + 1, "day":1}
	return {"year":year + 1, "month":1, "day":1}

static func season_name(month: int) -> String:
	if month >= 3 and month <= 5:
		return "春季"
	if month >= 6 and month <= 8:
		return "夏季"
	if month >= 9 and month <= 11:
		return "秋季"
	return "冬季"
