extends RefCounted
## 行走帧与真实位移同步，避免角色脚步动画和地面移动脱节。
## 每累计移动 STRIDE_PX_PER_FRAME 像素推进一帧；速度和渲染帧率不影响相位。
const STRIDE_PX_PER_FRAME: float = 8.0

static func frame_index(distance_px: float, frame_count: int) -> int:
	if frame_count <= 0:
		return 0
	return int(floor(maxf(distance_px, 0.0) / STRIDE_PX_PER_FRAME)) % frame_count
