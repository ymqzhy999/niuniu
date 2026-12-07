extends RefCounted
## 大窗口避让桌宠：优先左/右，再上/下，最后居中。

static func place_away(win_size: Vector2i, gap: int, pet: Rect2, usr: Rect2) -> Vector2i:
	var sz := Vector2(win_size)
	# Godot 在 Windows 上有时把 usable_rect 报成整块屏幕（任务栏是浮层），
	# 这里给底部留 72px 安全边，避免输入条被任务栏吃掉。
	var bottom_guard := 72.0
	var y := clampf(pet.position.y + (pet.size.y - sz.y) * 0.5, float(usr.position.y + 16), float(usr.end.y) - sz.y - bottom_guard)
	var spots: Array = [
		Vector2(pet.position.x - sz.x - gap, y),
		Vector2(pet.end.x + gap, y),
		Vector2(pet.position.x, pet.position.y - sz.y - gap),
		Vector2(pet.position.x, pet.end.y + gap),
	]
	for s in spots:
		var r := Rect2(s, sz)
		r.position.x = clampf(r.position.x, float(usr.position.x + 16), float(usr.end.x) - sz.x - 16.0)
		r.position.y = clampf(r.position.y, float(usr.position.y + 16), float(usr.end.y) - sz.y - bottom_guard)
		if not r.intersects(pet.grow(8.0)):
			return Vector2i(roundi(r.position.x), roundi(r.position.y))
	return Vector2i(
		usr.position.x + int((usr.size.x - win_size.x) * 0.5),
		usr.position.y + int((usr.size.y - win_size.y) * 0.5)
	)
