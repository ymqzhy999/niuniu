extends RefCounted
## 与骨骼动画叠加的程序姿态。只返回数值，不直接改节点，避免和主状态机抢状态。

static func sleep_body(lie: float) -> Dictionary:
	return {
		"rot_x": -34.0 * lie,
		"pos_y": -0.14 * lie,
		"pos_z": 0.10 * lie,
	}
