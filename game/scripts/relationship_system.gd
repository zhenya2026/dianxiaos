extends RefCounted
## Original Qinghe resident relationship milestones. Unlocks are persistent keys,
## while the accompanying prose is kept as authored story content.

const MILESTONES := {
	"wang": [
		"王大爷把旧棋盘从柜子里拿出来，棋子缺了两枚。他说，棋盘不怕旧，怕的是再没人愿意坐下来。",
		"王大爷终于讲起那位老棋友远行的缘由。他把棋盘推到你面前：以后这张桌子，不会总空着了。"
	],
	"fang": [
		"方婶把刚晾好的围裙叠起来，说起孩子小时候总爱在院门口等她。她忽然笑了：如今院门口又有人来串门了。",
		"方婶把一把家门钥匙托你暂时保管，说她去买菜时，若院里的煤炉忘了看，请帮忙照应一下。"
	],
	"xiaoming": [
		"小明把一张画递给你。画上是院子、树和几个挨在一起的人，角落里写着：清河真好。",
		"小明说长大后想当修理工，让坏掉的东西重新转起来。他请你做第一个见证他练习的人。"
	],
	"laoliu": [
		"刘大爷把摊位边的小板凳擦了擦，说这位置以前总留给老熟客。今天起，你来时也有地方坐了。",
		"刘大爷教你认集市里几种老秤砣，还说做买卖最要紧的不是多赚几分，是让熟人下回还愿意来。"
	],
	"girl": [
		"小女孩唱起新学的歌，唱到一半忘了词，自己先笑了。她说等练熟了，要唱给整个院子听。",
		"小女孩把一朵压平的小花夹进你的记忆册，说这是她找到的春天，要送给愿意听她唱歌的人。"
	],
	"postman": [
		"邮递员从邮包里拿出一张旧明信片，说有些信走得慢，但只要有人等，就值得送到。",
		"邮递员请你帮忙记住一位搬走的老街坊的新地址。他说，街巷会变，惦记一个人的心意不该断。"
	],
	"zhao": [
		"赵师傅让你摸了摸工具箱里磨得发亮的扳手，说手艺不是一天练成的，肯认真学的人总会有自己的工具。",
		"赵师傅把一把旧钢尺交给你，说这把尺跟过他许多年。以后遇到难题，先量准、看清，再动手。"
	]
}

const KEEPSAKES := {
	"wang": "旧棋谱",
	"fang": "绣花布片",
	"xiaoming": "小明的画",
	"laoliu": "老秤砣",
	"girl": "压花书签",
	"postman": "旧明信片",
	"zhao": "赵师傅的钢尺"
}

func check(npc_key: String, closeness: int, unlocked_keys: Array) -> Dictionary:
	if not MILESTONES.has(npc_key):
		return {"event_keys": [], "event_texts": [], "event_rewards": []}
	var event_keys: Array[String] = []
	var event_texts: Array[String] = []
	var event_rewards: Array[String] = []
	var entries: Array = MILESTONES[npc_key]
	for index in range(entries.size()):
		var threshold := 10 if index == 0 else 25
		var event_key := "关系片段:%s:%d" % [npc_key, index + 1]
		if closeness >= threshold and not unlocked_keys.has(event_key):
			event_keys.append(event_key)
			event_texts.append(str(entries[index]))
			event_rewards.append(str(KEEPSAKES.get(npc_key, "")) if index == 1 else "")
	return {"event_keys": event_keys, "event_texts": event_texts, "event_rewards": event_rewards}
