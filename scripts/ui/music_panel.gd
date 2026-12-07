extends RefCounted

# 音乐面板骨架：从 main.gd 的 _build_music_panel 整块搬出（2026-12-06）。
# 只负责建窗与排版，行为仍由 host 上的 _do_music_search / _apply_music_filter 等驱动。

static func build(host) -> void:
	host.get_tree().root.gui_embed_subwindows = false
	host.music_win = Window.new()
	host.music_win.title = "牛牛的音乐"
	host.music_win.size = Vector2i(960, 1040)
	host.music_win.min_size = Vector2i(820, 860)
	host.music_win.borderless = true
	host.music_win.transparent_bg = true
	host.music_win.always_on_top = host.on_top
	host.music_win.visible = false
	host.music_win.close_requested.connect(host._close_music_panel)
	host.add_child(host.music_win)
	host.music_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.075, 0.082, 0.112, 1.0)
	sb.set_corner_radius_all(36)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 22
	sb.content_margin_bottom = 20
	sb.set_border_width_all(1)
	sb.border_color = Color(0.85, 0.62, 1.0, 0.30)
	sb.shadow_color = Color(0.05, 0.03, 0.08, 0.35)
	sb.shadow_size = 34
	sb.shadow_offset = Vector2(0, 16)
	host.music_panel.add_theme_stylebox_override("panel", sb)
	host.music_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	host.music_panel.visible = false
	host.music_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	host.music_panel.add_child(vb)

	var t := Label.new()
	t.text = "♪ 牛牛的音乐"
	t.add_theme_font_override("font", host.ui_font)
	t.add_theme_font_size_override("font_size", 32)
	t.add_theme_color_override("font_color", Color(0.95, 0.90, 1.0))
	vb.add_child(t)
	host.music_now = Label.new()
	host.music_now.text = "现在播放：还没有点歌"
	host.music_now.add_theme_font_override("font", host.ui_font)
	host.music_now.add_theme_font_size_override("font_size", 16)
	host.music_now.add_theme_color_override("font_color", Color(0.72, 0.70, 0.82))
	host.music_now.clip_text = true
	host.music_now.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vb.add_child(host.music_now)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	host.music_search = LineEdit.new()
	host.music_search.placeholder_text = "搜歌名 / 歌手"
	host.music_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.music_search.custom_minimum_size.y = 56
	host.music_search.add_theme_font_override("font", host.ui_font)
	host.music_search.add_theme_font_size_override("font_size", 20)
	host.music_search.text_submitted.connect(func(_x): host._do_music_search())
	hb.add_child(host.music_search)
	var search_btn = host._music_btn("搜索", func(): host._do_music_search(), 56)
	search_btn.flat = false
	search_btn.add_theme_font_size_override("font_size", 18)
	search_btn.custom_minimum_size.x = 76
	hb.add_child(search_btn)

	# 选项行：只要原版 / 本地曲库
	var opt := HBoxContainer.new()
	opt.add_theme_constant_override("separation", 12)
	var only := CheckBox.new()
	only.text = "只要原版"
	only.button_pressed = true
	only.add_theme_font_override("font", host.ui_font)
	only.add_theme_font_size_override("font_size", 18)
	only.add_theme_color_override("font_color", Color(0.78, 0.78, 0.9))
	only.tooltip_text = "勾上就不显示 DJ 版、伴奏、加速/慢速、纯音乐这些"
	only.toggled.connect(func(on: bool):
		host.music_only_orig = on
		host._apply_music_filter(host.music_search.text.strip_edges()))
	opt.add_child(only)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.add_child(sp2)
	var local_btn = host._music_btn("本地曲库", func(): host._show_local_library(), 48)
	local_btn.flat = false
	local_btn.add_theme_font_size_override("font_size", 18)
	local_btn.custom_minimum_size.x = 104
	opt.add_child(local_btn)
	vb.add_child(opt)

	host.music_status = Label.new()
	host.music_status.text = "搜歌，或点「本地曲库」放已下载的"
	host.music_status.add_theme_font_override("font", host.ui_font)
	host.music_status.add_theme_font_size_override("font_size", 15)
	host.music_status.add_theme_color_override("font_color", Color(0.72, 0.70, 0.82))
	# 状态里会带完整路径，不裁掉的话这行会把面板最小宽度撑爆、整个面板往右跑
	host.music_status.clip_text = true
	host.music_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host.music_status.custom_minimum_size = Vector2(0, 0)
	host.music_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(host.music_status)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	host.music_list_box = VBoxContainer.new()
	host.music_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.music_list_box.add_theme_constant_override("separation", 8)
	sc.add_child(host.music_list_box)

	# 分页条：本地曲库很长，一页只放 8 首，字号和右侧按钮才能放大。
	host.music_pager = HBoxContainer.new()
	host.music_pager.alignment = BoxContainer.ALIGNMENT_CENTER
	host.music_pager.add_theme_constant_override("separation", 14)
	host.music_pager.visible = false
	host.music_prev_btn = host._music_btn("上一页", func(): host._music_turn_page(-1), 46)
	host.music_next_btn = host._music_btn("下一页", func(): host._music_turn_page(1), 46)
	host.music_prev_btn.flat = false
	host.music_next_btn.flat = false
	for pb in [host.music_prev_btn, host.music_next_btn]:
		(pb as Button).add_theme_font_size_override("font_size", 18)
		(pb as Button).custom_minimum_size.x = 96
	host.music_pager.add_child(host.music_prev_btn)
	host.music_page_label = Label.new()
	host.music_page_label.text = "第 1 / 1 页"
	host.music_page_label.custom_minimum_size = Vector2(116, 0)
	host.music_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.music_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.music_page_label.add_theme_font_override("font", host.ui_font)
	host.music_page_label.add_theme_font_size_override("font_size", 18)
	host.music_page_label.add_theme_color_override("font_color", Color(0.72, 0.70, 0.82))
	host.music_pager.add_child(host.music_page_label)
	host.music_pager.add_child(host.music_next_btn)
	vb.add_child(host.music_pager)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	var stopb = host._music_btn("停止播放", func(): 
		if host.music != null:
			host.music.stop()
		if host.music_bar:
			host.music_bar.visible = false
		host._close_music_panel()
		host._show_bubble("音乐停了"), 52)
	stopb.flat = false
	stopb.add_theme_font_size_override("font_size", 18)
	stopb.custom_minimum_size.x = 132
	foot.add_child(stopb)
	var cb := Button.new()
	cb.text = "收起"
	cb.add_theme_font_override("font", host.ui_font)
	cb.add_theme_font_size_override("font_size", 18)
	cb.custom_minimum_size.y = 52
	cb.pressed.connect(func(): host._close_music_panel())
	foot.add_child(cb)
	vb.add_child(foot)
	host.music_win.add_child(host.music_panel)

## 面板尺寸必须自己算：anchor 是相对 ui 容器的，ui 尺寸和窗口不一致时
## 面板就会缩成一条，搜索框根本点不到。

