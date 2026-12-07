extends RefCounted
## 与节点无关的小数学函数。

static func clamp01(v: float) -> float:
	return clampf(v, 0.0, 1.0)

static func smoothstep01(v: float) -> float:
	var t := clamp01(v)
	return t * t * (3.0 - 2.0 * t)

static func nearest_skin(t: float) -> String:
	if t < 0.25:
		return "candy"
	if t < 0.75:
		return "journal"
	return "cloud"
