extends RefCounted
class_name RelationshipModel
## 多维关系模型。礼物只能增加熟悉度，不能替代守信、陪伴和共同经历。

const DIMENSIONS: Array[String] = ["familiarity", "trust", "closeness", "respect"]
const MAX_VALUE: float = 100.0

var _people: Dictionary = {}

func ensure_person(person_id: String) -> void:
	if person_id.is_empty():
		return
	if not _people.has(person_id):
		_people[person_id] = {
			"familiarity": 0.0,
			"trust": 0.0,
			"closeness": 0.0,
			"respect": 0.0,
			"shared_memories": [],
			"last_interaction_day": -1
		}

func apply_interaction(person_id: String, kind: String, amount: float = 1.0, memory_id: String = "", day: int = -1) -> Dictionary:
	if person_id.is_empty():
		return {}
	ensure_person(person_id)
	var record: Dictionary = _people[person_id]
	var strength: float = clampf(amount, 0.0, 10.0)
	match kind:
		"first_meeting":
			_adjust(record, "familiarity", 8.0 * strength)
		"conversation":
			_adjust(record, "familiarity", 1.5 * strength)
		"gift":
			_adjust(record, "familiarity", 2.0 * strength)
			_adjust(record, "closeness", 0.5 * strength)
		"shared_activity":
			_adjust(record, "familiarity", 1.0 * strength)
			_adjust(record, "closeness", 2.5 * strength)
		"kept_promise":
			_adjust(record, "trust", 4.0 * strength)
			_adjust(record, "respect", 1.0 * strength)
		"helped_in_need":
			_adjust(record, "trust", 3.0 * strength)
			_adjust(record, "closeness", 2.0 * strength)
		"honest_apology":
			_adjust(record, "trust", 2.0 * strength)
		"stood_up_for_them":
			_adjust(record, "trust", 2.0 * strength)
			_adjust(record, "respect", 2.0 * strength)
		"ignored":
			_adjust(record, "closeness", -0.5 * strength)
		"hurtful_words":
			_adjust(record, "trust", -2.0 * strength)
			_adjust(record, "closeness", -1.0 * strength)
		_:
			return get_relationship(person_id)
	if not memory_id.is_empty():
		add_shared_memory(person_id, memory_id)
	if day >= 0:
		record["last_interaction_day"] = day
	_people[person_id] = record
	return get_relationship(person_id)

func add_shared_memory(person_id: String, memory_id: String) -> void:
	if person_id.is_empty() or memory_id.is_empty():
		return
	ensure_person(person_id)
	var record: Dictionary = _people[person_id]
	var memories: Array = record.get("shared_memories", [])
	if not memories.has(memory_id):
		memories.append(memory_id)
	record["shared_memories"] = memories
	_people[person_id] = record

func get_relationship(person_id: String) -> Dictionary:
	if not _people.has(person_id):
		return {
			"familiarity": 0.0,
			"trust": 0.0,
			"closeness": 0.0,
			"respect": 0.0,
			"shared_memories": [],
			"stage": "stranger",
			"bond": 0.0
		}
	var record: Dictionary = _people[person_id].duplicate(true)
	record["stage"] = _stage_for(record)
	record["bond"] = _bond_for(record)
	return record

func get_all_relationships() -> Dictionary:
	var result: Dictionary = {}
	for person_id in _people.keys():
		result[person_id] = get_relationship(str(person_id))
	return result

func _adjust(record: Dictionary, key: String, delta: float) -> void:
	record[key] = clampf(float(record.get(key, 0.0)) + delta, 0.0, MAX_VALUE)

func _bond_for(record: Dictionary) -> float:
	var familiarity: float = float(record.get("familiarity", 0.0))
	var trust: float = float(record.get("trust", 0.0))
	var closeness: float = float(record.get("closeness", 0.0))
	var respect: float = float(record.get("respect", 0.0))
	return snappedf(familiarity * 0.15 + trust * 0.35 + closeness * 0.35 + respect * 0.15, 0.1)

func _stage_for(record: Dictionary) -> String:
	var bond: float = _bond_for(record)
	if bond >= 82.0 and float(record.get("trust", 0.0)) >= 55.0:
		return "confidant"
	if bond >= 60.0:
		return "close_friend"
	if bond >= 35.0:
		return "friend"
	if bond >= 12.0:
		return "acquaintance"
	return "stranger"

func to_dict() -> Dictionary:
	return {"version": 1, "people": _people.duplicate(true)}

func from_dict(data: Dictionary) -> void:
	_people.clear()
	var incoming: Variant = data.get("people", {})
	if not incoming is Dictionary:
		return
	for person_id in incoming.keys():
		var raw: Variant = incoming[person_id]
		if not raw is Dictionary:
			continue
		var record: Dictionary = {
			"familiarity": clampf(float(raw.get("familiarity", 0.0)), 0.0, MAX_VALUE),
			"trust": clampf(float(raw.get("trust", 0.0)), 0.0, MAX_VALUE),
			"closeness": clampf(float(raw.get("closeness", 0.0)), 0.0, MAX_VALUE),
			"respect": clampf(float(raw.get("respect", 0.0)), 0.0, MAX_VALUE),
			"shared_memories": raw.get("shared_memories", []).duplicate(),
			"last_interaction_day": int(raw.get("last_interaction_day", -1))
		}
		_people[str(person_id)] = record
