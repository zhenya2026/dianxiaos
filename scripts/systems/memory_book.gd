extends RefCounted
class_name MemoryBook
## 只记录真实发生过的游戏事件；不因完成章节而伪造照片或回忆。

signal memory_added(entry: Dictionary)

var _entries: Array[Dictionary] = []
var _known_ids: Dictionary = {}

func record_memory(memory_id: String, title: String, description: String, day: int, time_label: String, location_id: String, participants: Array[String] = [], category: String = "daily", tags: Array[String] = [], photo_path: String = "") -> bool:
	if memory_id.is_empty() or title.is_empty() or _known_ids.has(memory_id):
		return false
	var entry: Dictionary = {
		"id": memory_id,
		"title": title,
		"description": description,
		"day": maxi(day, 0),
		"time": time_label,
		"location": location_id,
		"participants": participants.duplicate(),
		"category": category,
		"tags": tags.duplicate(),
		"photo_path": photo_path,
		"recorded_at": Time.get_unix_time_from_system()
	}
	_entries.append(entry)
	_known_ids[memory_id] = true
	_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("day", 0)) == int(b.get("day", 0)):
			return str(a.get("time", "")) < str(b.get("time", ""))
		return int(a.get("day", 0)) < int(b.get("day", 0))
	)
	memory_added.emit(entry.duplicate(true))
	return true

func has_memory(memory_id: String) -> bool:
	return _known_ids.has(memory_id)

func get_entries(category: String = "", participant_id: String = "", tag: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in _entries:
		if not category.is_empty() and str(entry.get("category", "")) != category:
			continue
		if not participant_id.is_empty() and not entry.get("participants", []).has(participant_id):
			continue
		if not tag.is_empty() and not entry.get("tags", []).has(tag):
			continue
		result.append(entry.duplicate(true))
	return result

func get_chapter_entries(chapter_tag: String) -> Array[Dictionary]:
	return get_entries("", "", chapter_tag)

func get_count() -> int:
	return _entries.size()

func to_dict() -> Dictionary:
	return {"version": 1, "entries": _entries.duplicate(true)}

func from_dict(data: Dictionary) -> void:
	_entries.clear()
	_known_ids.clear()
	var incoming: Variant = data.get("entries", [])
	if not incoming is Array:
		return
	for raw in incoming:
		if not raw is Dictionary:
			continue
		var memory_id: String = str(raw.get("id", ""))
		if memory_id.is_empty() or _known_ids.has(memory_id):
			continue
		_entries.append(raw.duplicate(true))
		_known_ids[memory_id] = true
	_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("day", 0)) == int(b.get("day", 0)):
			return str(a.get("time", "")) < str(b.get("time", ""))
		return int(a.get("day", 0)) < int(b.get("day", 0))
	)
