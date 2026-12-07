extends RefCounted
## 日夜亮度曲线与灯光平滑。节点赋值仍由主控制器做。

static func day_factor(now: Dictionary) -> float:
	var h := float(now.get("hour", 12)) + float(now.get("minute", 0)) / 60.0
	if h < 6.0:
		return 0.52
	if h < 8.5:
		return lerpf(0.52, 1.0, (h - 6.0) / 2.5)
	if h < 16.5:
		return 1.0
	if h < 19.5:
		return lerpf(1.0, 0.66, (h - 16.5) / 3.0)
	if h < 22.0:
		return lerpf(0.66, 0.5, (h - 19.5) / 2.5)
	return 0.46

static func approach(current: float, want: float) -> float:
	return lerpf(current, want, 0.35)
