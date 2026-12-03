extends RefCounted
## First-version contextual dialogue. Returns data only; the scene owns presentation and rewards.

const NPC_LINES := {
	"wang": {
		"default": "棋盘就在这儿。你要是不赶时间，陪我坐一会儿。",
		"play_chess": "这盘棋先不论输赢。下棋讲究的是沉得住气，日子也是一样。",
		"read_old_newspaper": "这报纸我翻来覆去看了好几遍，有些旧事啊，还是忘不掉。",
		"morning_routine": "早起活动活动筋骨，一天才算真正开始。"
	},
	"fang": {
		"default": "刚忙完手头的活。进屋坐坐吧，水还热着。",
		"prepare_breakfast": "锅里刚蒸好几个窝头，我多做了一个，路上带着吃。",
		"mend_clothes_and_chat": "衣服破了补一补还能穿。东西如此，人情也是要慢慢拾掇的。",
		"prepare_dinner": "今天菜市场的青菜还算新鲜，晚上做点清淡的。"
	},
	"xiaoming": {
		"default": "你来啦！我刚才在院子里转了一圈。",
		"play_with_friends": "我们刚玩完弹珠！下回你也来，我教你怎么瞄准。",
		"repair_bicycle": "车链子又掉了。我想自己修好，赵师傅说先别着急。",
		"homework_and_sleep": "作业还有一点没写完，写完我就去睡。"
	},
	"zhao": {
		"default": "做事别毛躁。先看清楚问题，再动手。",
		"machine_repair": "这台老机器声音不对。听声音、找震动，比光看表面有用。",
		"teach_apprentice": "工具不是拿来摆样子的。用完归位，下一回才能找得到。",
		"return_home": "厂里的活儿今天先到这儿。机器可以慢慢修，人也得歇口气。"
	},
	"laoliu": {
		"default": "看看有什么需要的？熟客我给你算实在价。",
		"set_up_stall": "天刚亮就得把摊子支起来，赶早市的人眼睛可尖着呢。",
		"sell_goods": "新到的东西都摆在前头，慢慢挑，不着急。",
		"sell_and_chat": "买卖归买卖，街坊之间还是得讲个情分。"
	}
}

const FIRST_MEETING_LINES := {
	"wang": "你是新搬来的吧？我姓王，住东边那排屋。闲时来下盘棋。",
	"fang": "我是方婶，住院子西边。刚来清河，有什么不熟悉的尽管问。",
	"xiaoming": "你好！我叫小明。你要是会修东西，可得教教我。",
	"zhao": "我姓赵，在机械厂干了大半辈子。想学手艺，就得肯吃苦。",
	"laoliu": "叫我老刘就行。集市上消息多，想打听什么可以来问我。"
}

const FIRST_MEMORY_IDS := {
	"wang": "wang_first_meeting",
	"fang": "fang_first_meeting",
	"xiaoming": "xiaoming_first_meeting",
	"zhao": "zhao_first_meeting",
	"laoliu": "laoliu_first_meeting"
}

static func get_interaction(npc_id: String, activity: String, is_first_meeting: bool = false) -> Dictionary:
	if not NPC_LINES.has(npc_id):
		return {}
	var lines: Dictionary = NPC_LINES[npc_id]
	var text := str(FIRST_MEETING_LINES.get(npc_id, "")) if is_first_meeting else str(lines.get(activity, lines.get("default", "")))
	if text.is_empty():
		return {}
	return {
		"npc_id": npc_id,
		"text": text,
		"interaction_kind": "first_meeting" if is_first_meeting else "daily_chat",
		"relationship_effect": 1.0 if is_first_meeting else 0.25,
		"memory_id": str(FIRST_MEMORY_IDS.get(npc_id, "")) if is_first_meeting else "",
		"activity": activity
	}

static func known_npc_ids() -> Array[String]:
	return ["wang", "fang", "xiaoming", "zhao", "laoliu"]
