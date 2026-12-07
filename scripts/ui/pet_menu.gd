extends RefCounted
## 右键菜单的皮肤。菜单内容是主脚本按状态生成，这里只管外观。

static func apply_skin(menu: PanelContainer, sk: Dictionary) -> void:
	if menu == null:
		return
	var card: Color = sk["card"]
	card.a = 1.0
	var border: Color = sk["border"]
	var accent: Color = sk["accent"]
	var ms := StyleBoxFlat.new()
	ms.bg_color = card
	ms.set_corner_radius_all(20)
	ms.set_border_width_all(1)
	ms.border_color = border
	ms.shadow_color = sk["shadow"]
	ms.shadow_size = 18
	ms.shadow_offset = Vector2(0, 7)
	menu.add_theme_stylebox_override("panel", ms)
	for b in menu.find_children("*", "Button", true, false):
		var btn := b as Button
		btn.add_theme_color_override("font_color", sk["text"])
		btn.add_theme_color_override("font_hover_color", sk["text"])
		btn.add_theme_color_override("font_pressed_color", sk["text"])
		var hb := StyleBoxFlat.new()
		hb.bg_color = accent
		hb.bg_color.a = 0.22
		hb.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("hover", hb)
