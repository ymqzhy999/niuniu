extends RefCounted
## 眨眼曲线。眼皮的节点投影仍在主控制器，这里只算 0→1 的上眼皮遮盖量。

static func blink_lid_amount(elapsed: float) -> float:
	var k := clampf(elapsed / 0.16, 0.0, 1.0)
	return sin(k * PI)
