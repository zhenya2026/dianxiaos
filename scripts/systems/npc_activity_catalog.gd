extends RefCounted
## Human-readable activity names and grounded idle-facing choices for authored NPC routines.

static func activity_label(activity_name: String) -> String:
	var labels := {
		"morning_routine": "早晨忙活",
		"walk_and_chat": "街上转转",
		"lunch_and_rest": "午饭歇息",
		"play_chess": "在棋桌旁",
		"read_old_newspaper": "在家看报",
		"sleep": "休息",
		"prepare_breakfast": "在家忙活",
		"buy_groceries": "买菜",
		"cook_and_rest": "在家忙活",
		"mend_clothes_and_chat": "在家忙活",
		"prepare_dinner": "在家忙活",
		"rest": "休息",
		"walk_to_school": "去学校",
		"attend_school": "在学校",
		"play_with_friends": "在外面玩",
		"weekend_errand": "出门办事",
		"repair_bicycle": "在自行车旁",
		"homework_and_sleep": "写作业",
		"commute": "去上班",
		"machine_repair": "在车间忙活",
		"teach_apprentice": "在车间带徒弟",
		"return_home": "下班回家",
		"set_up_stall": "摆摊准备",
		"sell_goods": "照看摊位",
		"sell_and_chat": "招呼街坊",
		"pack_and_return": "收摊回家",
		"lunch": "吃午饭",
		"buy_parts_and_read_paper": "买零件看报"
	}
	return str(labels.get(activity_name, ""))

static func facing_animation(activity_name: String) -> String:
	var facings := {
		"play_chess": "idle_down",
		"read_old_newspaper": "idle_left",
		"prepare_breakfast": "idle_down",
		"cook_and_rest": "idle_left",
		"mend_clothes_and_chat": "idle_down",
		"prepare_dinner": "idle_down",
		"attend_school": "idle_down",
		"play_with_friends": "idle_down",
		"repair_bicycle": "idle_left",
		"machine_repair": "idle_left",
		"teach_apprentice": "idle_right",
		"lunch": "idle_down",
		"sell_goods": "idle_down",
		"sell_and_chat": "idle_down",
		"set_up_stall": "idle_down",
		"buy_groceries": "idle_down"
	}
	return str(facings.get(activity_name, "idle"))
