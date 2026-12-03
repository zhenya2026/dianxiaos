extends RefCounted

const DAY_MINUTES := 24 * 60

const ROUTINES := {
	"王大爷": [
		{"from": 0, "to": 360, "at": Vector2(510, 465), "activity": "在家休息"},
		{"from": 360, "to": 480, "at": Vector2(535, 465), "activity": "街口晨练"},
		{"from": 480, "to": 660, "at": Vector2(565, 465), "activity": "街口下棋"},
		{"from": 660, "to": 780, "at": Vector2(510, 465), "activity": "回家吃饭"},
		{"from": 780, "to": 900, "at": Vector2(565, 465), "activity": "街口下棋"},
		{"from": 900, "to": 1020, "at": Vector2(565, 465), "activity": "街口看报"},
		{"from": 1020, "to": 1320, "at": Vector2(510, 465), "activity": "回院里休息"},
		{"from": 1320, "to": 1440, "at": Vector2(510, 465), "activity": "在家休息"}
	],
	"方婶": [
		{"from": 0, "to": 360, "at": Vector2(430, 500), "activity": "在家休息"},
		{"from": 360, "to": 480, "at": Vector2(485, 500), "activity": "去街口买菜"},
		{"from": 480, "to": 660, "at": Vector2(430, 500), "activity": "在家忙活"},
		{"from": 660, "to": 780, "at": Vector2(485, 500), "activity": "准备午饭"},
		{"from": 780, "to": 1020, "at": Vector2(520, 510), "activity": "街坊串门"},
		{"from": 1020, "to": 1260, "at": Vector2(430, 500), "activity": "准备晚饭"},
		{"from": 1260, "to": 1440, "at": Vector2(430, 500), "activity": "在家休息"}
	],
	"小明": [
		{"from": 0, "to": 360, "at": Vector2(1020, 470), "activity": "睡觉"},
		{"from": 360, "to": 450, "at": Vector2(980, 490), "activity": "准备上学"},
		{"from": 450, "to": 720, "at": Vector2(1080, 470), "activity": "在学校上课"},
		{"from": 720, "to": 780, "at": Vector2(1020, 470), "activity": "回家吃饭"},
		{"from": 780, "to": 1020, "at": Vector2(1080, 470), "activity": "下午上课"},
		{"from": 1020, "to": 1200, "at": Vector2(980, 490), "activity": "放学后玩耍"},
		{"from": 1200, "to": 1440, "at": Vector2(1020, 470), "activity": "回家写作业"}
	],
	"刘大爷": [
		{"from": 0, "to": 360, "at": Vector2(1450, 455), "activity": "在家休息"},
		{"from": 360, "to": 480, "at": Vector2(1500, 455), "activity": "整理摊位", "location": "market"},
		{"from": 480, "to": 540, "at": Vector2(1450, 455), "activity": "集市摆摊", "location": "street"},
		{"from": 540, "to": 1020, "at": Vector2(1100, 520), "activity": "集市摆摊", "location": "market"},
		{"from": 1020, "to": 1140, "at": Vector2(1500, 455), "activity": "收摊回家", "location": "home"},
		{"from": 1140, "to": 1440, "at": Vector2(1450, 455), "activity": "在家休息"}
	],
	"小女孩": [
		{"from": 0, "to": 360, "at": Vector2(850, 480), "activity": "在家休息"},
		{"from": 360, "to": 480, "at": Vector2(900, 500), "activity": "上学路上"},
		{"from": 480, "to": 720, "at": Vector2(900, 500), "activity": "在学校上课"},
		{"from": 720, "to": 840, "at": Vector2(850, 480), "activity": "回家吃饭"},
		{"from": 840, "to": 1020, "at": Vector2(900, 500), "activity": "下午上课"},
		{"from": 1020, "to": 1200, "at": Vector2(850, 480), "activity": "街口玩耍"},
		{"from": 1200, "to": 1440, "at": Vector2(850, 480), "activity": "回家休息"}
	],
	"邮递员": [
		{"from": 0, "to": 360, "at": Vector2(1220, 460), "activity": "休息"},
		{"from": 360, "to": 480, "at": Vector2(1270, 460), "activity": "整理邮件"},
		{"from": 480, "to": 720, "at": Vector2(1220, 460), "activity": "沿街送信"},
		{"from": 720, "to": 840, "at": Vector2(1270, 460), "activity": "午间歇脚"},
		{"from": 840, "to": 1020, "at": Vector2(1220, 460), "activity": "继续送信"},
		{"from": 1020, "to": 1440, "at": Vector2(1220, 460), "activity": "回邮局整理"}
	],
	"赵师傅": [
		{"from": 0, "to": 360, "at": Vector2(900, 520), "activity": "在家休息", "location": "home"},
		{"from": 360, "to": 480, "at": Vector2(900, 520), "activity": "早班前准备", "location": "factory"},
		{"from": 480, "to": 720, "at": Vector2(900, 520), "activity": "在车间检修", "location": "factory"},
		{"from": 720, "to": 780, "at": Vector2(900, 520), "activity": "回家吃饭", "location": "home"},
		{"from": 780, "to": 1020, "at": Vector2(900, 520), "activity": "在车间带徒弟", "location": "factory"},
		{"from": 1020, "to": 1260, "at": Vector2(900, 520), "activity": "收工回家", "location": "home"},
		{"from": 1260, "to": 1440, "at": Vector2(900, 520), "activity": "在家休息", "location": "home"}
	]
}

static func state_for(npc_name: String, minute_of_day: int) -> Dictionary:
	var minute := posmod(minute_of_day, DAY_MINUTES)
	var routine: Array = ROUTINES.get(npc_name, [])
	for entry in routine:
		if minute >= int(entry.from) and minute < int(entry.to):
			var activity := str(entry.activity)
			var location := str(entry.get("location", _location_for_activity(npc_name, activity)))
			return {
				"target": _target_for_location(npc_name, location, entry.at),
				"activity": activity,
				"location": location,
				"present": true
			}
	return {"target": Vector2.ZERO, "activity": "在附近活动", "location": "street", "present": true}

static func _location_for_activity(npc_name: String, activity: String) -> String:
	match npc_name:
		"王大爷":
			return "home" if activity in ["在家休息", "回家吃饭", "回院里休息"] else "street"
		"方婶":
			return "home" if activity in ["在家休息", "在家忙活", "准备午饭", "准备晚饭"] else "street"
		"小明":
			if activity in ["在学校上课", "下午上课"]:
				return "school"
			if activity in ["睡觉", "准备上学", "回家吃饭", "回家写作业"]:
				return "home"
			return "street"
		"刘大爷":
			return "home" if activity == "在家休息" else "street"
		"小女孩":
			if activity in ["在学校上课", "下午上课"]:
				return "school"
			if activity in ["在家休息", "回家吃饭", "回家休息"]:
				return "home"
			return "street"
		"邮递员":
			return "street"
		"赵师傅":
			return "home" if activity in ["在家休息", "回家吃饭", "收工回家"] else "factory"
	return "street"

static func _target_for_location(npc_name: String, location: String, street_target: Vector2) -> Vector2:
	if location == "street":
		return street_target
	match location:
		"home":
			match npc_name:
				"王大爷":
					return Vector2(1120, 520)
				"方婶":
					return Vector2(700, 520)
				"小明":
					return Vector2(900, 520)
				"刘大爷":
					return Vector2(830, 520)
				"小女孩":
					return Vector2(1050, 520)
				"邮递员":
					return Vector2(600, 520)
		"school":
			return Vector2(760, 520) if npc_name == "小明" else Vector2(930, 520)
		"market":
			if npc_name == "刘大爷":
				return Vector2(1100, 520)
			if npc_name == "方婶":
				return Vector2(700, 520)
			return street_target
		"factory":
			return Vector2(900, 520) if npc_name == "赵师傅" else street_target
	return street_target

static func validate_routines() -> bool:
	const VALID_LOCATIONS := ["street", "home", "school", "market", "factory"]
	for npc_name in ROUTINES:
		var routine: Array = ROUTINES[npc_name]
		if routine.is_empty() or int(routine[0].from) != 0 or int(routine[routine.size() - 1].to) != DAY_MINUTES:
			return false
		for index in range(routine.size()):
			var entry: Dictionary = routine[index]
			var start_minute := int(entry.get("from", -1))
			var end_minute := int(entry.get("to", -1))
			if start_minute < 0 or end_minute > DAY_MINUTES or end_minute <= start_minute:
				return false
			if not (entry.get("at") is Vector2) or str(entry.get("activity", "")).is_empty():
				return false
			var schedule_target: Vector2 = entry.get("at")
			if not schedule_target.is_finite():
				return false
			var resolved_location := str(entry.get("location", _location_for_activity(npc_name, str(entry.get("activity", "")))))
			if resolved_location not in VALID_LOCATIONS:
				return false
			if index < routine.size() - 1 and end_minute != int(routine[index + 1].get("from", -1)):
				return false
	return true
