extends RefCounted

# 从 main.gd 整块搬出（2026-12-06），逻辑原样，不改行为。

static func build(host) -> void:
	host.get_tree().root.gui_embed_subwindows = false
	host.bubble_shine_tex = host._tex_from_png("res://ui_bubble_shine.png")
	host.bubble_sheen_tex = host._tex_from_png("res://ui_bubble_sheen.png")
	host.bubble_shade_tex = host._tex_from_png("res://ui_bubble_shade.png")
	host.send_jelly_tex = host._tex_from_png("res://ui_send_jelly.png")
	host.chat_win = Window.new()
	host.chat_win.title = "牛牛的小屋"
	var usr := DisplayServer.screen_get_usable_rect()
	var cw := mini(960, usr.size.x - 24)
	var chh := mini(1140, usr.size.y - 96)
	host.chat_win.size = Vector2i(cw, chh)
	host.chat_win.min_size = Vector2i(mini(820, cw), mini(880, chh))
	host.chat_win.borderless = true
	host.chat_win.transparent_bg = true
	# 固定尺寸，去掉 Windows 在右下角画的系统 resize 手柄（截图里那块灰方块）。
	host.chat_win.set_flag(Window.FLAG_RESIZE_DISABLED, true)
	# 聊天窗是普通应用窗，不要像牛牛那样永远压在最上层。
	host.chat_win.always_on_top = false
	host.chat_win.visible = false
	host.chat_win.close_requested.connect(host._close_chat)
	# 只有主人主动打开聊天时才允许 focus 把 chat_open 拉回 true。
	# 否则点关闭后，一次延迟的 focus_entered 会让互动盘一直以为聊天还开着。
	host.chat_win.focus_entered.connect(func():
		if host.chat_win and host.chat_win.visible and host.chat_wanted_open:
			host.chat_open = true)
	host.chat_win.visibility_changed.connect(func():
		if host.chat_win and not host.chat_win.visible:
			host.chat_wanted_open = false
			host.chat_open = false)
	host.chat_win.size_changed.connect(host._place_chat_fade)
	host.add_child(host.chat_win)
	# 最小化后的“小屋胶囊”：聊天窗真最小化后，桌面上仍留一个可点的恢复条，
	# 不会像以前那样连任务栏图标都没有、点完就彻底消失。
	host.chat_mini_win = Window.new()
	host.chat_mini_win.title = "牛牛的小屋 · 已收起"
	host.chat_mini_win.size = Vector2i(380, 72)
	host.chat_mini_win.borderless = true
	host.chat_mini_win.transparent_bg = false
	host.chat_mini_win.always_on_top = true
	host.chat_mini_win.visible = false
	host.add_child(host.chat_mini_win)
	var mini_panel := PanelContainer.new()
	mini_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mini_sb := StyleBoxFlat.new()
	mini_sb.bg_color = Color(0.985, 0.955, 0.91, 0.97)
	mini_sb.set_corner_radius_all(24)
	mini_sb.border_width_left = 1
	mini_sb.border_width_top = 1
	mini_sb.border_width_right = 1
	mini_sb.border_width_bottom = 1
	mini_sb.border_color = Color(0.93, 0.84, 0.72, 0.85)
	mini_sb.content_margin_left = 10
	mini_sb.content_margin_right = 10
	mini_sb.content_margin_top = 8
	mini_sb.content_margin_bottom = 8
	mini_panel.add_theme_stylebox_override("panel", mini_sb)
	host.chat_mini_win.add_child(mini_panel)
	var mini_btn := Button.new()
	mini_btn.text = "💬  牛牛的小屋已收起 · 点我展开"
	mini_btn.flat = true
	mini_btn.focus_mode = Control.FOCUS_ALL
	mini_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	mini_btn.add_theme_font_override("font", host._chat_font_get())
	mini_btn.add_theme_font_size_override("font_size", 18)
	mini_btn.add_theme_color_override("font_color", Color(0.34, 0.24, 0.20))
	mini_btn.tooltip_text = "恢复聊天窗口"
	mini_btn.pressed.connect(host._restore_chat_from_mini)
	mini_panel.add_child(mini_btn)
	# 另一条恢复入口：收起后显示在牛牛头顶的「展开小屋」徽章。
	# 胶囊窗口在部分 Windows 缩放/置顶组合下会被抢焦点或看不见，有这个徽章兜底，
	# 点它就一定能把聊天/干活页拉回来。
	host.chat_restore_btn = Button.new()
	host.chat_restore_btn.name = "chat_restore_btn"
	host.chat_restore_btn.text = "💬 展开小屋"
	host.chat_restore_btn.focus_mode = Control.FOCUS_ALL
	host.chat_restore_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	host.chat_restore_btn.z_index = 120
	host.chat_restore_btn.add_theme_font_override("font", host._chat_font_get())
	host.chat_restore_btn.add_theme_font_size_override("font_size", 15)
	host.chat_restore_btn.add_theme_color_override("font_color", Color(0.32, 0.22, 0.18))
	host.chat_restore_btn.add_theme_stylebox_override("normal",
		host._panel_style(Color(1.0, 0.90, 0.79, 0.96), 14, Color(0.86, 0.65, 0.52, 0.9)))
	host.chat_restore_btn.add_theme_stylebox_override("hover",
		host._panel_style(Color(1.0, 0.95, 0.86, 1.0), 14, Color(0.95, 0.70, 0.58, 1.0)))
	host.chat_restore_btn.add_theme_stylebox_override("pressed",
		host._panel_style(Color(0.98, 0.85, 0.72, 1.0), 14, Color(0.8, 0.58, 0.45, 1.0)))
	host.chat_restore_btn.tooltip_text = "展开牛牛的小屋（聊天 / 干活）"
	host.chat_restore_btn.pressed.connect(host._restore_chat_from_mini)
	host.chat_restore_btn.anchor_left = 1.0
	host.chat_restore_btn.anchor_right = 1.0
	host.chat_restore_btn.anchor_top = 0.0
	host.chat_restore_btn.anchor_bottom = 0.0
	host.chat_restore_btn.offset_left = -144
	host.chat_restore_btn.offset_right = -10
	host.chat_restore_btn.offset_top = 8
	host.chat_restore_btn.offset_bottom = 48
	host.chat_restore_btn.visible = false
	host.ui.add_child(host.chat_restore_btn)
	host.NiuWindowGuard.set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT, true)

	host.chat_panel = PanelContainer.new()
	host.chat_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.chat_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_clear := StyleBoxFlat.new()
	panel_clear.bg_color = Color(0, 0, 0, 0)
	host.chat_panel.add_theme_stylebox_override("panel", panel_clear)
	host.chat_win.add_child(host.chat_panel)

	host.chat_bg = TextureRect.new()
	host.chat_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.chat_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.chat_bg.visible = false
	host.chat_panel.add_child(host.chat_bg)

	host.chat_layer = Control.new()
	host.chat_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.chat_panel.add_child(host.chat_layer)

	# 聊天卡片不再放左右角角色贴纸，只保留头像与文字

	host.chat_card = PanelContainer.new()
	host.chat_card.anchor_left = 0.0
	host.chat_card.anchor_right = 1.0
	host.chat_card.anchor_top = 0.0
	host.chat_card.anchor_bottom = 1.0
	host.chat_card.offset_left = 8
	host.chat_card.offset_right = -8
	host.chat_card.offset_top = 8
	host.chat_card.offset_bottom = -8
	host.chat_layer.add_child(host.chat_card)
	host.chat_top_fade = TextureRect.new()
	host.chat_top_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.chat_top_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.chat_top_fade.stretch_mode = TextureRect.STRETCH_SCALE
	host.chat_top_fade.visible = false
	host.chat_layer.add_child(host.chat_top_fade)

	# 右下角缩小手柄：拖动改窗口大小
	host.chat_resize_grip = Control.new()
	host.chat_resize_grip.name = "chat_resize_grip"
	host.chat_resize_grip.anchor_left = 1.0
	host.chat_resize_grip.anchor_right = 1.0
	host.chat_resize_grip.anchor_top = 1.0
	host.chat_resize_grip.anchor_bottom = 1.0
	host.chat_resize_grip.offset_left = -44
	host.chat_resize_grip.offset_right = -8
	host.chat_resize_grip.offset_top = -44
	host.chat_resize_grip.offset_bottom = -8
	host.chat_resize_grip.mouse_filter = Control.MOUSE_FILTER_STOP
	host.chat_resize_grip.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	host.chat_resize_grip.tooltip_text = "拖动这里缩小/放大聊天窗"
	host.chat_resize_grip.gui_input.connect(host._chat_resize_input)
	host._wire_cursor(host.chat_resize_grip, DisplayServer.CURSOR_FDIAGSIZE)
	host.chat_layer.add_child(host.chat_resize_grip)
	host.chat_resize_bg = Panel.new()
	host.chat_resize_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.chat_resize_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.chat_resize_grip.add_child(host.chat_resize_bg)
	host.chat_resize_lab = Label.new()
	host.chat_resize_lab.text = "◢"
	host.chat_resize_lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.chat_resize_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.chat_resize_lab.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	host.chat_resize_lab.add_theme_font_size_override("font_size", 18)
	host.chat_resize_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.chat_resize_grip.add_child(host.chat_resize_lab)
	# 之前的 ◢ 拖拽角标落在卡片外，看起来像一块多余的方块；固定窗口后直接隐藏。
	host.chat_resize_grip.visible = false
	host.chat_resize_grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.chat_resize_bg.visible = false
	host.chat_resize_lab.visible = false
	host.chat_card_bg = TextureRect.new()
	host.chat_card_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.chat_card_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.chat_card_bg.stretch_mode = TextureRect.STRETCH_SCALE
	host.chat_card_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.chat_card_bg.visible = false
	host.chat_card.add_child(host.chat_card_bg)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	host.chat_card.add_child(vb)

	# ── 顶栏：大圆头像 + 名字 + 在线 + 圆钮 ──
	host.chat_header = PanelContainer.new()
	host.chat_header.custom_minimum_size = Vector2(0, 104)
	host.chat_header.mouse_filter = Control.MOUSE_FILTER_STOP
	host.chat_header.mouse_default_cursor_shape = Control.CURSOR_MOVE
	vb.add_child(host.chat_header)
	host._wire_cursor(host.chat_header, DisplayServer.CURSOR_MOVE)
	host.chat_header.gui_input.connect(host._chat_drag_input)
	var hm := MarginContainer.new()
	hm.add_theme_constant_override("margin_left", 28)
	hm.add_theme_constant_override("margin_right", 24)
	hm.add_theme_constant_override("margin_top", 14)
	hm.add_theme_constant_override("margin_bottom", 2)
	host.chat_header.add_child(hm)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	hm.add_child(hb)
	host.chat_avatar = host._chat_avatar_big()
	hb.add_child(host.chat_avatar)
	var hgap := Control.new()
	hgap.custom_minimum_size = Vector2(14, 0)
	hb.add_child(hgap)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 4)
	nv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.chat_name_lab = Label.new()
	host.chat_name_lab.text = "牛牛"
	host.chat_name_lab.add_theme_font_override("font", host._chat_font_get())
	host.chat_name_lab.add_theme_font_size_override("font_size", 42)
	nv.add_child(host.chat_name_lab)
	var onl := HBoxContainer.new()
	onl.add_theme_constant_override("separation", 4)
	var dot := Label.new()
	dot.text = "●"
	dot.add_theme_font_size_override("font_size", 13)
	dot.add_theme_color_override("font_color", Color("57c98a"))
	onl.add_child(dot)
	host.chat_sub_lab = Label.new()
	host.chat_sub_lab.text = host._t("在线", "Online")
	host.chat_sub_lab.add_theme_font_override("font", host._chat_font_get())
	host.chat_sub_lab.add_theme_font_size_override("font_size", 18)
	onl.add_child(host.chat_sub_lab)
	nv.add_child(onl)
	hb.add_child(nv)
	var sp0 := Control.new()
	sp0.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp0)
	var b_hist = host._circle_btn("⌕", 46, "聊天记录（可搜索）")
	b_hist.add_theme_font_size_override("font_size", 24)
	b_hist.pressed.connect(host._open_history)
	hb.add_child(b_hist)
	host.chat_mode_btn = host._circle_btn("聊", 46, "聊天 / 干活模式切换：两边记录和提示词完全分开")
	host.chat_mode_btn.add_theme_font_size_override("font_size", 22)
	host.chat_mode_btn.pressed.connect(host._toggle_chat_mode)
	hb.add_child(host.chat_mode_btn)
	host.chat_skin_btn = host._circle_btn("🎨", 46, "切换主题：糖果 / 手账 / 云朵")
	host.chat_skin_btn.pressed.connect(host._cycle_chat_skin)
	hb.add_child(host.chat_skin_btn)
	var b_set = host._circle_btn("⋯", 46, "设置与 API Key")
	b_set.pressed.connect(func(): host._toggle_set(true))
	hb.add_child(b_set)
	host.chat_min_btn = host._circle_btn("—", 34, "最小化成小屋胶囊（点胶囊恢复）")
	host.chat_min_btn.add_theme_font_size_override("font_size", 20)
	host.chat_min_btn.pressed.connect(host._minimize_chat)
	hb.add_child(host.chat_min_btn)
	host.chat_close_btn = host._circle_btn("✕", 34, "关闭")
	host.chat_close_btn.pressed.connect(host._close_chat)
	hb.add_child(host.chat_close_btn)

	# ── 店招 ──
	host.chat_tagline = Label.new()
	host.chat_tagline.text = "有你在，真好 ♡"
	host.chat_tagline.add_theme_font_override("font", host._chat_font_get())
	host.chat_tagline.add_theme_font_size_override("font_size", 24)
	var tagw := MarginContainer.new()
	tagw.add_theme_constant_override("margin_left", 38)
	tagw.add_theme_constant_override("margin_bottom", 4)
	tagw.add_child(host.chat_tagline)
	vb.add_child(tagw)

	# 主题选择移到「设置」里，聊天页不再放滑动条

	# ── API Key 设置行 ──
	host.chat_setrow = HBoxContainer.new()
	host.chat_setrow.name = "setrow"
	host.chat_setrow.add_theme_constant_override("separation", 8)
	host.chat_setrow.visible = false
	var ki := LineEdit.new()
	ki.name = "key_input"
	ki.secret = true
	ki.placeholder_text = "粘贴 DeepSeek API Key（sk-…）"
	ki.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ki.custom_minimum_size = Vector2(0, 44)
	ki.add_theme_font_override("font", host._chat_font_get())
	ki.add_theme_font_size_override("font_size", 15)
	host.chat_setrow.add_child(ki)
	var ks := Button.new()
	ks.text = "保存"
	ks.custom_minimum_size = Vector2(86, 44)
	ks.add_theme_font_override("font", host._chat_font_get())
	ks.add_theme_font_size_override("font_size", 16)
	ks.pressed.connect(host._save_key)
	host.chat_setrow.add_child(ks)
	var setwrap := MarginContainer.new()
	setwrap.add_theme_constant_override("margin_left", 26)
	setwrap.add_theme_constant_override("margin_right", 26)
	setwrap.add_child(host.chat_setrow)
	vb.add_child(setwrap)

	# ── 消息区 ──
	host.chat_scroll = ScrollContainer.new()
	host.chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.chat_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	host.chat_scroll.follow_focus = true
	var scroll_wrap := MarginContainer.new()
	scroll_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_wrap.add_theme_constant_override("margin_left", 24)
	scroll_wrap.add_theme_constant_override("margin_right", 22)
	scroll_wrap.add_theme_constant_override("margin_top", 6)
	scroll_wrap.add_theme_constant_override("margin_bottom", 2)
	scroll_wrap.add_child(host.chat_scroll)
	vb.add_child(scroll_wrap)
	host.chat_box = VBoxContainer.new()
	host.chat_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.chat_box.add_theme_constant_override("separation", 20)
	host.chat_scroll.add_child(host.chat_box)

	# ── 糖果快捷胶囊：只填输入框，不直接发送 ──
	host.chat_chip_row = HBoxContainer.new()
	host.chat_chip_row.add_theme_constant_override("separation", 8)
	var chip_pairs := [
		["💗 抱抱我", "抱抱我嘛～", "💗 Hug me", "Hug me~"],
		["👀 看看我", "看看我在干嘛", "👀 Look at me", "What am I doing?"],
		["📖 讲个故事", "给我讲个故事", "📖 Story", "Tell me a story"],
		["✨ 加油呀", "给我加加油", "✨ Cheer me", "Cheer me up"],
		["💬 陪我聊", "陪我说说话", "💬 Chat", "Talk to me"],
	]
	for pair in chip_pairs:
		var cb := Button.new()
		cb.text = pair[0]
		cb.custom_minimum_size = Vector2(0, 46)
		cb.add_theme_font_override("font", host._chat_font_get())
		cb.add_theme_font_size_override("font_size", 16)
		cb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cb.set_meta("zh_label", pair[0])
		cb.set_meta("en_label", pair[2])
		cb.set_meta("zh_fill", pair[1])
		cb.set_meta("en_fill", pair[3])
		host._wire_jelly_button(cb)
		cb.pressed.connect(host._on_quick_chip.bind(cb))
		host.chat_chip_row.add_child(cb)
	var chipw := MarginContainer.new()
	chipw.add_theme_constant_override("margin_left", 24)
	chipw.add_theme_constant_override("margin_right", 24)
	chipw.add_theme_constant_override("margin_top", 2)
	chipw.add_child(host.chat_chip_row)
	vb.add_child(chipw)

	# ── 待发送图片预览 ──
	host.chat_pic_row = HBoxContainer.new()
	host.chat_pic_row.add_theme_constant_override("separation", 10)
	host.chat_pic_row.visible = false
	host.chat_pic_tex = TextureRect.new()
	host.chat_pic_tex.custom_minimum_size = Vector2(72, 72)
	host.chat_pic_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.chat_pic_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	host.chat_pic_row.add_child(host.chat_pic_tex)
	host.chat_pic_label = Label.new()
	host.chat_pic_label.text = "图片已选，发送时会一起给牛牛看"
	host.chat_pic_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.chat_pic_label.add_theme_font_override("font", host._chat_font_get())
	host.chat_pic_label.add_theme_font_size_override("font_size", 13)
	host.chat_pic_row.add_child(host.chat_pic_label)
	var pic_x := Button.new()
	pic_x.text = "✕ 取消"
	pic_x.flat = true
	pic_x.add_theme_font_override("font", host._chat_font_get())
	pic_x.add_theme_font_size_override("font_size", 13)
	pic_x.pressed.connect(host._clear_chat_pic)
	host.chat_pic_row.add_child(pic_x)
	var picw := MarginContainer.new()
	picw.add_theme_constant_override("margin_left", 24)
	picw.add_theme_constant_override("margin_right", 24)
	picw.add_child(host.chat_pic_row)
	vb.add_child(picw)

	# ── 输入条：白胖药丸 + 圆头像 + 圆发送 ──
	host.chat_input_shell = PanelContainer.new()
	host.chat_input_shell.custom_minimum_size = Vector2(0, 82)
	var isw := MarginContainer.new()
	isw.add_theme_constant_override("margin_left", 22)
	isw.add_theme_constant_override("margin_right", 22)
	isw.add_theme_constant_override("margin_top", 4)
	isw.add_theme_constant_override("margin_bottom", 2)
	isw.add_child(host.chat_input_shell)
	vb.add_child(isw)
	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 8)
	host.chat_input_shell.add_child(ih)
	ih.add_child(host._input_avatar())
	host.chat_input = LineEdit.new()
	host.chat_input.placeholder_text = host._t("和牛牛说说话吧…", "Say something to NiuNiu…")
	host.chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.chat_input.custom_minimum_size = Vector2(0, 50)
	host.chat_input.add_theme_font_override("font", host._chat_font_get())
	host.chat_input.add_theme_font_size_override("font_size", 19)
	host.chat_input.text_submitted.connect(func(t): host._send_chat(t))
	host.chat_input.gui_input.connect(host._on_chat_input_event)
	ih.add_child(host.chat_input)
	host.chat_pic_btn = Button.new()
	host.chat_pic_btn.text = "＋"
	host.chat_pic_btn.tooltip_text = "选一张图片给牛牛看（也可以 Ctrl+V 粘贴截图）"
	host.chat_pic_btn.custom_minimum_size = Vector2(42, 42)
	host.chat_pic_btn.add_theme_font_override("font", host._chat_font_get())
	host.chat_pic_btn.add_theme_font_size_override("font_size", 22)
	host.chat_pic_btn.pressed.connect(host._pick_chat_image)
	host.chat_pic_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ih.add_child(host.chat_pic_btn)
	host.chat_draw_btn = Button.new()
	host.chat_draw_btn.text = "画"
	host.chat_draw_btn.tooltip_text = "让牛牛画一张：在输入框写「画：一只小猫」再回车"
	host.chat_draw_btn.custom_minimum_size = Vector2(42, 42)
	host.chat_draw_btn.add_theme_font_override("font", host._chat_font_get())
	host.chat_draw_btn.add_theme_font_size_override("font_size", 19)
	host.chat_draw_btn.pressed.connect(host._start_draw_prompt)
	host.chat_draw_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ih.add_child(host.chat_draw_btn)
	host.chat_sticker_btn = Button.new()
	host.chat_sticker_btn.text = "贴"
	host.chat_sticker_btn.tooltip_text = "让牛牛自己发一张表情包"
	host.chat_sticker_btn.custom_minimum_size = Vector2(42, 42)
	host.chat_sticker_btn.add_theme_font_override("font", host._chat_font_get())
	host.chat_sticker_btn.add_theme_font_size_override("font_size", 19)
	host.chat_sticker_btn.pressed.connect(host._manual_sticker)
	host.chat_sticker_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ih.add_child(host.chat_sticker_btn)
	host.chat_send = Button.new()
	host.chat_send.text = "" if host.send_jelly_tex else "➤"
	host.chat_send.icon = host.send_jelly_tex
	host.chat_send.expand_icon = true
	host.chat_send.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.chat_send.tooltip_text = "发送"
	host.chat_send.custom_minimum_size = Vector2(58, 58)
	host.chat_send.add_theme_font_override("font", host._chat_font_get())
	host.chat_send.add_theme_font_size_override("font_size", 26)
	host.chat_send.pressed.connect(func(): host._send_chat(host.chat_input.text))
	host.chat_send.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# 刚创建时 Godot 会给 Button 套一层默认灰底；先清掉，避免截图里出现灰色方块。
	host.NiuUI.clear_button_styles(host.chat_send)
	host._wire_cursor(host.chat_send, DisplayServer.CURSOR_POINTING_HAND)
	host._wire_jelly_button(host.chat_send)
	ih.add_child(host.chat_send)

	host.chat_status = Label.new()
	host.chat_status.add_theme_font_override("font", host._chat_font_get())
	host.chat_status.add_theme_font_size_override("font_size", 12)
	host.chat_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.chat_status.text = ""
	var stw := MarginContainer.new()
	stw.add_theme_constant_override("margin_left", 16)
	stw.add_theme_constant_override("margin_bottom", 4)
	stw.add_child(host.chat_status)
	vb.add_child(stw)

	# ── 历史抽屉 ──
	host.chat_dim = ColorRect.new()
	host.chat_dim.color = Color(0.22, 0.10, 0.14, 0.32)
	host.chat_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.chat_dim.visible = false
	host.chat_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	host.chat_dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			host._close_history())
	host.chat_layer.add_child(host.chat_dim)

	host.chat_drawer = PanelContainer.new()
	host.chat_drawer.anchor_left = 1.0
	host.chat_drawer.anchor_right = 1.0
	host.chat_drawer.anchor_top = 0.0
	host.chat_drawer.anchor_bottom = 1.0
	host.chat_drawer.offset_left = -690
	host.chat_drawer.offset_right = -26
	host.chat_drawer.offset_top = 26
	host.chat_drawer.offset_bottom = -26
	host.chat_drawer.visible = false
	host.chat_layer.add_child(host.chat_drawer)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 12)
	host.chat_drawer.add_child(dv)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 8)
	var dt := Label.new()
	dt.text = host._t("聊天记录", "Chat history")
	host.chat_hist_title = dt
	dt.add_theme_font_override("font", host._chat_font_get())
	dt.add_theme_font_size_override("font_size", 30)
	dh.add_child(dt)
	var dsp := Control.new()
	dsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dsp)
	host.chat_save_btn = Button.new()
	host.chat_save_btn.text = host._t("保存记录", "Save")
	host.chat_save_btn.custom_minimum_size = Vector2(112, 38)
	host.chat_save_btn.add_theme_font_override("font", host._chat_font_get())
	host.chat_save_btn.add_theme_font_size_override("font_size", 15)
	host.chat_save_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	host.chat_save_btn.pressed.connect(host._save_chat_now)
	dh.add_child(host.chat_save_btn)
	host.chat_clear_btn = Button.new()
	host.chat_clear_btn.text = "清空"
	host.chat_clear_btn.custom_minimum_size = Vector2(68, 38)
	host.chat_clear_btn.add_theme_font_override("font", host._chat_font_get())
	host.chat_clear_btn.add_theme_font_size_override("font_size", 15)
	host.chat_clear_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	host.chat_clear_btn.pressed.connect(host._on_clear_chat_pressed)
	dh.add_child(host.chat_clear_btn)
	var dx = host._circle_btn("✕", 36, "关闭")
	host.chat_hist_close = dx
	dx.pressed.connect(host._close_history)
	dh.add_child(dx)
	dv.add_child(dh)
	host.chat_hist_search = LineEdit.new()
	host.chat_hist_search.placeholder_text = host._t("搜聊天记录…", "Search messages…")
	host.chat_hist_search.custom_minimum_size = Vector2(0, 52)
	host.chat_hist_search.add_theme_font_override("font", host._chat_font_get())
	host.chat_hist_search.add_theme_font_size_override("font_size", 17)
	host.chat_hist_search.text_changed.connect(func(t):
		host.chat_hist_filter = t.strip_edges()
		host.chat_hist_page = 0
		host._render_history())
	dv.add_child(host.chat_hist_search)
	host.chat_hist_scroll = ScrollContainer.new()
	host.chat_hist_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.chat_hist_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.chat_hist_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var hist_wrap := Control.new()
	hist_wrap.custom_minimum_size = Vector2(0, 220)
	hist_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hist_wrap.add_child(host.chat_hist_scroll)
	dv.add_child(hist_wrap)
	host.chat_hist_box = VBoxContainer.new()
	host.chat_hist_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.chat_hist_box.add_theme_constant_override("separation", 12)
	host.chat_hist_scroll.add_child(host.chat_hist_box)
	host.chat_hist_more = Button.new()
	host.chat_hist_more.text = "加载更多"
	host.chat_hist_more.custom_minimum_size = Vector2(0, 40)
	host.chat_hist_more.add_theme_font_override("font", host._chat_font_get())
	host.chat_hist_more.add_theme_font_size_override("font_size", 15)
	host.chat_hist_more.pressed.connect(func():
		host.chat_hist_page += 1
		host._render_history())
	dv.add_child(host.chat_hist_more)
	var memp := PanelContainer.new()
	memp.name = "memp"
	memp.custom_minimum_size = Vector2(0, 128)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	memp.add_child(mv)
	var mt := Label.new()
	mt.text = "牛牛记得"
	host.chat_mem_title = mt
	mt.add_theme_font_override("font", host._chat_font_get())
	mt.add_theme_font_size_override("font_size", 17)
	mv.add_child(mt)
	host.chat_mem_box = VBoxContainer.new()
	host.chat_mem_box.add_theme_constant_override("separation", 5)
	mv.add_child(host.chat_mem_box)
	dv.add_child(memp)

	# 选图对话框
	host.chat_file_dlg = FileDialog.new()
	host.chat_file_dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	host.chat_file_dlg.access = FileDialog.ACCESS_FILESYSTEM
	host.chat_file_dlg.use_native_dialog = true
	host.chat_file_dlg.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp, *.bmp ; 图片"])
	host.chat_file_dlg.file_selected.connect(host._on_chat_image_picked)
	host.chat_win.add_child(host.chat_file_dlg)

	if host.http == null:
		host.http = HTTPRequest.new()
		host.http.timeout = 30.0
		host.add_child(host.http)
		host.http.request_completed.connect(host._on_chat_done)

	host._apply_chat_skin()
	host._load_memory()

