extends RefCounted

# 从 main.gd 整块搬出（2026-12-06），逻辑原样，不改行为。

static func build(host) -> void:
	if host.meshy_win != null:
		return
	host.meshy_win = Window.new()
	host.meshy_win.title = "牛牛 · Meshy 解密"
	host.meshy_win.size = Vector2i(820, 780)
	host.meshy_win.min_size = Vector2i(700, 600)
	host.meshy_win.transparent = false
	host.meshy_win.unresizable = false
	host.meshy_win.always_on_top = true
	host.meshy_win.visible = false
	host.meshy_win.close_requested.connect(func(): host.meshy_win.visible = false)
	host.meshy_win.files_dropped.connect(host._on_files_dropped)
	host.add_child(host.meshy_win)

	host.meshy_panel = PanelContainer.new()
	var ps = host._panel_style(Color(0.055, 0.065, 0.095, 1.0), 0, Color(1, 1, 1, 0.08))
	ps.content_margin_left = 0
	ps.content_margin_right = 0
	ps.content_margin_top = 0
	ps.content_margin_bottom = 0
	host.meshy_panel.add_theme_stylebox_override("panel", ps)
	host.meshy_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.meshy_win.add_child(host.meshy_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	host.meshy_panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 1)
	var title := Label.new()
	title.text = "Meshy 解密"
	title.add_theme_font_override("font", host.ui_font)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	titles.add_child(title)
	var sub := Label.new()
	sub.text = "把 .meshy 交给牛牛，几秒变 GLB / Blender 工程"
	sub.add_theme_font_override("font", host.ui_font)
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.48, 0.58, 0.72))
	titles.add_child(sub)
	head.add_child(titles)
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hsp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(hsp)
	vb.add_child(head)

	var hint := Label.new()
	hint.text = "也可以直接把 .meshy 拖到牛牛或这个窗口里"
	hint.add_theme_font_override("font", host.ui_font)
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.40, 0.50, 0.64))
	vb.add_child(hint)

	# 输入文件
	var f_lab := Label.new()
	f_lab.text = "输入文件"
	f_lab.add_theme_font_override("font", host.ui_font)
	f_lab.add_theme_font_size_override("font_size", 16)
	f_lab.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	vb.add_child(f_lab)
	var file_row := HBoxContainer.new()
	file_row.add_theme_constant_override("separation", 10)
	host.meshy_file_edit = LineEdit.new()
	host._style_meshy_line(host.meshy_file_edit)
	host.meshy_file_edit.placeholder_text = "选择或粘贴 .meshy 文件路径"
	host.meshy_file_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.meshy_file_edit.text_changed.connect(host._on_meshy_file_text_changed)
	file_row.add_child(host.meshy_file_edit)
	var pick_file = host._mini("选择…", host._pick_meshy_file, 42)
	pick_file.custom_minimum_size.x = 104
	file_row.add_child(pick_file)
	vb.add_child(file_row)

	# 输出目录
	var o_lab := Label.new()
	o_lab.text = "保存到"
	o_lab.add_theme_font_override("font", host.ui_font)
	o_lab.add_theme_font_size_override("font_size", 16)
	o_lab.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	vb.add_child(o_lab)
	var out_row := HBoxContainer.new()
	out_row.add_theme_constant_override("separation", 10)
	host.meshy_out_edit = LineEdit.new()
	host._style_meshy_line(host.meshy_out_edit)
	host.meshy_out_edit.placeholder_text = "默认与 .meshy 同目录"
	host.meshy_out_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out_row.add_child(host.meshy_out_edit)
	var pick_dir = host._mini("选择目录…", host._pick_meshy_outdir, 42)
	pick_dir.custom_minimum_size.x = 124
	out_row.add_child(pick_dir)
	vb.add_child(out_row)

	# 输出格式
	var fmt_row := HBoxContainer.new()
	fmt_row.add_theme_constant_override("separation", 12)
	var fmt_lab := Label.new()
	fmt_lab.text = "输出格式"
	fmt_lab.custom_minimum_size.x = 74
	fmt_lab.add_theme_font_override("font", host.ui_font)
	fmt_lab.add_theme_font_size_override("font_size", 16)
	fmt_lab.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	fmt_row.add_child(fmt_lab)
	host.meshy_mode_opt = OptionButton.new()
	host.meshy_mode_opt.add_item("只要 GLB（最快）", 0)
	host.meshy_mode_opt.add_item("只要 BLEND", 1)
	host.meshy_mode_opt.add_item("两个都要", 2)
	host.meshy_mode_opt.selected = host._meshy_mode_index()
	host.meshy_mode_opt.custom_minimum_size = Vector2(190, 42)
	host.meshy_mode_opt.add_theme_font_override("font", host.ui_font)
	host.meshy_mode_opt.add_theme_font_size_override("font_size", 15)
	host.meshy_mode_opt.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	host.meshy_mode_opt.add_theme_stylebox_override("normal", host._panel_style(Color(1, 1, 1, 0.06), 8, Color(1, 1, 1, 0.12)))
	host.meshy_mode_opt.add_theme_stylebox_override("hover", host._panel_style(Color(0.32, 0.52, 1.0, 0.22), 8, Color(1, 1, 1, 0.18)))
	host.meshy_mode_opt.add_theme_stylebox_override("pressed", host._panel_style(Color(0.32, 0.52, 1.0, 0.36), 8, Color(1, 1, 1, 0.22)))
	host.meshy_mode_opt.item_selected.connect(host._on_meshy_mode_changed)
	fmt_row.add_child(host.meshy_mode_opt)
	host.meshy_render_check = CheckBox.new()
	host.meshy_render_check.text = "额外渲一张预览图（慢）"
	host.meshy_render_check.button_pressed = host.meshy_render
	host.meshy_render_check.add_theme_font_override("font", host.ui_font)
	host.meshy_render_check.add_theme_font_size_override("font_size", 15)
	host.meshy_render_check.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	host.meshy_render_check.toggled.connect(func(on: bool):
		host.meshy_render = on
		host._save_cfg()
	)
	fmt_row.add_child(host.meshy_render_check)
	var fsp := Control.new()
	fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fsp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fmt_row.add_child(fsp)
	vb.add_child(fmt_row)

	# 日志
	var log_lab := Label.new()
	log_lab.text = "运行日志"
	log_lab.add_theme_font_override("font", host.ui_font)
	log_lab.add_theme_font_size_override("font_size", 16)
	log_lab.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	vb.add_child(log_lab)
	var log_panel := PanelContainer.new()
	log_panel.add_theme_stylebox_override("panel", host._panel_style(Color(0.018, 0.024, 0.038, 1.0), 10, Color(1, 1, 1, 0.08)))
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.custom_minimum_size = Vector2(0, 230)
	vb.add_child(log_panel)
	host.meshy_log = RichTextLabel.new()
	host.meshy_log.bbcode_enabled = false
	host.meshy_log.scroll_active = true
	host.meshy_log.scroll_following = true
	host.meshy_log.selection_enabled = true
	host.meshy_log.fit_content = false
	host.meshy_log.add_theme_font_override("normal_font", host.ui_font)
	host.meshy_log.add_theme_font_size_override("normal_font_size", 14)
	host.meshy_log.add_theme_color_override("default_color", Color(0.78, 0.86, 0.96))
	log_panel.add_child(host.meshy_log)
	host.meshy_log.append_text("准备就绪。\n选一个 .meshy，牛牛会在后台解密，不会卡住聊天。\n")

	# 底栏
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	host.meshy_status = Label.new()
	host.meshy_status.text = "准备就绪"
	host.meshy_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.meshy_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.meshy_status.add_theme_font_override("font", host.ui_font)
	host.meshy_status.add_theme_font_size_override("font_size", 14)
	host.meshy_status.add_theme_color_override("font_color", Color(0.56, 0.76, 0.64))
	bottom.add_child(host.meshy_status)
	host.meshy_open_dir_btn = host._mini("打开输出目录", host._open_meshy_outdir, 42)
	host.meshy_open_dir_btn.disabled = true
	host.meshy_open_dir_btn.custom_minimum_size.x = 132
	bottom.add_child(host.meshy_open_dir_btn)
	host.meshy_open_blend_btn = host._mini("在 Blender 打开", host._open_meshy_blend, 42)
	host.meshy_open_blend_btn.disabled = true
	host.meshy_open_blend_btn.custom_minimum_size.x = 144
	bottom.add_child(host.meshy_open_blend_btn)
	host.meshy_start_btn = host._mini("开始转换", host._start_meshy, 46)
	host.meshy_start_btn.custom_minimum_size.x = 132
	host.meshy_start_btn.add_theme_stylebox_override("normal", host._panel_style(Color(0.25, 0.48, 0.98, 0.95), 10, Color(1, 1, 1, 0.18)))
	host.meshy_start_btn.add_theme_stylebox_override("hover", host._panel_style(Color(0.34, 0.58, 1.0, 0.98), 10, Color(1, 1, 1, 0.25)))
	host.meshy_start_btn.add_theme_stylebox_override("pressed", host._panel_style(Color(0.20, 0.40, 0.88, 1.0), 10, Color(1, 1, 1, 0.20)))
	host.meshy_start_btn.add_theme_color_override("font_color", Color(1, 1, 1))
	bottom.add_child(host.meshy_start_btn)
	vb.add_child(bottom)

	# 文件选择 / 目录选择
	host.meshy_file_dlg = FileDialog.new()
	host.meshy_file_dlg.title = "选择 Meshy 文件"
	host.meshy_file_dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	host.meshy_file_dlg.access = FileDialog.ACCESS_FILESYSTEM
	host.meshy_file_dlg.use_native_dialog = true
	host.meshy_file_dlg.filters = PackedStringArray(["*.meshy ; Meshy 加密模型"])
	host.meshy_file_dlg.file_selected.connect(host._on_meshy_file_selected)
	host.meshy_win.add_child(host.meshy_file_dlg)
	host.meshy_dir_dlg = FileDialog.new()
	host.meshy_dir_dlg.title = "选择输出目录"
	host.meshy_dir_dlg.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	host.meshy_dir_dlg.access = FileDialog.ACCESS_FILESYSTEM
	host.meshy_dir_dlg.use_native_dialog = true
	host.meshy_dir_dlg.dir_selected.connect(host._on_meshy_dir_selected)
	host.meshy_win.add_child(host.meshy_dir_dlg)

	host._sync_meshy_render_enabled()
