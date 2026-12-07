extends RefCounted
## 轻量窗口/按钮动效。只创建 Tween，不持有节点。

static func jelly_button(b: Button, on: bool) -> void:
	if b == null or not is_instance_valid(b):
		return
	b.pivot_offset = b.size * 0.5
	var target := Vector2(1.045, 1.045) if on else Vector2.ONE
	var tw := b.create_tween()
	tw.tween_property(b, "scale", target, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
