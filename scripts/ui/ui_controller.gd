extends RefCounted
## 通用按钮样式：透明样式、主题色样式。

static func clear_button_styles(b: Button) -> void:
	if b == null:
		return
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())

static func apply_chip_button(b: Button, sk: Dictionary) -> void:
	if b == null:
		return
	var border: Color = sk.get("border", Color(1, 1, 1, 0.2))
	var accent: Color = sk.get("accent", Color(1, 0.6, 0.75))
	var chip: Color = sk.get("chip", Color(1, 1, 1, 0.12))
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = chip if st == "normal" else accent
		sb.bg_color.a = 0.72 if st == "normal" else 0.26
		sb.set_corner_radius_all(8)
		sb.set_border_width_all(1)
		sb.border_color = border if st == "normal" else accent
		b.add_theme_stylebox_override(st, sb)
