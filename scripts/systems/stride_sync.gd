extends RefCounted
## 步速同步（防脚下打滑）：行走帧由累计移动距离驱动，而不是固定帧率的时间。
## 每前进 STRIDE_PX_PER_FRAME 像素，行走动画前进一帧；帧推进量只取决于位移，
## 与移动速度、渲染帧率无关，速度变化时帧率自动跟随。停步时调用方回到中立帧
## 并清零累计距离；行走中切换方向不清零，相位得以保留。场景移动由调用方执行。

# 取值依据：人物在画面上约 104~112 px 高，一个 4 帧行走循环包含左右各一步，
# 一步约 16 px（约身高的 15%），故每帧对应 8 px。旧实现把行走帧率写死
# （NPC 7 fps、主角 8 fps）：NPC 移动速度只有 24 px/s，相当于每帧只前进
# 约 3.4 px，脚步与地面位移对不上，视觉上就是打滑/碎步。
const STRIDE_PX_PER_FRAME: float = 8.0

static func frame_index(distance_px: float, frame_count: int) -> int:
	if frame_count <= 0:
		return 0
	return int(floor(maxf(distance_px, 0.0) / STRIDE_PX_PER_FRAME)) % frame_count
