extends RefCounted

# 从 main.gd 整块搬出（2026-12-06），逻辑原样，不改行为。

static func build(host) -> void:
	host.get_tree().root.gui_embed_subwindows = false
	host.set_win = Window.new()
	host.set_win.title = "牛牛 · 设置"
	var usr := DisplayServer.screen_get_usable_rect()
	var ww := clampi(usr.size.x - 240, 900, 1160)
	var wh := clampi(usr.size.y - 180, 760, 1080)
	host.set_win.size = Vector2i(ww, wh)
	host.set_win.min_size = Vector2i(900, 760)
	host.set_win.borderless = true
	host.set_win.transparent = true
	host.set_win.unresizable = true
	host.set_win.always_on_top = true
	host.set_win.visible = false
	host.set_win.close_requested.connect(func(): host._toggle_set(false))
	host.set_win.window_input.connect(host._on_setwin_window_input)
	host.add_child(host.set_win)

	host.set_panel = PanelContainer.new()
	host.set_panel.add_theme_stylebox_override("panel",
		host._panel_style(Color(0.055, 0.065, 0.095, 1.0), 18, Color(1, 1, 1, 0.13)))
	host.set_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.set_panel.custom_minimum_size = Vector2(900, 760)
	host.set_panel.visible = false
	host.set_win.add_child(host.set_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 22)
	host.set_panel.add_child(margin)
	margin.add_child(vb)

	# 标题栏
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	head.mouse_default_cursor_shape = Control.CURSOR_MOVE
	head.tooltip_text = "按住拖动设置窗口"
	head.custom_minimum_size = Vector2(0, 48)
	head.gui_input.connect(host._on_setwin_head_input)
	var title := Label.new()
	title.name = "set_title"
	title.text = "牛牛 · 设置"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_override("font", host.ui_font)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	head.add_child(title)
	var sub := Label.new()
	sub.text = "所有偏好都在这里"
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_theme_font_override("font", host.ui_font)
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.48, 0.58, 0.72))
	head.add_child(sub)
	var sp := Control.new()
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var xb := Button.new()
	xb.name = "set_close"
	xb.text = "✕"
	xb.flat = false
	xb.custom_minimum_size = Vector2(44, 44)
	xb.add_theme_font_override("font", host.ui_font)
	xb.add_theme_font_size_override("font_size", 22)
	xb.add_theme_color_override("font_color", Color(0.62, 0.66, 0.75))
	xb.add_theme_color_override("font_hover_color", Color(0.40, 0.26, 0.32))
	xb.add_theme_color_override("font_pressed_color", Color(0.40, 0.26, 0.32))
	xb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	xb.tooltip_text = "关闭设置"
	xb.pressed.connect(func(): host._toggle_set(false))
	head.add_child(xb)
	vb.add_child(head)

	var sc := ScrollContainer.new()
	host.set_scroll = sc
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 40)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.custom_minimum_size = Vector2(maxf(760.0, float(ww) - 120.0), 0)
	sc.add_child(cols)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.0
	cols.add_child(left)
	var lhead := Label.new()
	lhead.text = "日常 · 桌宠"
	lhead.add_theme_font_override("font", host.ui_font)
	lhead.add_theme_font_size_override("font_size", 19)
	lhead.add_theme_color_override("font_color", Color(0.96, 0.76, 0.82))
	left.add_child(lhead)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.0
	cols.add_child(right)
	var rhead := Label.new()
	rhead.text = "模型 · 技能"
	rhead.add_theme_font_override("font", host.ui_font)
	rhead.add_theme_font_size_override("font_size", 19)
	rhead.add_theme_color_override("font_color", Color(0.72, 0.84, 1.0))
	right.add_child(rhead)
	var body := left

	# ── 声音
	host._grp(body, "声音")
	var bs = host._mini("音效：开", func(): host._toggle_sound())
	bs.name = "tg_sound"
	host._set_row(body, "音效开关", bs)
	host.vol_slider = HSlider.new()
	host.vol_slider.min_value = 0
	host.vol_slider.max_value = 100
	host.vol_slider.step = 1
	host.vol_slider.value = host.sfx_vol * 100.0
	host.vol_slider.custom_minimum_size = Vector2(0, 30)
	host.vol_slider.value_changed.connect(func(v: float):
		host.sfx_vol = clampf(v / 100.0, 0.0, 1.0)
		host._sync_settings()
		host._save_cfg()
		# 拖的时候每 0.4 秒给一声，方便边拖边听
		var now := Time.get_ticks_msec() / 1000.0
		if host.sound_on and now - host.vol_last_try > 0.4:
			host.vol_last_try = now
			host._play_sfx("pop", 1.2))
	host.vol_slider.drag_ended.connect(func(_v): host._play_sfx("pop", 1.2))
	host._set_row(body, "音量", host.vol_slider)

	# ── 互动
	host._grp(body, "互动")
	var bf = host._mini("跟着鼠标走：关", func(): host._toggle_follow())
	bf.name = "tg_follow"
	host._set_row(body, "跟鼠标", bf)
	var bl = host._mini("锁定位置：关", func(): host._toggle_lock())
	bl.name = "tg_lock"
	host._set_row(body, "锁位置", bl)
	var bk = host._mini("眼神看鼠标：开", func():
		host.look_mouse = not host.look_mouse
		host._sync_settings()
		host._save_cfg())
	bk.name = "tg_look"
	host._set_row(body, "眼神跟随", bk)
	var bc = host._mini("自己说话：开", func():
		host.chatter_on = not host.chatter_on
		host._sync_settings()
		host._save_cfg())
	bc.name = "tg_chatter"
	host._set_row(body, "自言自语", bc)
	var bsi = host._mini("主动搭话：每 1 小时", func(): host._cycle_social_interval())
	bsi.name = "tg_social"
	host._set_row(body, "主动互动", bsi)

	# ── 表情包
	host._grp(body, "表情包")
	var bst = host._mini("自动发表情包：开", func(): host._toggle_sticker_auto())
	bst.name = "tg_sticker"
	host._set_row(body, "自动表情", bst)
	var bstint = host._mini("间隔：每 2 小时", func(): host._cycle_sticker_interval())
	bstint.name = "tg_sticker_int"
	host._set_row(body, "表情间隔", bstint)
	var bstnow = host._mini("现在发一张", func(): host._manual_sticker())
	host._set_row(body, "手动表情", bstnow)

	# ── 外观
	host._grp(body, "外观")
	host.bright_slider = HSlider.new()
	host.bright_slider.min_value = 55
	host.bright_slider.max_value = 140
	host.bright_slider.step = 1
	host.bright_slider.value = host.user_bright * 100.0
	host.bright_slider.custom_minimum_size = Vector2(0, 30)
	host.bright_slider.value_changed.connect(func(v: float):
		host.user_bright = clampf(v / 100.0, 0.55, 1.4)
		host._sync_settings()
		host._save_cfg())
	host._set_row(body, "亮度", host.bright_slider)
	var ba = host._mini("日夜自适应：开", func():
		host.auto_light = not host.auto_light
		host._sync_settings()
		host._save_cfg())
	ba.name = "tg_auto"
	host._set_row(body, "日夜", ba)
	var zr := HBoxContainer.new()
	zr.add_theme_constant_override("separation", 6)
	var zm = host._mini("－ 变小", func(): host._zoom_next(-1))
	zm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zr.add_child(zm)
	var zp = host._mini("＋ 变大", func(): host._zoom_next(1))
	zp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zr.add_child(zp)
	host._set_row(body, "大小", zr)

	host._grp(body, "主题")
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 6)
	for item in [["candy", "糖果"], ["journal", "手账"], ["cloud", "云朵"]]:
		var key: String = item[0]
		var tb = host._mini(str(item[1]), func(): host._set_chat_skin(key), 44)
		tb.name = "theme_" + key
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		th.add_child(tb)
	body.add_child(th)
	var blang = host._mini("语言：中文", func(): host._toggle_lang(), 44)
	blang.name = "tg_lang"
	host._set_row(body, "语言", blang)

	# ── Agnes 网关（生图）
	body = right
	host._grp(body, "Agnes 网关（生图）")
	var ak := LineEdit.new()
	ak.name = "set_agnes_key"
	ak.secret = true
	ak.placeholder_text = "Agnes API Key（sk-…）"
	ak.text = host.agnes_key
	ak.custom_minimum_size = Vector2(0, 44)
	ak.add_theme_font_override("font", host.ui_font)
	ak.add_theme_font_size_override("font_size", 18)
	ak.add_theme_stylebox_override("normal", host._panel_style(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.10)))
	ak.add_theme_stylebox_override("focus", host._panel_style(Color(1, 1, 1, 0.10), 8, Color(0.4, 0.62, 1.0, 0.7)))
	host._set_row(body, "网关 Key", ak)
	var at := LineEdit.new()
	at.name = "set_agnes_text"
	at.text = host.agnes_text_model
	at.custom_minimum_size = Vector2(0, 44)
	at.add_theme_font_override("font", host.ui_font)
	at.add_theme_font_size_override("font_size", 18)
	at.add_theme_stylebox_override("normal", host._panel_style(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.10)))
	at.add_theme_stylebox_override("focus", host._panel_style(Color(1, 1, 1, 0.10), 8, Color(0.4, 0.62, 1.0, 0.7)))
	host._set_row(body, "网关文本模型", at)
	var agi := LineEdit.new()
	agi.name = "set_agnes_image"
	agi.text = host.agnes_image_model
	agi.custom_minimum_size = Vector2(0, 44)
	agi.add_theme_font_override("font", host.ui_font)
	agi.add_theme_font_size_override("font_size", 18)
	agi.add_theme_stylebox_override("normal", host._panel_style(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.10)))
	agi.add_theme_stylebox_override("focus", host._panel_style(Color(1, 1, 1, 0.10), 8, Color(0.4, 0.62, 1.0, 0.7)))
	host._set_row(body, "画图模型", agi)

	# ── 模型调用日志（每次请求都能看到走的是 Agnes 还是 DeepSeek）
	host._grp(body, "模型调用日志")
	var blog = host._mini("刷新日志", func(): host._refresh_model_log())
	host._set_row(body, "全部历史", blog)
	var bfile = host._mini("打开日志文件", func(): OS.shell_open(ProjectSettings.globalize_path("user://logs/agent.log")))
	host._set_row(body, "完整日志", bfile)
	host.model_log_lab = RichTextLabel.new()
	host.model_log_lab.name = "model_log"
	host.model_log_lab.bbcode_enabled = true
	host.model_log_lab.scroll_active = true
	host.model_log_lab.scroll_following = true
	host.model_log_lab.custom_minimum_size = Vector2(0, 190)
	host.model_log_lab.add_theme_font_override("normal_font", host.ui_font)
	host.model_log_lab.add_theme_font_size_override("normal_font_size", 14)
	host.model_log_lab.add_theme_stylebox_override("normal", host._panel_style(Color(0.06, 0.08, 0.12, 0.92), 8, Color(1, 1, 1, 0.10)))
	body.add_child(host.model_log_lab)
	host._refresh_model_log()

	# ── DeepSeek 文本（默认）
	host._grp(body, "DeepSeek 文本（默认）")
	var ki := LineEdit.new()
	ki.name = "set_key"
	ki.secret = true
	ki.placeholder_text = "DeepSeek API Key（sk-…）"
	ki.text = host.api_key
	ki.custom_minimum_size = Vector2(0, 44)
	ki.add_theme_font_override("font", host.ui_font)
	ki.add_theme_font_size_override("font_size", 18)
	ki.add_theme_stylebox_override("normal", host._panel_style(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.10)))
	ki.add_theme_stylebox_override("focus", host._panel_style(Color(1, 1, 1, 0.10), 8, Color(0.4, 0.62, 1.0, 0.7)))
	host._set_row(body, "文本 Key", ki)
	var mi := LineEdit.new()
	mi.name = "set_model"
	mi.text = host.api_model
	mi.custom_minimum_size = Vector2(0, 44)
	mi.add_theme_font_override("font", host.ui_font)
	mi.add_theme_font_size_override("font_size", 18)
	mi.add_theme_stylebox_override("normal", host._panel_style(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.10)))
	mi.add_theme_stylebox_override("focus", host._panel_style(Color(1, 1, 1, 0.10), 8, Color(0.4, 0.62, 1.0, 0.7)))
	host._set_row(body, "文本模型", mi)
	var bpk = host._mini("偷看屏幕：开", func():
		host.peek_on = not host.peek_on
		host._sync_settings()
		host._save_cfg())
	bpk.name = "tg_peek"
	host._set_row(body, "偷看", bpk)
	var bt = host._mini("思考模式：关", func():
		host.thinking_on = not host.thinking_on
		host._sync_settings()
		host._save_cfg())
	bt.name = "tg_think"
	host._set_row(body, "思考", bt)
	var sv = host._mini("保存 AI 设置", func(): host._save_ai_from_settings(true), 44)
	body.add_child(sv)

	# ── MCP 技能（桌面 / 浏览器 / 网页）
	host._grp(body, "MCP 技能（桌面 / 浏览器 / 网页）")
	var bmcp = host._mini("总开关：开", func(): host._toggle_mcp())
	bmcp.name = "tg_mcp"
	host._set_row(body, "MCP 总开关", bmcp)
	var bwin = host._mini("Windows-MCP：开", func(): host._toggle_mcp_windows())
	bwin.name = "tg_mcp_win"
	host._set_row(body, "桌面技能", bwin)
	var bpond = host._mini("Pond 浏览器：开", func(): host._toggle_mcp_pond())
	bpond.name = "tg_mcp_pond"
	host._set_row(body, "浏览器技能", bpond)
	var bweb = host._mini("网页读取：开", func(): host._toggle_mcp_web())
	bweb.name = "tg_mcp_web"
	host._set_row(body, "网页读取", bweb)
	var bconsent = host._mini("接管确认：自动允许", func(): host._toggle_mcp_auto_consent())
	bconsent.name = "tg_mcp_consent"
	host._set_row(body, "接管确认", bconsent)
	host.mcp_interval_edit = LineEdit.new()
	host.mcp_interval_edit.name = "set_mcp_interval"
	host.mcp_interval_edit.text = str(int(host.mcp_action_interval))
	host.mcp_interval_edit.placeholder_text = "动作间隔秒（默认 10，0 = 不限速）"
	host.mcp_interval_edit.custom_minimum_size = Vector2(0, 44)
	host.mcp_interval_edit.add_theme_font_override("font", host.ui_font)
	host.mcp_interval_edit.add_theme_font_size_override("font_size", 18)
	host.mcp_interval_edit.add_theme_stylebox_override("normal", host._panel_style(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.10)))
	host.mcp_interval_edit.add_theme_stylebox_override("focus", host._panel_style(Color(1, 1, 1, 0.10), 8, Color(0.4, 0.62, 1.0, 0.7)))
	host._set_row(body, "动作间隔（秒）", host.mcp_interval_edit)
	var mhint := Label.new()
	mhint.text = "控制屏幕时按 Ctrl+Alt+Shift+Backspace 可随时退出接管"
	mhint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mhint.add_theme_font_override("font", host.ui_font)
	mhint.add_theme_font_size_override("font_size", 13)
	mhint.add_theme_color_override("font_color", Color(0.50, 0.62, 0.78))
	body.add_child(mhint)
	host.mcp_status_lab = Label.new()
	host.mcp_status_lab.name = "mcp_status"
	host.mcp_status_lab.text = "总开关：开 · 未启动 · 端口 19817"
	host.mcp_status_lab.add_theme_font_override("font", host.ui_font)
	host.mcp_status_lab.add_theme_font_size_override("font_size", 14)
	host.mcp_status_lab.add_theme_color_override("font_color", Color(0.52, 0.66, 0.84))
	host.mcp_status_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(host.mcp_status_lab)
	var mstat := HBoxContainer.new()
	mstat.add_theme_constant_override("separation", 8)
	host.mcp_win_lab = Label.new()
	host.mcp_win_lab.text = "Windows-MCP：已启用"
	host.mcp_pond_lab = Label.new()
	host.mcp_pond_lab.text = "Pond：已启用"
	host.mcp_web_lab = Label.new()
	host.mcp_web_lab.text = "网页读取：已启用"
	for lab in [host.mcp_win_lab, host.mcp_pond_lab, host.mcp_web_lab]:
		(lab as Label).add_theme_font_override("font", host.ui_font)
		(lab as Label).add_theme_font_size_override("font_size", 14)
		(lab as Label).add_theme_color_override("font_color", Color(0.48, 0.58, 0.72))
		(lab as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mstat.add_child(lab)
	body.add_child(mstat)
	host.mcp_port_edit = LineEdit.new()
	host.mcp_port_edit.name = "set_mcp_port"
	host.mcp_port_edit.text = str(host.mcp_port)
	host.mcp_port_edit.placeholder_text = "桥接端口（默认 19817）"
	host.mcp_port_edit.custom_minimum_size = Vector2(0, 44)
	host.mcp_port_edit.add_theme_font_override("font", host.ui_font)
	host.mcp_port_edit.add_theme_font_size_override("font_size", 18)
	host.mcp_port_edit.add_theme_stylebox_override("normal", host._panel_style(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.10)))
	host.mcp_port_edit.add_theme_stylebox_override("focus", host._panel_style(Color(1, 1, 1, 0.10), 8, Color(0.4, 0.62, 1.0, 0.7)))
	host._set_row(body, "桥接端口", host.mcp_port_edit)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	var btest = host._mini("测试连接", func(): host._mcp_test_settings(), 44)
	btest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(btest)
	var bsave = host._mini("保存 MCP 设置", func(): host._save_mcp_settings(), 44)
	bsave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(bsave)
	body.add_child(mrow)

	# 左栏补齐桌面歌词 / 权限 / 窗口，避免右栏特别长、左栏下方一大片空白。
	body = left

	# ── 桌面歌词
	host._grp(body, "桌面歌词")
	var bly = host._mini("桌面歌词：开", func(): host._toggle_lyrics())
	bly.name = "tg_lyric"
	host._set_row(body, "歌词", bly)
	var bth = host._mini("歌词穿透：关", func():
		host.lyric_through = not host.lyric_through
		host._apply_lyric_through()
		host._sync_settings()
		host._save_cfg())
	bth.name = "tg_lthru"
	host._set_row(body, "穿透", bth)
	var lzr := HBoxContainer.new()
	lzr.add_theme_constant_override("separation", 6)
	for item in [["s", "小"], ["m", "中"], ["l", "大"]]:
		var lk: String = item[0]
		var lb = host._mini(str(item[1]), func(): host._set_lyric_preset(lk), 44)
		lb.name = "lyr_size_" + lk
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lzr.add_child(lb)
	host._set_row(body, "歌词大小", lzr)
	var bll = host._mini("锁定歌词：关", func(): host._toggle_lyric_lock())
	bll.name = "tg_llock"
	host._set_row(body, "锁定", bll)

	# ── 权限
	host._grp(body, "权限")
	var bperm = host._mini("文件访问：" + host.PERM_NAMES[host.file_perm], func():
		host.file_perm = (host.file_perm + 1) % 3
		host._sync_settings()
		host._save_cfg())
	bperm.name = "tg_perm"
	host._set_row(body, "文件", bperm)

	# ── 窗口与数据
	host._grp(body, "窗口与数据")
	var btop = host._mini("总在最前：开", func(): host._toggle_on_top())
	btop.name = "tg_top"
	host._set_row(body, "置顶", btop)
	var bdata = host._mini("打开数据文件夹", func(): OS.shell_open(host.DATA_DIR))
	host._set_row(body, "数据", bdata)
	var bpos = host._mini("回到屏幕右下角", func(): host._reset_pet_pos())
	host._set_row(body, "位置", bpos)

	# 底部
	var hint := Label.new()
	hint.text = "修改会自动保存"
	hint.add_theme_font_override("font", host.ui_font)
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.48, 0.56, 0.68))
	vb.add_child(hint)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	var bd = host._mini("恢复默认", func(): host._reset_settings(), 48)
	bd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(bd)
	var bo = host._mini("完成", func(): host._toggle_set(false), 48)
	bo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(bo)
	vb.add_child(foot)

	host.set_panel.pivot_offset = Vector2(host.set_win.size) * 0.5
	host._sync_settings()

