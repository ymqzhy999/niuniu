extends RefCounted
## 设置窗口的皮肤应用。主脚本只提供当前 skin 字典、字体和语言。
## 这样点“糖果/手账/云朵”时，设置页本身也会立刻换色。

static func _panel_style(bg: Color, radius: int, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.set_border_width_all(1)
	sb.border_color = border
	return sb

static func apply_skin(panel: Control, win: Window, sk: Dictionary, font: Font, lang: String) -> void:
	if panel == null:
		return
	var surface: Color = sk["card"]
	surface.a = 1.0
	var border: Color = sk["border"]
	var text: Color = sk["text"]
	var sub: Color = sk["sub"]
	var accent: Color = sk["accent"]
	var tagline: Color = sk["tagline"]
	var input_bg: Color = sk["input"]
	input_bg.a = 1.0
	var chip: Color = sk["chip"]
	chip.a = 0.72

	panel.add_theme_stylebox_override("panel", _panel_style(surface, 18, border))
	var title: Label = panel.find_child("set_title", true, false) as Label
	if title:
		title.add_theme_color_override("font_color", text)
	for n in panel.find_children("*", "", true, false):
		if n is Label:
			var l := n as Label
			l.add_theme_font_override("font", font)
			var fs := l.get_theme_font_size("font_size")
			if l == title:
				l.add_theme_color_override("font_color", text)
			elif fs == 17:
				l.add_theme_color_override("font_color", tagline)
			elif fs <= 16:
				l.add_theme_color_override("font_color", sub)
			else:
				l.add_theme_color_override("font_color", text)
		elif n is Button:
			var b := n as Button
			b.add_theme_font_override("font", font)
			b.add_theme_color_override("font_color", text)
			b.add_theme_color_override("font_hover_color", sk["accent_ink"])
			b.add_theme_color_override("font_pressed_color", sk["accent_ink"])
			b.add_theme_color_override("font_focus_color", text)
			if b.flat:
				for st in ["normal", "hover", "pressed", "focus", "disabled"]:
					b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
			elif b.name == "set_close":
				# 右上角关闭键：给一个始终可见的圆钮底，悬停时换成主题色，
				# 避免默认 flat 样式在浅色面板上把 ✕ 悬停成白色后“消失”。
				var cn := _panel_style(chip, 22, border)
				cn.bg_color.a = 0.58
				var ch := _panel_style(accent, 22, accent)
				ch.bg_color.a = 0.34
				var cp := _panel_style(accent, 22, accent)
				cp.bg_color.a = 0.48
				b.add_theme_stylebox_override("normal", cn)
				b.add_theme_stylebox_override("hover", ch)
				b.add_theme_stylebox_override("pressed", cp)
				b.add_theme_stylebox_override("focus", ch)
				b.add_theme_stylebox_override("disabled", cn)
			else:
				var normal := _panel_style(chip, 8, border)
				normal.bg_color.a = 0.74
				var hover := _panel_style(accent, 8, accent)
				hover.bg_color.a = 0.26
				var pressed := _panel_style(accent, 8, accent)
				pressed.bg_color.a = 0.38
				var focus := _panel_style(chip, 8, accent)
				focus.bg_color.a = 0.52
				b.add_theme_stylebox_override("normal", normal)
				b.add_theme_stylebox_override("hover", hover)
				b.add_theme_stylebox_override("pressed", pressed)
				b.add_theme_stylebox_override("focus", focus)
				b.add_theme_stylebox_override("disabled", normal)
		elif n is LineEdit:
			var le := n as LineEdit
			le.add_theme_font_override("font", font)
			le.add_theme_color_override("font_color", text)
			le.add_theme_color_override("font_placeholder_color", sub)
			le.add_theme_color_override("caret_color", tagline)
			le.add_theme_color_override("selection_color", accent)
			var ln := _panel_style(input_bg, 8, border)
			var lf := _panel_style(input_bg.lightened(0.03), 8, accent)
			le.add_theme_stylebox_override("normal", ln)
			le.add_theme_stylebox_override("focus", lf)
		elif n is PanelContainer:
			var pc := n as PanelContainer
			pc.add_theme_stylebox_override("panel", _panel_style(chip, 12, border))
		elif n is HSlider:
			var hs := n as HSlider
			hs.add_theme_color_override("font_color", text)
			hs.add_theme_stylebox_override("slider", _panel_style(chip, 6, border))
			hs.add_theme_stylebox_override("grabber_area", _panel_style(accent, 6, accent))
			hs.add_theme_stylebox_override("grabber_area_highlight", _panel_style(tagline, 6, tagline))
	if win != null:
		win.title = "牛牛 · 设置" if lang == "zh" else "NiuNiu · Settings"
