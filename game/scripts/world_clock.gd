extends RefCounted
## 纯世界时钟规则：负责分钟归一化，不处理日期、体力、天气或剧情副作用。

const MINUTES_PER_DAY: int = 24 * 60
const NEW_DAY_START_MINUTE: int = 6 * 60

static func advance(current_minute: int, minutes_to_add: int) -> Dictionary:
	var safe_minute := clampi(current_minute, 0, MINUTES_PER_DAY - 1)
	var safe_delta := maxi(minutes_to_add, 0)
	var total_minutes := safe_minute + safe_delta
	var elapsed_days := 0
	while total_minutes >= MINUTES_PER_DAY:
		total_minutes = NEW_DAY_START_MINUTE + (total_minutes - MINUTES_PER_DAY)
		elapsed_days += 1
	return {
		"minutes": total_minutes,
		"days_elapsed": elapsed_days
	}
