extends RefCounted
class_name NPCSchedule
## 按星期、季节、天气和时段解析 NPC 日程。场景移动由调用方执行。

const MINUTES_PER_DAY: int = 1440

func resolve_activity(schedule: Array[Dictionary], minute_of_day: int, weekday: int, season: String, weather: String, fallback: Dictionary = {}) -> Dictionary:
	var minute: int = posmod(minute_of_day, MINUTES_PER_DAY)
	var candidates: Array[Dictionary] = []
	for entry in schedule:
		if not _matches_filters(entry, weekday, season, weather):
			continue
		if _contains_minute(entry, minute):
			candidates.append(entry)
	if candidates.is_empty():
		return fallback.duplicate(true)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("priority", 0)) > int(b.get("priority", 0))
	)
	return candidates[0].duplicate(true)

func build_timeline(schedule: Array[Dictionary], weekday: int, season: String, weather: String, fallback: Dictionary = {}) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for entry in schedule:
		if _matches_filters(entry, weekday, season, weather):
			entries.append(entry.duplicate(true))
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("start_minute", 0)) < int(b.get("start_minute", 0))
	)
	if not fallback.is_empty():
		entries.append(fallback.duplicate(true))
	return entries

func _matches_filters(entry: Dictionary, weekday: int, season: String, weather: String) -> bool:
	var weekdays: Array = entry.get("weekdays", [])
	if not weekdays.is_empty() and not weekdays.has(weekday):
		return false
	var seasons: Array = entry.get("seasons", [])
	if not seasons.is_empty() and not seasons.has(season):
		return false
	var weathers: Array = entry.get("weather", [])
	if not weathers.is_empty() and not weathers.has(weather):
		return false
	return true

func _contains_minute(entry: Dictionary, minute: int) -> bool:
	var start: int = posmod(int(entry.get("start_minute", 0)), MINUTES_PER_DAY)
	var finish: int = posmod(int(entry.get("end_minute", MINUTES_PER_DAY)), MINUTES_PER_DAY)
	if start == finish:
		return true
	if start < finish:
		return minute >= start and minute < finish
	return minute >= start or minute < finish
