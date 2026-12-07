extends RefCounted

# 聊天窗主题皮肤：从 main.gd 的 _apply_chat_skin 整块搬出（2026-12-06）。
# 逐控件刷色板，逻辑原样；色板仍由 host._skin() 计算。

static func apply(host) -> void:
	if host.chat_panel == null:
		return
	var sk = host._skin()
	var fnt = host._chat_font_get()
	var dark := (sk["card"] as Color).get_luminance() < 0.42

	# 窗体本身透明：只留一张悬浮圆角卡片，不再有方形底图
	var clear := StyleBoxFlat.new()
	clear.bg_color = Color(0, 0, 0, 0)
	host.chat_panel.add_theme_stylebox_override("panel", clear)
	host.chat_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if host.chat_bg:
		host.chat_bg.visible = false

	var card_bg: Color = sk["card"]
	card_bg.a = 1.0
	var cs := StyleBoxFlat.new()
	cs.bg_color = card_bg
	var card_radius := 42
	if host.chat_skin == "journal":
		card_radius = 30
	elif host.chat_skin == "cloud":
		card_radius = 52
	cs.set_corner_radius_all(card_radius)
	# 整个聊天卡片也用纯色，不描白边、不投刻意做出来的玻璃阴影。
	cs.set_border_width_all(0)
	cs.shadow_color = Color(0, 0, 0, 0)
	cs.shadow_size = 0
	cs.shadow_offset = Vector2.ZERO
	host.chat_card.add_theme_stylebox_override("panel", cs)
	host.chat_card.mouse_filter = Control.MOUSE_FILTER_STOP
	if host.chat_header:
		host.chat_header.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if host.chat_card_bg:
		# 云纹是一层半透明玻璃贴图，会把桌面的文字透进卡片里；正片叠底不需要它。
		host.chat_card_bg.visible = false

	host.chat_name_lab.add_theme_color_override("font_color", sk["text"])
	host.chat_name_lab.add_theme_font_size_override("font_size", 42)
	host.chat_sub_lab.add_theme_color_override("font_color", sk["sub"])
	host.chat_sub_lab.add_theme_font_size_override("font_size", 18)
	host.chat_tagline.add_theme_color_override("font_color", sk["tagline"])
	host.chat_tagline.add_theme_font_size_override("font_size", 24)
	if host.chat_draw_btn:
		host.chat_draw_btn.add_theme_color_override("font_color", sk["text"])
		host.chat_draw_btn.add_theme_color_override("font_hover_color", sk["text"])
		host.chat_draw_btn.add_theme_color_override("font_pressed_color", sk["text"])
	if host.chat_sticker_btn:
		host.chat_sticker_btn.add_theme_color_override("font_color", sk["text"])
		host.chat_sticker_btn.add_theme_color_override("font_hover_color", sk["text"])
		host.chat_sticker_btn.add_theme_color_override("font_pressed_color", sk["text"])
	if host.chat_resize_lab:
		var rc: Color = sk["accent"]
		rc.a = 0.9
		host.chat_resize_lab.add_theme_color_override("font_color", rc)
		host.chat_resize_lab.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
		host.chat_resize_lab.add_theme_constant_override("shadow_offset_x", 1)
		host.chat_resize_lab.add_theme_constant_override("shadow_offset_y", 1)
	if host.chat_resize_bg:
		var rbs := StyleBoxFlat.new()
		rbs.bg_color = sk["head"]
		rbs.bg_color.a = 0.55
		rbs.set_corner_radius_all(12)
		rbs.set_border_width_all(1)
		rbs.border_color = Color(1, 1, 1, 0.45)
		rbs.shadow_color = Color(0.35, 0.20, 0.28, 0.14)
		rbs.shadow_size = 5
		rbs.shadow_offset = Vector2(0, 2)
		host.chat_resize_bg.add_theme_stylebox_override("panel", rbs)

	# 顶栏圆钮：奶油玻璃底，悬停变主题色
	if host.chat_header:
		for c in host.chat_header.find_children("*", "Button", true, false):
			host._style_round_button(c as Button, sk, fnt, dark)

	# 配色滑条旁边的文字跟着主题走
	if host.chat_theme_slider and host.chat_theme_slider.get_parent():
		for c in host.chat_theme_slider.get_parent().get_children():
			if c is Label:
				(c as Label).add_theme_color_override("font_color", sk["sub"])
				(c as Label).add_theme_font_override("font", fnt)
		host.chat_theme_slider.queue_redraw()
	if host.chat_theme_pill:
		var ps := StyleBoxFlat.new()
		var pc: Color = sk["head"]
		pc.a = 0.62
		ps.bg_color = pc
		ps.set_corner_radius_all(20)
		ps.set_border_width_all(1)
		ps.border_color = Color(1, 1, 1, 0.55) if not dark else Color(1, 1, 1, 0.10)
		ps.content_margin_left = 14
		ps.content_margin_right = 14
		ps.content_margin_top = 5
		ps.content_margin_bottom = 5
		host.chat_theme_pill.add_theme_stylebox_override("panel", ps)

	# 胶囊：糖果渐变感（实色 + 白边 + 影子）
	if host.chat_chip_row:
		var ci := 0
		for c in host.chat_chip_row.get_children():
			if c is Button:
				var b := c as Button
				var col: Color = sk["chip"] if ci % 2 == 0 else sk["chip2"]
				col.a = 0.74 if not dark else 0.78
				var cs2 := StyleBoxFlat.new()
				cs2.bg_color = col
				cs2.set_corner_radius_all(26)
				cs2.set_border_width_all(1)
				cs2.border_color = Color(1, 1, 1, 0.82) if not dark else Color(1, 1, 1, 0.14)
				cs2.shadow_color = Color(0.35, 0.20, 0.26, 0.14)
				cs2.shadow_size = 10
				cs2.shadow_offset = Vector2(0, 4)
				cs2.content_margin_left = 18
				cs2.content_margin_right = 18
				cs2.content_margin_top = 9
				cs2.content_margin_bottom = 9
				var cs2h: StyleBoxFlat = cs2.duplicate()
				cs2h.bg_color = sk["accent"]
				cs2h.bg_color.a = 0.92
				b.add_theme_stylebox_override("normal", cs2)
				b.add_theme_stylebox_override("hover", cs2h)
				b.add_theme_stylebox_override("pressed", cs2h)
				b.add_theme_stylebox_override("focus", cs2)
				b.add_theme_color_override("font_color", sk["text"])
				b.add_theme_color_override("font_hover_color", sk["accent_ink"])
				b.add_theme_font_override("font", fnt)
				b.add_theme_font_size_override("font_size", 16)
				b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				host._add_button_gloss(b)
				ci += 1

	# 输入药丸
	if host.chat_input_shell:
		var isb := StyleBoxFlat.new()
		var inp: Color = sk["input"]
		inp.a = 0.80 if not dark else 0.66
		isb.bg_color = inp
		isb.set_corner_radius_all(40)
		isb.set_border_width_all(1)
		isb.border_color = Color(1, 1, 1, 0.82) if not dark else Color(1, 1, 1, 0.14)
		isb.shadow_color = Color(0.40, 0.22, 0.30, 0.16)
		isb.shadow_size = 16
		isb.shadow_offset = Vector2(0, 6)
		isb.content_margin_left = 12
		isb.content_margin_right = 8
		isb.content_margin_top = 6
		isb.content_margin_bottom = 6
		host.chat_input_shell.add_theme_stylebox_override("panel", isb)

	var empty := StyleBoxEmpty.new()
	host.chat_input.add_theme_stylebox_override("normal", empty)
	host.chat_input.add_theme_stylebox_override("focus", empty)
	host.chat_input.add_theme_color_override("font_color", sk["text"])
	host.chat_input.add_theme_color_override("font_placeholder_color", sk["sub"])
	host.chat_input.add_theme_color_override("caret_color", sk["text"])
	host.chat_input.add_theme_color_override("selection_color", sk["accent"])
	host.chat_input.caret_blink = false
	host.chat_input.caret_blink_interval = 0.55
	host.chat_input.focus_mode = Control.FOCUS_ALL
	host.chat_input.mouse_default_cursor_shape = Control.CURSOR_IBEAM
	host.chat_input.add_theme_font_override("font", fnt)
	host.chat_input.add_theme_font_size_override("font_size", 19)

	host.chat_pic_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	host.chat_pic_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	host.chat_pic_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	host.chat_pic_btn.add_theme_color_override("font_color", sk["sub"])
	if host.chat_sticker_btn:
		for b in [host.chat_draw_btn, host.chat_sticker_btn]:
			if b:
				b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
				b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
				b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
				b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
				b.add_theme_color_override("font_color", sk["sub"])
				b.add_theme_color_override("font_hover_color", sk["accent"])
				b.add_theme_color_override("font_pressed_color", sk["accent"])

	host.chat_send.add_theme_color_override("font_color", sk["accent_ink"])
	if host.send_jelly_tex:
		var empty_send := StyleBoxEmpty.new()
		host.chat_send.add_theme_stylebox_override("normal", empty_send)
		host.chat_send.add_theme_stylebox_override("hover", empty_send)
		host.chat_send.add_theme_stylebox_override("pressed", empty_send)
		host.chat_send.add_theme_stylebox_override("focus", empty_send)
		host.chat_send.add_theme_stylebox_override("disabled", empty_send)
	else:
		var sb2 := StyleBoxFlat.new()
		sb2.bg_color = sk["accent"]
		sb2.set_corner_radius_all(29)
		sb2.set_border_width_all(2)
		sb2.border_color = Color(1, 1, 1, 0.78)
		sb2.shadow_color = Color(0, 0, 0, 0)
		sb2.shadow_size = 0
		sb2.shadow_offset = Vector2(0, 5)
		host.chat_send.add_theme_stylebox_override("normal", sb2)
		host.chat_send.add_theme_stylebox_override("hover", sb2)
		host.chat_send.add_theme_stylebox_override("pressed", sb2)
		host.chat_send.add_theme_stylebox_override("focus", sb2)
		host.chat_send.add_theme_stylebox_override("disabled", sb2)
	host.chat_send.add_theme_font_override("font", fnt)
	host.chat_send.add_theme_font_size_override("font_size", 28)

	host.chat_status.add_theme_color_override("font_color", sk["sub"])
	host.chat_status.add_theme_font_override("font", fnt)
	host.chat_pic_label.add_theme_color_override("font_color", sk["sub"])
	host.chat_pic_label.add_theme_font_override("font", fnt)

	if host.chat_setrow:
		for c in host.chat_setrow.get_children():
			if c is LineEdit:
				var le := c as LineEdit
				le.add_theme_font_override("font", fnt)
				le.add_theme_font_size_override("font_size", 16)
				le.add_theme_color_override("font_color", sk["text"])
				le.add_theme_color_override("font_placeholder_color", sk["sub"])
				var ns := StyleBoxFlat.new()
				ns.bg_color = sk["input"]
				ns.set_corner_radius_all(18)
				ns.set_border_width_all(1)
				ns.border_color = sk["border"]
				ns.content_margin_left = 14
				ns.content_margin_right = 14
				le.add_theme_stylebox_override("normal", ns)
				le.add_theme_stylebox_override("focus", ns)
			elif c is Button:
				var bb := c as Button
				var bbs := StyleBoxFlat.new()
				bbs.bg_color = sk["accent"]
				bbs.set_corner_radius_all(18)
				bbs.content_margin_left = 16
				bbs.content_margin_right = 16
				bb.add_theme_stylebox_override("normal", bbs)
				bb.add_theme_stylebox_override("hover", bbs)
				bb.add_theme_stylebox_override("pressed", bbs)
				bb.add_theme_color_override("font_color", sk["accent_ink"])
				bb.add_theme_font_override("font", fnt)

	# 抽屉
	var ds := StyleBoxFlat.new()
	var dcol: Color = sk["card"]
	dcol.a = 0.985
	ds.bg_color = dcol
	ds.set_corner_radius_all(38)
	ds.set_border_width_all(1)
	ds.border_color = Color(1, 1, 1, 0.60) if not dark else Color(1, 1, 1, 0.12)
	ds.shadow_color = sk["shadow"]
	ds.shadow_size = 26
	ds.shadow_offset = Vector2(-6, 10)
	ds.content_margin_left = 26
	ds.content_margin_right = 26
	ds.content_margin_top = 24
	ds.content_margin_bottom = 22
	host.chat_drawer.add_theme_stylebox_override("panel", ds)
	host.chat_drawer.clip_contents = true
	if host.chat_hist_title:
		host.chat_hist_title.add_theme_color_override("font_color", sk["text"])
		host.chat_hist_title.add_theme_font_override("font", fnt)
		host.chat_hist_title.add_theme_font_size_override("font_size", 30)
	if host.chat_mem_title:
		host.chat_mem_title.add_theme_color_override("font_color", sk["text"])
		host.chat_mem_title.add_theme_font_override("font", fnt)
		host.chat_mem_title.add_theme_font_size_override("font_size", 18)
	if host.chat_hist_more:
		host._style_hist_more(sk)
	if host.chat_hist_close:
		host._style_round_button(host.chat_hist_close, sk, fnt, dark)
	if host.chat_save_btn:
		var save_s := StyleBoxFlat.new()
		save_s.bg_color = sk["accent"]
		save_s.set_corner_radius_all(19)
		save_s.set_border_width_all(1)
		save_s.border_color = Color(1, 1, 1, 0.65)
		save_s.content_margin_left = 14
		save_s.content_margin_right = 14
		host.chat_save_btn.add_theme_stylebox_override("normal", save_s)
		host.chat_save_btn.add_theme_stylebox_override("hover", save_s)
		host.chat_save_btn.add_theme_stylebox_override("pressed", save_s)
		host.chat_save_btn.add_theme_color_override("font_color", sk["accent_ink"])
		host.chat_save_btn.add_theme_font_override("font", fnt)
	if host.chat_clear_btn:
		var clear_s := StyleBoxFlat.new()
		clear_s.bg_color = Color(0, 0, 0, 0)
		clear_s.set_corner_radius_all(19)
		clear_s.set_border_width_all(1)
		clear_s.border_color = sk["border"]
		clear_s.content_margin_left = 12
		clear_s.content_margin_right = 12
		host.chat_clear_btn.add_theme_stylebox_override("normal", clear_s)
		host.chat_clear_btn.add_theme_stylebox_override("hover", clear_s)
		host.chat_clear_btn.add_theme_stylebox_override("pressed", clear_s)
		host.chat_clear_btn.add_theme_color_override("font_color", sk["sub"])
		host.chat_clear_btn.add_theme_font_override("font", fnt)
	var memp = host.chat_drawer.find_child("memp", true, false) as PanelContainer
	if memp:
		var ms := StyleBoxFlat.new()
		ms.bg_color = sk["chip"]
		ms.set_corner_radius_all(20)
		ms.set_border_width_all(1)
		ms.border_color = sk["border"]
		ms.content_margin_left = 14
		ms.content_margin_right = 14
		ms.content_margin_top = 12
		ms.content_margin_bottom = 12
		memp.add_theme_stylebox_override("panel", ms)
	host.chat_hist_search.add_theme_color_override("font_color", sk["text"])
	host.chat_hist_search.add_theme_color_override("font_placeholder_color", sk["sub"])
	host.chat_hist_search.add_theme_font_override("font", fnt)
	host.chat_hist_search.add_theme_font_size_override("font_size", 17)
	var hs := StyleBoxFlat.new()
	hs.bg_color = sk["input"]
	hs.set_corner_radius_all(20)
	hs.set_border_width_all(1)
	hs.border_color = sk["border"]
	hs.content_margin_left = 16
	hs.content_margin_right = 16
	host.chat_hist_search.add_theme_stylebox_override("normal", hs)
	host.chat_hist_search.add_theme_stylebox_override("focus", hs)

	host.chat_dim.color = Color(0.04, 0.02, 0.05, 0.42) if dark else Color(0.16, 0.07, 0.11, 0.26)

	host._set_chat_cursors(host.chat_win)
	host._recolor_bubbles()
	host._refresh_chat_save_ui()
	if host.chat_theme_slider:
		host.chat_theme_slider.queue_redraw()


