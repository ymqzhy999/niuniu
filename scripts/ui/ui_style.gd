extends RefCounted

# 从 main.gd 成组搬出（2026-12-06），逐函数包装回主脚本，行为不变。

static func _style_round_button(host, b: Button, sk: Dictionary, fnt: Font, dark: bool)-> void:
	if b == null:
		return
	var sz = int(b.custom_minimum_size.x)
	if sz <= 0:
		sz = 40
	var bs = StyleBoxFlat.new()
	bs.bg_color = sk["head"]
	bs.set_corner_radius_all(sz / 2)
	bs.set_border_width_all(1)
	bs.border_color = Color(1, 1, 1, 0.55) if not dark else Color(1, 1, 1, 0.12)
	bs.shadow_color = Color(0.35, 0.20, 0.28, 0.15)
	bs.shadow_size = 8
	bs.shadow_offset = Vector2(0, 4)
	var bsh = bs.duplicate() as StyleBoxFlat
	bsh.bg_color = sk["accent"]
	bsh.border_color = Color(1, 1, 1, 0.75)
	b.add_theme_stylebox_override("normal", bs)
	b.add_theme_stylebox_override("hover", bsh)
	b.add_theme_stylebox_override("pressed", bsh)
	b.add_theme_stylebox_override("focus", bs)
	b.add_theme_color_override("font_color", sk["text"])
	b.add_theme_color_override("font_hover_color", sk["accent_ink"])
	b.add_theme_color_override("font_pressed_color", sk["accent_ink"])
	b.add_theme_font_override("font", fnt)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	host._wire_jelly_button(b)



static func _style_hist_more(host, sk: Dictionary)-> void:
	if host.chat_hist_more == null:
		return
	var st = StyleBoxFlat.new()
	st.bg_color = sk["chip"]
	st.set_corner_radius_all(16)
	st.set_border_width_all(1)
	st.border_color = sk["border"]
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	var hv = st.duplicate() as StyleBoxFlat
	hv.bg_color = sk["chip2"]
	var pv = st.duplicate() as StyleBoxFlat
	pv.bg_color = sk["accent"]
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box: StyleBoxFlat = hv if state == "hover" else (pv if state == "pressed" else st)
		host.chat_hist_more.add_theme_stylebox_override(state, box)
	host.chat_hist_more.add_theme_color_override("font_color", sk["accent"])
	host.chat_hist_more.add_theme_color_override("font_hover_color", sk["text"])
	host.chat_hist_more.add_theme_color_override("font_pressed_color", sk["accent_ink"])
	host.chat_hist_more.add_theme_font_override("font", host._chat_font_get())
	host.chat_hist_more.add_theme_font_size_override("font_size", 16)



static func _style_meshy_line(host, le: LineEdit)-> void:
	le.add_theme_font_override("font", host.ui_font)
	le.add_theme_font_size_override("font_size", 16)
	le.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	le.add_theme_color_override("font_placeholder_color", Color(0.46, 0.53, 0.64))
	le.add_theme_color_override("caret_color", Color(0.72, 0.84, 1.0))
	le.add_theme_stylebox_override("normal", host._panel_style(Color(1, 1, 1, 0.055), 8, Color(1, 1, 1, 0.10)))
	le.add_theme_stylebox_override("focus", host._panel_style(Color(1, 1, 1, 0.075), 8, Color(0.42, 0.62, 1.0, 0.55)))
	le.custom_minimum_size = Vector2(0, 42)
