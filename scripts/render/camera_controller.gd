extends RefCounted
## 正交相机取景。动作拉伸/起跳时自动扩大，避免头顶被裁成平线。

static func needed_size(body: AABB, cam_y: float, lift: float, height_scale := 1.0) -> float:
	var top_y: float = body.position.y + body.size.y * height_scale + lift
	var bottom_y: float = body.position.y + lift
	return maxf(2.45, 2.0 * (maxf(top_y - cam_y, cam_y - bottom_y) + 0.16))

static func apply(cam: Camera3D, body: AABB, lift: float, delta: float, height_scale := 1.0) -> void:
	if cam == null:
		return
	var cam_y := 0.02 + lift * 0.5
	var needed := needed_size(body, cam_y, lift, height_scale)
	cam.position.y = cam_y
	cam.size = needed if needed > cam.size else lerpf(cam.size, needed, minf(1.0, delta * 5.0))
