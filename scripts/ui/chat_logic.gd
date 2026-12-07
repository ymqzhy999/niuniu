extends RefCounted

const NiuAgentLog = preload("res://scripts/core/agent_log.gd")
const PaperTheme = preload("res://scripts/mobile/paper_theme.gd")

# 从 main.gd 成组搬出（2026-12-06），逐函数包装回主脚本，行为不变。

static func _emoji(host, sym: String, n := 1, col := Color(1, 0.95, 0.6), fsize := 22)-> void:
	if host.ui == null:
		return
	var vp = host.get_viewport().get_visible_rect().size
	for i in n:
		var l = Label.new()
		l.text = sym
		l.add_theme_font_override("font", host.ui_font)
		l.add_theme_font_size_override("font_size", fsize + i * 2)
		l.add_theme_color_override("font_color", col)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.position = Vector2(vp.x * 0.5 + randf_range(-58, 58), vp.y * 0.22 + randf_range(-8, 8))
		host.ui.add_child(l)
		var tw = host.create_tween()
		tw.set_parallel(true)
		tw.tween_property(l, "position:y", l.position.y - randf_range(52, 96), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "position:x", l.position.x + randf_range(-26, 26), 1.1)
		tw.tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.3)
		tw.chain().tween_callback(l.queue_free)


static func _front_chat_id(host)-> int:
	if host.chat_win != null and host.chat_win.visible and DisplayServer.window_is_focused(host.chat_win.get_window_id()):
		return host.chat_win.get_window_id()
	return 0


static func _draw_bubble(host, text: String, _duration: float = 0.0)-> void:
	if host.bubble == null:
		return
	if host.state == host.S.IDLE:
		host.talk_until = host.t + 2.0
	host.bubble_label.text = text
	host.bubble.visible = true
	host.bubble.reset_size()
	var vp = host.get_viewport().get_visible_rect().size
	host.bubble.position = Vector2((vp.x - host.bubble.size.x) * 0.5, 12.0)
	if host.bubble_tween and host.bubble_tween.is_valid():
		host.bubble_tween.kill()
	host.bubble.modulate.a = 0.0
	host.bubble_tween = host.create_tween()
	host.bubble_tween.tween_property(host.bubble, "modulate:a", 1.0, 0.15)
	host.bubble_tween.tween_interval(1.8)
	host.bubble_tween.tween_property(host.bubble, "modulate:a", 0.0, 0.5)
	host.bubble_tween.tween_callback(func(): host.bubble.visible = false)


static func _show_bubble_later(host, text: String, sec: float)-> void:
	await host.get_tree().create_timer(sec).timeout
	if not host.chat_open and host.state != host.S.SLEEP:
		host._show_bubble(text)


static func _save_ai_from_settings(host, notify := false)-> void:
	var kk = host.set_panel.find_child("set_key", true, false) as LineEdit
	var mm = host.set_panel.find_child("set_model", true, false) as LineEdit
	var ak = host.set_panel.find_child("set_agnes_key", true, false) as LineEdit
	var at = host.set_panel.find_child("set_agnes_text", true, false) as LineEdit
	var agi = host.set_panel.find_child("set_agnes_image", true, false) as LineEdit
	if kk:
		host.api_key = kk.text.strip_edges()
	if mm:
		host.api_model = mm.text.strip_edges() if mm.text.strip_edges() != "" else "deepseek-flash"
	if ak:
		host.agnes_key = ak.text.strip_edges()
	if at:
		host.agnes_text_model = at.text.strip_edges() if at.text.strip_edges() != "" else "agnes-3.0-flash"
	if agi:
		host.agnes_image_model = agi.text.strip_edges() if agi.text.strip_edges() != "" else "agnes-image-2.5-flash"
	host._save_cfg()
	if notify:
		host._show_bubble("记住啦～" if host._has_text_key() else "还没有密钥哦")
		host._play_sfx("pop", 1.1)


static func _bubble_style(host, is_user: bool)-> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	if host.mobile_mode:
		# v4 折纸聊天：用户是陶土色纸片，牛牛是奶油纸片；不用玻璃和青绿。
		var bg := PaperTheme.ACCENT if is_user else Color("#FFFBF2")
		sb.bg_color = bg
		sb.set_corner_radius_all(14)
		sb.corner_detail = 5
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		sb.set_border_width_all(1)
		sb.border_color = Color("#B56B45") if is_user else Color("#E4D9C4")
		sb.shadow_size = 4
		sb.shadow_color = Color(0.26, 0.21, 0.14, 0.10)
		sb.shadow_offset = Vector2(0, 2)
		sb.anti_aliasing = true
		return sb
	var sk = host._skin()
	var bg: Color = sk["user"] if is_user else sk["bot"]
	var radius = 30
	if host.chat_skin == "journal":
		radius = 22
	elif host.chat_skin == "cloud":
		radius = 36
	# 聊天气泡用纯色实心，不再叠白边、投影和毛玻璃高光。
	bg.a = 1.0
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	sb.set_border_width_all(0)
	sb.shadow_size = 0
	sb.shadow_color = Color(0, 0, 0, 0)
	sb.shadow_offset = Vector2.ZERO
	sb.anti_aliasing = true
	return sb


static func _chat_ts_text(host, ts: float)-> String:
	if ts <= 0.0:
		return ""
	var bias = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d = Time.get_datetime_dict_from_unix_time(int(ts) + bias)
	return "%02d:%02d" % [d["hour"], d["minute"]]


static func _chat_day_text(host, ts: float)-> String:
	if ts <= 0.0:
		return "更早"
	var bias = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d = Time.get_datetime_dict_from_unix_time(int(ts) + bias)
	return "%d年%d月%d日" % [d["year"], d["month"], d["day"]]


static func _chat_font_get(host)-> Font:
	if host.chat_font != null:
		return host.chat_font
	var ff = FontFile.new()
	if ff.load_dynamic_font("res://ZCOOLKuaiLe-Regular.ttf") == OK:
		host.chat_font = ff
	else:
		host.chat_font = host.ui_font
	return host.chat_font


static func _chat_avatar_big(host)-> Control:
	var box = Control.new()
	box.custom_minimum_size = Vector2(112, 112)
	var wr = TextureRect.new()
	wr.texture = host._tex_from_png("res://ui_wreath.png")
	wr.position = Vector2(-6, -8)
	wr.size = Vector2(124, 124)
	wr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	wr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(wr)
	var ring = PanelContainer.new()
	ring.position = Vector2(8, 4)
	ring.size = Vector2(96, 96)
	var rs = StyleBoxFlat.new()
	rs.bg_color = Color("ffffff")
	rs.set_corner_radius_all(48)
	rs.set_border_width_all(3)
	rs.border_color = Color("ffc7d8")
	rs.shadow_color = Color(0.9, 0.5, 0.6, 0.22)
	rs.shadow_size = 8
	rs.shadow_offset = Vector2(0, 4)
	ring.add_theme_stylebox_override("panel", rs)
	ring.add_child(host._cow_head(84))
	box.add_child(ring)
	return box


static func _bubble_avatar(host, is_user: bool)-> Control:
	var ring = PanelContainer.new()
	var rs = StyleBoxFlat.new()
	if host.mobile_mode:
		ring.custom_minimum_size = Vector2(34, 34)
		ring.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		rs.bg_color = Color("#FFFDF9")
		rs.set_corner_radius_all(17)
		rs.set_border_width_all(1)
		rs.border_color = Color("#E5E0D6")
		ring.add_theme_stylebox_override("panel", rs)
		if is_user:
			var l = Label.new()
			l.text = "我"
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 11)
			l.add_theme_color_override("font_color", PaperTheme.ACCENT)
			ring.add_child(l)
		else:
			ring.add_child(host._cow_head(30))
		return ring
	ring.custom_minimum_size = Vector2(42, 42)
	ring.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	rs.bg_color = Color("ffffff")
	rs.set_corner_radius_all(21)
	rs.set_border_width_all(2)
	rs.border_color = host._skin()["border"]
	ring.add_theme_stylebox_override("panel", rs)
	if is_user:
		var l = Label.new()
		l.text = "🐰"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 22)
		ring.add_child(l)
	else:
		ring.add_child(host._cow_head(36))
	return ring


static func _add_bubble(host, role: String, text: String, ts := 0.0, image_path := "", thumb_path := "", kind := "")-> void:
	if host.chat_box == null:
		return
	var fnt = host._chat_font_get()
	var is_user = role == "user"
	var pic_path = thumb_path if (thumb_path != "" and FileAccess.file_exists(thumb_path)) else image_path
	var img: Image = null
	if pic_path != "" and FileAccess.file_exists(pic_path):
		img = Image.load_from_file(pic_path)
		if img != null and img.is_empty():
			img = null
	var has_pic = img != null
	if text.strip_edges() == "" and not has_pic:
		return
	var is_sticker := has_pic and kind == "sticker"
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 7 if host.mobile_mode else 12)
	var av = host._bubble_avatar(is_user)
	var p = PanelContainer.new()
	if is_sticker:
		# 表情包不套聊天气泡：去掉底色、边框、圆角和投影，只留贴图本身。
		p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	else:
		p.add_theme_stylebox_override("panel", host._bubble_style(is_user))
		if host.mobile_mode and host.mobile_ui != null and host.mobile_ui.has_method("_add_fold"):
			host.mobile_ui._add_fold(p)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 2 if is_sticker else 4)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(body)
	var pic_w = 0.0
	if has_pic:
		var tex = ImageTexture.create_from_image(img)
		var tr = TextureRect.new()
		tr.texture = tex
		var max_side = 140.0 if kind == "sticker" else (240.0 if host.mobile_mode else 320.0)
		var iw = float(maxi(1, img.get_width()))
		var ih = float(maxi(1, img.get_height()))
		var sc = minf(1.0, minf(max_side / iw, max_side / ih))
		var show_w = maxf(48.0, round(iw * sc))
		var show_h = maxf(48.0, round(ih * sc))
		pic_w = show_w
		tr.custom_minimum_size = Vector2(show_w, show_h)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_STOP
		tr.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tr.tooltip_text = "点击查看大图"
		tr.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and image_path != "":
				if host.mobile_mode and host.mobile_ui != null and host.mobile_ui.has_method("_show_image_preview"):
					host.mobile_ui._show_image_preview(image_path)
				else:
					OS.shell_open(image_path)
		)
		body.add_child(tr)
	var lab: Label = null
	if text.strip_edges() != "":
		var sk = host._skin()
		lab = Label.new()
		lab.text = text
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var fs := 17 if host.mobile_mode else 24
		if is_sticker:
			fs = 12 if host.mobile_mode else 16
		lab.add_theme_font_override("font", fnt)
		lab.add_theme_font_size_override("font_size", fs)
		if is_sticker:
			lab.add_theme_color_override("font_color", Color("#6F6252"))
		elif host.mobile_mode:
			lab.add_theme_color_override("font_color", Color("#FFF7E9") if is_user else Color("#3A332A"))
		else:
			lab.add_theme_color_override("font_color", sk["text"])
		lab.add_theme_constant_override("line_spacing", 6 if host.mobile_mode else 8)
		var card_w = host.chat_card.size.x if host.chat_card != null and host.chat_card.size.x > 120 else (host.chat_win.size.x if host.chat_win else 920.0)
		var maxw = int(maxf(420.0, card_w * 0.82))
		if host.mobile_mode:
			# 手机竖屏聊天：气泡 + 头像 + 边距必须塞进 540 宽的卡片，
			# 不能照搬桌面 920 宽窗口的 420px 气泡。
			maxw = clampi(int(card_w * 0.74), 240, 372)
		var tw = int(fnt.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) + 34
		lab.custom_minimum_size.x = clampi(tw, 72, maxw)
		if has_pic and pic_w > 0.0:
			lab.custom_minimum_size.x = maxf(lab.custom_minimum_size.x, minf(pic_w, float(maxw)))
		body.add_child(lab)
	if ts > 0.0:
		var sk2 = host._skin()
		var tlab = Label.new()
		tlab.text = host._chat_ts_text(ts)
		tlab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_user else HORIZONTAL_ALIGNMENT_LEFT
		tlab.add_theme_font_override("font", fnt)
		tlab.add_theme_font_size_override("font_size", 10 if host.mobile_mode else 11)
		var tcol: Color
		if is_sticker:
			tcol = Color("#8A7F6E")
		elif host.mobile_mode:
			tcol = Color(1, 1, 1, 0.72) if is_user else Color("#8A7F6E")
		else:
			tcol = sk2["sub"]
			tcol.a = 0.82
		tlab.add_theme_color_override("font_color", tcol)
		tlab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(tlab)
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if is_user:
		row.add_child(spacer)
		row.add_child(p)
		row.add_child(av)
	else:
		row.add_child(av)
		row.add_child(p)
		row.add_child(spacer)
	host.chat_box.add_child(row)
	if not host.chat_loading:
		row.modulate.a = 0.0
		var tw2 = host.create_tween()
		tw2.tween_property(row, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE)
	p.set_meta("role", role)
	if lab != null:
		p.set_meta("label", lab)
	if kind != "":
		p.set_meta("kind", kind)


static func _recolor_bubbles(host)-> void:
	if host.chat_box == null:
		return
	var sk = host._skin()
	for row in host.chat_box.get_children():
		if not (row is HBoxContainer):
			continue
		for c in row.get_children():
			if not (c is PanelContainer) or not c.has_meta("role"):
				continue
			var p = c as PanelContainer
			var role = str(p.get_meta("role"))
			var is_user = role == "user"
			if str(p.get_meta("kind", "")) == "sticker":
				# 表情气泡是裸贴图，换肤不能把它又刷回纸片底色。
				p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
				continue
			p.add_theme_stylebox_override("panel", host._bubble_style(is_user))
			var lab = p.get_meta("label")
			if lab is Label:
				(lab as Label).add_theme_color_override("font_color", sk["text"])


static func _chat_scroll_bottom(host)-> void:
	if host.chat_scroll == null:
		return
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	if host.chat_box and host.chat_box.get_child_count() > 0:
		var last = host.chat_box.get_child(host.chat_box.get_child_count() - 1) as Control
		if last:
			host.chat_scroll.ensure_control_visible(last)
	host.chat_scroll.scroll_vertical = 1000000


static func _chat_drag_input(host, ev: InputEvent)-> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			host.chat_drag_on = true
			host.chat_drag_off = DisplayServer.mouse_get_position() - host.chat_win.position
		else:
			host.chat_drag_on = false


static func _tick_chat_drag(host)-> void:
	if host.chat_win == null or not host.chat_win.visible:
		host.chat_drag_on = false
		host.chat_mouse_prev = false
		return
	var pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var mp = DisplayServer.mouse_get_position()
	if not host.chat_drag_on:
		if pressed and not host.chat_mouse_prev and host.chat_header:
			var hr = host.chat_header.get_global_rect()
			var wr = Rect2i(host.chat_win.position + Vector2i(hr.position), Vector2i(hr.size))
			wr.size.y = 44
			if wr.has_point(mp):
				host.chat_drag_on = true
				host.chat_drag_off = mp - host.chat_win.position
	elif not pressed:
		host.chat_drag_on = false
	else:
		var usr = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		var want = mp - host.chat_drag_off
		var wsize = host.chat_win.size
		var nx = clampi(want.x, usr.position.x + 12, usr.end.x - wsize.x - 12)
		var ny = clampi(want.y, usr.position.y + 12, usr.end.y - wsize.y - 64)
		host.chat_win.position = Vector2i(nx, ny)
	host.chat_mouse_prev = pressed


static func _chat_resize_input(host, ev: InputEvent)-> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
		host.chat_resizing = true
		host.chat_resize_start = DisplayServer.mouse_get_position()
		host.chat_resize_size = host.chat_win.size
		host.chat_resize_grip.accept_event()


static func _tick_chat_resize(host)-> void:
	if not host.chat_resizing:
		return
	if host.chat_win == null or not host.chat_win.visible:
		host.chat_resizing = false
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		host.chat_resizing = false
		if host.chat_open and host.chat_box:
			host._chat_scroll_bottom.call_deferred()
		return
	var d = DisplayServer.mouse_get_position() - host.chat_resize_start
	var usable = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var max_w = maxi(800, usable.size.x - 24)
	var max_h = maxi(900, usable.size.y - 80)
	var nw = clampi(host.chat_resize_size.x + d.x, 800, max_w)
	var nh = clampi(host.chat_resize_size.y + d.y, 900, max_h)
	host.chat_win.size = Vector2i(nw, nh)


static func _set_chat_cursors(host, n: Node)-> void:
	if n == null:
		return
	for c in n.get_children():
		if c is Button:
			(c as Button).mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			host._wire_cursor(c as Control, DisplayServer.CURSOR_POINTING_HAND)
		elif c is LineEdit:
			(c as LineEdit).mouse_default_cursor_shape = Control.CURSOR_IBEAM
			host._wire_cursor(c as Control, DisplayServer.CURSOR_IBEAM)
		host._set_chat_cursors(c)


static func _set_chat_skin(host, n: String)-> void:
	if not host.CHAT_SKINS.has(n):
		n = "candy"
	host.chat_skin = n
	host.chat_theme_t = host._skin_t_from_name(n)
	host._apply_chat_skin()
	host._apply_pet_theme()
	host._apply_settings_skin()
	host._save_cfg()
	host._sync_settings()
	host._chat_status("主题：" + str(host._skin()["label"]))


static func _cycle_chat_skin(host)-> void:
	var i = host.CHAT_SKINS.find(host.chat_skin)
	var nxt: String = host.CHAT_SKINS[(i + 1) % host.CHAT_SKINS.size()]
	host._set_chat_skin(nxt)


static func _chat_log_path(host) -> String:
	return host.WORK_JSONL if host.chat_mode == "work" else host.CHAT_JSONL


static func _chat_read_all(host)-> Array:
	var out: Array = []
	var raw: Array = []
	if host.chat_mode == "work":
		# 合并模式：老聊天记录和老干活记录一起显示；新消息统一写到 work_log。
		raw.append_array(ChatStorage.load_all(host.CHAT_JSONL))
		raw.append_array(ChatStorage.load_all(host.WORK_JSONL))
		raw.sort_custom(func(a, b): return float(a.get("ts", 0.0)) < float(b.get("ts", 0.0)))
	else:
		raw = ChatStorage.load_all(host._chat_log_path())
	for d in raw:
		if not (d is Dictionary) or not (d.has("text") or d.has("image")):
			continue
		var tx = str(d.get("text", ""))
		# 老记录里偷看写成了"（我刚偷瞄了一眼…小声说：…）"，显示时剥掉壳
		if tx.contains("我刚偷瞄") and tx.contains("小声说："):
			tx = tx.get_slice("小声说：", 1).trim_suffix("）")
		var rec = {"ts": float(d.get("ts", 0.0)), "role": str(d.get("role", "assistant")), "text": tx}
		for k in ["image", "thumb", "kind"]:
			if d.has(k) and str(d[k]) != "":
				rec[k] = str(d[k])
		out.append(rec)
	if not out.is_empty():
		return out
	# 老格式迁移只迁聊天模式；干活记录从 work_log.jsonl 单独开始。
	if host.chat_mode == "chat" and FileAccess.file_exists(host.CHAT_PATH):
		var of = FileAccess.open(host.CHAT_PATH, FileAccess.READ)
		if of:
			var data = JSON.parse_string(of.get_as_text())
			of.close()
			if data is Array:
				for m in data:
					if not (m is Dictionary):
						continue
					var txt = str(m.get("content", ""))
					txt = txt.trim_prefix("（我刚偷瞄了主人的屏幕，小声说：").trim_suffix("）")
					if txt.strip_edges() == "":
						continue
					var role = "user" if str(m.get("role", "")) == "user" else "assistant"
					out.append({"ts": 0.0, "role": role, "text": txt})
	return out


static func _hist_scroll_bottom(host)-> void:
	if host.chat_hist_scroll == null:
		return
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	host.chat_hist_scroll.scroll_vertical = 1_000_000


static func _open_history(host)-> void:
	if host.chat_drawer == null:
		return
	if not host.chat_dirty:
		host.chat_hist_all = host._chat_read_all()
	host.chat_hist_page = 0
	host.chat_hist_filter = ""
	if host.chat_hist_search:
		host.chat_hist_search.text = ""
	host._render_history()
	host._render_mem()
	host._refresh_chat_save_ui()
	host.chat_dim.visible = true
	host.chat_drawer.visible = true


static func _delete_chat_item(host, idx: int)-> void:
	if idx < 0 or idx >= host.chat_hist_all.size():
		return
	host.chat_hist_all.remove_at(idx)
	host.chat_dirty = true
	host.chat_rewrite_needed = true
	host._rebuild_chat_from_history()
	host._render_history()
	host._refresh_chat_save_ui()
	host._chat_status("已删除，点「保存记录」才会真正写入")


static func _rebuild_chat_from_history(host)-> void:
	if host.chat_box == null:
		return
	for c in host.chat_box.get_children():
		host.chat_box.remove_child(c)
		c.queue_free()
	host.chat_items.clear()
	host.chat_last_ts = 0.0
	var start = 0
	for i in range(start, host.chat_hist_all.size()):
		var it: Dictionary = host.chat_hist_all[i]
		host.chat_items.append(it)
		host._add_bubble(str(it.get("role", "assistant")), str(it.get("text", "")), float(it.get("ts", 0.0)), str(it.get("image", "")), str(it.get("thumb", "")), str(it.get("kind", "")))
	host._chat_scroll_bottom.call_deferred()


static func _close_history(host)-> void:
	if host.chat_dim:
		host.chat_dim.visible = false
	if host.chat_drawer:
		host.chat_drawer.visible = false


static func _fill_chat_input(host, t: String)-> void:
	if host.chat_input == null:
		return
	host.chat_input.text = t
	host.chat_input.grab_focus()
	host.chat_input.caret_column = t.length()


static func _append_chat(host, who: String, text: String, _col: Color, image_path := "", thumb_path := "", kind := "")-> void:
	# 工具/系统消息绝不能原样贴成聊天气泡；用户已经吐槽过 <System> 气泡了。
	var st := text.strip_edges()
	if who == "牛牛" and (st.begins_with("<System") or st.contains("工具调用无返回内容") \
			or st.begins_with("<｜｜") or st.contains("<｜｜DSML") or st.contains(" invoke name=") \
			or (st.begins_with("{") and (st.contains("\"action\"") or st.contains("\"args\"")))):
		text = "我这边工具调用格式卡住了，正在换一种方式重试，不是不管。"
	var role = "user" if who == "你" else "assistant"
	var ts = Time.get_unix_time_from_system()
	var it = {"ts": ts, "role": role, "text": text}
	if image_path != "":
		it["image"] = image_path
	if thumb_path != "":
		it["thumb"] = thumb_path
	if kind != "":
		it["kind"] = kind
	host.chat_items.append(it)
	host.chat_hist_all.append(it)
	EventBus.chat_message_added.emit(role, text)
	host.chat_dirty = true
	host._refresh_chat_save_ui()
	host._add_bubble(role, text, ts, image_path, thumb_path, kind)
	host._chat_scroll_bottom.call_deferred()
	host._autosave_chat()


static func _save_chat_now(host)-> void:
	host._write_chat_all()
	host.chat_dirty = false
	host.chat_rewrite_needed = false
	host._refresh_chat_save_ui()
	host._chat_status("聊天记录已保存到 " + host.DATA_DIR)


static func _autosave_chat(host)-> void:
	if host.chat_loading or host.chat_hist_all.is_empty():
		return
	if host.chat_rewrite_needed:
		ChatStorage.rewrite_all(host.chat_hist_all, host._chat_log_path())
		host.chat_rewrite_needed = false
	else:
		var last: Dictionary = host.chat_hist_all.back()
		ChatStorage.append_message(last, host._chat_log_path())
	host.chat_dirty = false
	host._refresh_chat_save_ui()


static func _refresh_chat_save_ui(host)-> void:
	if host.chat_save_btn:
		host.chat_save_btn.text = host._t("保存记录", "Save") + (" ●" if host.chat_dirty else "")
	if host.chat_hist_title:
		var title: String = host._t("干活记录", "Work history") if host.chat_mode == "work" else host._t("聊天记录", "Chat history")
		host.chat_hist_title.text = title + (host._t(" · 未保存", " · unsaved") if host.chat_dirty else host._t(" · 自动保存", " · autosaved"))


static func _is_fake_tool_text(tx: String) -> bool:
	var t = tx.strip_edges()
	return t.begins_with("【windows") or t.begins_with("【pond") or t.begins_with("【代码输出】") \
		or t.begins_with("<System") or t.begins_with("<system") \
		or t.begins_with("<｜｜") or t.contains("<｜｜DSML") or t.contains(" invoke name=") \
		or t.contains("工具调用无返回内容") \
		or t.begins_with("Screenshot Saved") or t.begins_with("Screenshot saved") \
		or (t.begins_with("{") and (t.contains("\"action\"") or t.contains("\"args\"")))


static func _load_chat_log(host)-> void:
	if host.chat_box == null or host.chat_box.get_child_count() > 0:
		return
	var all = host._chat_read_all()
	if all.is_empty():
		return
	# 历史里可能残留旧版贴出的 <System> 工具文本；载入时清掉，别让它继续污染上下文。
	for i in range(all.size()):
		var h0: Dictionary = all[i]
		var tx0 = str(h0.get("text", ""))
		if str(h0.get("role", "")) == "assistant" and _is_fake_tool_text(tx0):
			h0["text"] = "（上一轮工具调用没有返回，已经重试）"
	host.chat_hist_all = all
	# 把最近几条历史也灌进 API 上下文，不然重启后牛牛只看见聊天记录、却完全不记得聊过什么。
	if host.msgs.is_empty():
		var ctx_start = maxi(0, all.size() - 12)
		for i in range(ctx_start, all.size()):
			var h: Dictionary = all[i]
			var rr = "user" if str(h.get("role", "")) == "user" else "assistant"
			var tx = str(h.get("text", "")).strip_edges()
			if tx != "" and not (rr == "assistant" and _is_fake_tool_text(tx)):
				host.msgs.append({"role": rr, "content": tx})
	var start = 0
	host.chat_loading = true
	host.chat_items.clear()
	host.chat_last_ts = 0.0
	for i in range(start, all.size()):
		var it: Dictionary = all[i]
		host.chat_items.append(it)
		host._add_bubble(str(it.get("role", "assistant")), str(it.get("text", "")), float(it.get("ts", 0.0)), str(it.get("image", "")), str(it.get("thumb", "")), str(it.get("kind", "")))
	host.chat_loading = false
	host._chat_scroll_bottom.call_deferred()
	print("[聊天] 载入历史 ", all.size(), " 条")


static func _set_chat_pic(host, img: Image)-> void:
	if img == null or img.is_empty():
		host._chat_status("这张图读不出来")
		return
	if img.is_compressed():
		img.decompress()
	var w = img.get_width()
	var h = img.get_height()
	var mx = maxi(w, h)
	if mx > 1024:
		var k = 1024.0 / float(mx)
		img.resize(maxi(1, int(float(w) * k)), maxi(1, int(float(h) * k)), Image.INTERPOLATE_BILINEAR)
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	var buf = img.save_jpg_to_buffer(0.86)
	if buf.size() == 0:
		host._chat_status("这张图转不了，换一张试试")
		return
	host.chat_pic_b64 = Marshalls.raw_to_base64(buf)
	host.chat_pic_mime = "image/jpeg"
	host.chat_pic_kind = "image"
	if host.chat_pic_tex:
		host.chat_pic_tex.texture = ImageTexture.create_from_image(img)
	if host.chat_pic_row:
		host.chat_pic_row.visible = true
	host._chat_status("图已选好（%.0f KB），发送时一起给牛牛看" % (float(buf.size()) / 1024.0))


static func _clear_chat_pic(host)-> void:
	host.chat_pic_b64 = ""
	host.chat_pic_mime = "image/jpeg"
	host.chat_pic_path = ""
	host.chat_pic_kind = "image"
	if host.chat_pic_row:
		host.chat_pic_row.visible = false
	if host.chat_pic_tex:
		host.chat_pic_tex.texture = null


static func _pick_chat_image(host)-> void:
	if host.chat_file_dlg == null:
		host._chat_status("文件对话框还没准备好")
		return
	host.chat_file_dlg.popup_centered_ratio(0.62)


static func _paste_chat_image(host)-> void:
	if not DisplayServer.clipboard_has_image():
		host._chat_status("剪贴板里没有图片，先截个图再 Ctrl+V")
		return
	host._set_chat_pic(DisplayServer.clipboard_get_image())


static func _place_music_near_chat(host, win_size: Vector2i)-> Vector2i:
	var anchor = Vector2i.ZERO
	if host.chat_win:
		if not host.chat_win_placed:
			host.chat_win.position = host._place_window_away_from_pet(host.chat_win.size, 90)
			host.chat_win_placed = true
		anchor = host.chat_win.position
	else:
		anchor = host._place_window_away_from_pet(win_size, 90)
	var usr = DisplayServer.screen_get_usable_rect()
	var max_x = maxi(usr.position.x + 16, usr.end.x - win_size.x - 16)
	var max_y = maxi(usr.position.y + 16, usr.end.y - win_size.y - 16)
	anchor.x = clampi(anchor.x, usr.position.x + 16, max_x)
	anchor.y = clampi(anchor.y, usr.position.y + 16, max_y)
	var pet = Rect2(Vector2(DisplayServer.window_get_position()), Vector2(DisplayServer.window_get_size()))
	var r = Rect2(Vector2(anchor), Vector2(win_size))
	if r.intersects(pet.grow(8.0)):
		# 聊天窗的位置在极小屏幕上可能塞不下更宽的音乐窗，退回到自动避让。
		return host._place_window_away_from_pet(win_size, 40)
	return anchor


static func _set_chat_mode(host, mode: String)-> void:
	# 聊天/干活已经合并，不再切两套上下文、两套记录。
	host.chat_mode = "work"
	_sync_chat_mode_ui(host)


static func _sync_chat_mode_ui(host)-> void:
	# 合并模式：界面不再出现「聊 / 干」切换，聊天和干活是一个入口。
	# 底部聊天仍用 work 工具协议，但系统会把它当作同一条对话处理。
	if host.chat_mode_btn:
		host.chat_mode_btn.visible = false
		host.chat_mode_btn.tooltip_text = ""
	if host.chat_sub_lab:
		host.chat_sub_lab.text = host._t("在线 · 聊天 / 干活一体", "Online")
	if host.chat_tagline:
		host.chat_tagline.text = host._t("聊天、干活，都交给我 ♡", "Chat or task, I'm here ♡")
	if host.chat_win:
		host.chat_win.title = "牛牛的小屋"
	if host.chat_input:
		host.chat_input.placeholder_text = host._t("和牛牛说话，或把活交给我…", "Say something or give me a task…")
	if host.chat_hist_title:
		host.chat_hist_title.text = host._t("聊天 / 干活记录", "Chat & work history")


static func _toggle_chat_mode(host)-> void:
	# 合并后不再允许切换；按旧按钮也只是提示一句。
	host._chat_status("聊天和干活已经合并成一个窗口了")


static func _open_chat(host, mode := "chat")-> void:
	# 手机端只允许走 Paper UI 的聊天页；旧桌面 chat_win 在 Android 上会变成
	# 一整块深色窗口，只剩顶部一个 X，既没有软键盘也不该出现。
	if host.mobile_mode and host.mobile_ui != null:
		host.mobile_ui.open_page("chat")
		if host.chat_input:
			host.chat_input.grab_focus()
		return
	_set_chat_mode(host, mode)
	if host.chat_mini_win:
		host.chat_mini_win.visible = false
	if host.chat_restore_btn:
		host.chat_restore_btn.visible = false
	host.chat_wanted_open = true
	host.chat_open = true
	host.state = host.S.IDLE
	host.turn_target = 0.0
	host.idle_clock = 0.0
	# 音乐面板/播放条是另一个置顶窗；聊天打开前先把它们让开，
	# 否则聊天窗会被音乐窗或牛牛本体的置顶压住，只剩一个“聊点什么？”气泡。
	if host.music_panel_open:
		host._close_music_panel()
	if host.music_bar != null:
		host.music_bar.visible = false
	if host.chat_win:
		var pet = Rect2(Vector2(DisplayServer.window_get_position()), Vector2(DisplayServer.window_get_size()))
		var cur = Rect2(Vector2(host.chat_win.position), Vector2(host.chat_win.size))
		if not host.chat_win_placed or cur.intersects(pet.grow(12.0)):
			host.chat_win.position = host._place_window_away_from_pet(host.chat_win.size, 90)
			host.chat_win_placed = true
		# 聊天窗是普通窗口，牛牛本体默认置顶；打开时先让自己到前台，并临时置顶，
		# 关闭时在 _close_chat 里恢复 false，避免它被宠物/终端盖住。
		host.chat_win.always_on_top = true
		host.chat_win.mode = Window.MODE_WINDOWED
		host.chat_win.visible = true
		host.chat_win.grab_focus()
		host._park_pet_for_panel(Rect2(Vector2(host.chat_win.position), Vector2(host.chat_win.size)))
		print("[聊天] 窗口 ", host.chat_win.size, " @ ", host.chat_win.position)
	if host.chat_box && host.chat_box.get_child_count() == 0:
		host._load_chat_log()
	if host.chat_box && host.chat_box.get_child_count() == 0:
		host._chat_status("第一次用：点右上「⋯」进设置填 DeepSeek 文本 Key")
	if not host._has_text_key():
		host._chat_status("还没填 Key，点右上「⋯」进设置填一下再聊")
	host.chat_send.disabled = false
	host.chat_input.grab_focus()
	host.chat_input.grab_focus.call_deferred()
	host._show_bubble("聊点什么？")
	host._place_chat_fade.call_deferred()
	host._chat_open_pop.call_deferred()


static func _chat_open_pop(host)-> void:
	if host.chat_card == null or not host.chat_open:
		return
	host.chat_card.pivot_offset = host.chat_card.size * 0.5
	host.chat_card.modulate.a = 0.0
	host.chat_card.scale = Vector2(0.965, 0.965)
	var tw = host.create_tween()
	tw.set_parallel(true)
	tw.tween_property(host.chat_card, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(host.chat_card, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _close_chat(host)-> void:
	host.chat_wanted_open = false
	host.chat_open = false
	host.chat_resizing = false
	if host.chat_win:
		host.chat_win.always_on_top = false
		host.chat_win.visible = false
	if host.chat_mini_win:
		host.chat_mini_win.visible = false
	if host.chat_restore_btn:
		host.chat_restore_btn.visible = false
	if host.chat_card:
		host.chat_card.modulate.a = 1.0
		host.chat_card.scale = Vector2.ONE
	host._save_cfg()


static func _restore_chat_from_mini(host)-> void:
	if host.chat_mini_win:
		host.chat_mini_win.visible = false
	if host.chat_restore_btn:
		host.chat_restore_btn.visible = false
	host.chat_wanted_open = true
	host._open_chat(host.chat_mode)
	if host.chat_win:
		host.chat_win.grab_focus()


static func _minimize_chat(host)-> void:
	if not host.chat_open:
		print("[聊天] 最小化被忽略：chat_open=false")
		return
	# 最小化后逻辑上就当聊天已收起，否则点牛牛时 host._input 会一直被 host.chat_open 挡住。
	host.chat_wanted_open = false
	host.chat_open = false
	host.chat_resizing = false
	if host.chat_win:
		host.chat_win.always_on_top = false
		# 不用 MODE_MINIMIZED：borderless 窗口在 Windows 上最小化后既没有任务栏入口，
		# 也容易卡在“窗口存在但无法恢复”的状态。直接隐藏，靠胶囊恢复更可靠。
		host.chat_win.visible = false
	# borderless 窗口在 Windows 上没有任务栏图标，单独留一个胶囊恢复条，
	# 这样“最小化”至少看得见、点得回来，而不是直接消失。
	if host.chat_mini_win:
		var ur := DisplayServer.screen_get_usable_rect()
		host.chat_mini_win.position = Vector2i(ur.position.x + ur.size.x - 410, ur.position.y + ur.size.y - 96)
		host.chat_mini_win.mode = Window.MODE_WINDOWED
		# 先设置顶再显示；反过来在部分 Windows/多屏缩放下会被后面的应用压住。
		host.chat_mini_win.set_flag(Window.FLAG_ALWAYS_ON_TOP, true)
		host.chat_mini_win.always_on_top = true
		host.chat_mini_win.visible = true
		DisplayServer.window_move_to_foreground(host.chat_mini_win.get_window_id())
		host.chat_mini_win.grab_focus()
		print("[聊天] 最小化胶囊 visible=", host.chat_mini_win.visible, " pos=", host.chat_mini_win.position, " size=", host.chat_mini_win.size)
	if host.chat_restore_btn:
		host.chat_restore_btn.visible = true
	if host.chat_card:
		host.chat_card.modulate.a = 1.0
		host.chat_card.scale = Vector2.ONE
	host._save_cfg()


static func _begin_chat_screenshot(host, text: String)-> void:
	if host.chat_busy or host.chat_shot_busy or not host.chat_open:
		return
	if not host._has_text_key():
		host._append_chat("你", text, Color(0.78, 0.84, 0.96))
		host._append_chat("牛牛", "想让我真看屏幕，得先填 DeepSeek 文本 Key 哦。", Color(0.86, 0.94, 0.9))
		host._chat_status("想让我看屏幕，得先填 API Key 哦")
		return
	host.chat_shot_busy = true
	if host.chat_input:
		host.chat_input.text = ""
	var sc = DisplayServer.window_get_current_screen()
	var was_visible = host.chat_win != null and host.chat_win.visible
	# 先把自己藏一下再抓屏，免得截到的全是聊天窗，看不到你真正在干嘛
	if was_visible:
		host.chat_win.visible = false
		await host.get_tree().create_timer(0.12).timeout
	var img = DisplayServer.screen_get_image(sc)
	if was_visible and host.chat_win:
		host.chat_win.visible = true
		host.chat_win.grab_focus()
	if img == null or img.is_empty() or img.get_width() < 8:
		host.chat_shot_busy = false
		host._append_chat("你", text, Color(0.78, 0.84, 0.96))
		host._append_chat("牛牛", "这次屏幕没抓到，我不敢瞎说看到了啥。", Color(0.86, 0.94, 0.9))
		host._chat_status("截屏失败：系统没给图像")
		return
	if img.get_width() > 1600:
		img.resize(1600, maxi(2, int(img.get_height() * 1600.0 / img.get_width())), Image.INTERPOLATE_BILINEAR)
	var jpg = img.save_jpg_to_buffer(0.78)
	if jpg.is_empty():
		host.chat_shot_busy = false
		host._append_chat("你", text, Color(0.78, 0.84, 0.96))
		host._append_chat("牛牛", "屏幕是抓到了，但转成图片时失败了，我不敢瞎说。", Color(0.86, 0.94, 0.9))
		host._chat_status("截屏转码失败")
		return
	# 留一张原图，方便核对牛牛到底看见了什么
	var dir = host._peek_dir()
	var stamp = Time.get_datetime_string_from_system().replace(":", "-")
	img.save_jpg(dir + "/chat_shot_" + stamp + ".jpg", 0.82)
	host.chat_pic_b64 = Marshalls.raw_to_base64(jpg)
	host.chat_pic_mime = "image/jpeg"
	host.chat_shot_busy = false
	host._send_chat(text, true)


static func _is_browser_close_cmd(text: String)-> bool:
	var t = text.strip_edges()
	if t.length() > 30 or t.contains("\n") or t.contains("，") or t.contains(","):
		return false
	if t.contains("测试") or t.contains("任务") or t.contains("步骤") or t.contains("然后"):
		return false
	if not (t.contains("关") or t.contains("退出")):
		return false
	return t.contains("浏览器") or t.contains("网页") or t.contains("页面") or t.contains("标签") or t.contains("搜索页")


static func _send_chat(host, raw: String, auto_shot := false)-> void:
	if host.chat_busy or not host.chat_open:
		return
	if host.mcp_busy:
		host._chat_status("我还在操作电脑，等这一下做完再聊…")
		return
	var text = raw.strip_edges()
	var has_pic = host.chat_pic_b64 != ""
	var pic_kind := "image"
	if has_pic and str(host.get("chat_pic_kind")) == "sticker":
		pic_kind = "sticker"
	if text == "" and not has_pic:
		return
	if host.chat_input:
		host.chat_input.text = ""
	var show_text: String = text
	if text == "":
		text = "看看这张图，用你的语气跟我说说你看到了啥"
		if pic_kind != "sticker":
			show_text = text
	# 截屏/看屏幕/看我在干嘛：先真的抓屏，再带图问视觉模型
	if not has_pic and not auto_shot and (host._is_screenshot_cmd(text) or host._is_peek_cmd(text)) \
			and not (host._is_screenshot_cmd(text) and (text.contains("保存") or text.contains("桌面技能"))):
		host._begin_chat_screenshot(text)
		return
	var pic_path := str(host.get("chat_pic_path")) if has_pic else ""
	host._append_chat("你", show_text + ("  🖼" if has_pic and show_text != "" else ""), Color(0.78, 0.84, 0.96), pic_path, pic_path, pic_kind if has_pic else "")
	NiuAgentLog.event(host, "chat_send", {"text": text.substr(0, 500), "has_pic": has_pic, "auto_shot": auto_shot})
	# 确定性快路径：“页面没关/关掉搜索页”不先绕模型，直接调用浏览器技能。
	# 否则模型只回一句“关掉了”，用户看到的页面其实还开着。
	if not has_pic and not auto_shot and host.chat_mode == "work" and host.mcp_ready and _is_browser_close_cmd(text):
		NiuAgentLog.event(host, "fastpath_browser_close", {"text": text.substr(0, 200)})
		host._append_chat("牛牛", "好，我直接关，不绕弯。", Color(0.86, 0.94, 0.9))
		host._chat_status("正在关牛牛打开的浏览器窗口…")
		host._browser_do({"op": "close"})
		return
	# 「画：…」走生图，不浪费文本 token
	if not has_pic and not auto_shot and host._is_draw_command(text):
		var dp = host._draw_prompt_of(text)
		if dp == "":
			host._chat_status("在「画：」后面写想画什么")
			host._append_chat("牛牛", "想画什么呀？在输入框写「画：一只小猫」这样就行。", Color(0.86, 0.94, 0.9))
		else:
			host._generate_image(dp)
		return
	# 自然语言全部交给 Agent 选择工具；本地不再按“放/打开”这类关键词抢意图，
	# 否则“放到桌面”“放开一点”都会被误判成点歌。
	if not host._has_text_key():
		host._chat_status("先填 DeepSeek 文本 Key，或点右上「⋯」进设置填 Key")
		return
	# 有图就按视觉模型的格式发：content 变成 [{text}, {image_url: data:...base64}]
	var content: Variant = text
	if has_pic:
		var arr: Array = [{"type": "text", "text": text}]
		arr.append({"type": "image_url", "image_url": {"url": "data:%s;base64,%s" % [host.chat_pic_mime, host.chat_pic_b64]}})
		content = arr
	var req_msgs: Array = []
	if auto_shot:
		# 截图只给这一次请求看，别把整张 base64 塞进长期上下文
		host.msgs.append({"role": "user", "content": text + "（我截了屏给你看）"})
		req_msgs = host.msgs.slice(0, host.msgs.size() - 1)
		req_msgs.append({"role": "user", "content": content})
	else:
		host.msgs.append({"role": "user", "content": content})
		req_msgs = host.msgs
	host.last_user_say = text
	host._mem_scan(text)
	host._save_chat_log()
	host._save_cfg()
	if host.msgs.size() > 14:
		host.msgs = host.msgs.slice(host.msgs.size() - 14)
	host.chat_busy = true
	host.chat_send.disabled = true
	host.chat_retry_stage = 0
	host.chat_format_retry = 0
	host.agent_steps = 0
	host._chat_status("牛牛正在看你屏幕…" if auto_shot else ("牛牛正在看图…" if has_pic else "牛牛正在想…"))
	host.talk_until = host.t + 30.0
	host._set_clip("Talk", 0.2)
	var sys_txt = host._chat_sys_prompt() if host.chat_mode == "chat" else host._sys_prompt()
	if auto_shot:
		sys_txt += " 这张图是主人刚刚要求的真实全屏截图，不是想象。你必须只根据图里实际看到的窗口、文字、人物、游戏或视频内容回答；看不清就说看不清，不要猜、不要编，也不要说自己不能截屏。用两到四句具体回答。"
	var tc = host._primary_text_config()
	var body = {
		"model": tc["model"],
		"messages": [{"role": "system", "content": sys_txt}] + req_msgs,
		"temperature": 0.72 if not has_pic else 1.05,
		# 视觉模型默认先"想"一大段（reasoning），会把 max_tokens 吃光、正文变空
		"max_tokens": 900 if has_pic else 600,
		"stream": false,
	}
	# 干活模式必须让接口层强制合法 JSON；Agnes 也支持 json_object，
	# 只靠提示词时 Agnes 会返回自然语言（例如“好的，我现在帮你打开……”）而不执行动作。
	if host.chat_mode == "work" and not has_pic:
		body["response_format"] = {"type": "json_object"}
	# 带图时直接关掉思考；平时只有显式打开才带这个字段，兼容性最好
	if has_pic:
		body["thinking"] = {"type": "disabled"}
	elif host.thinking_on:
		body["thinking"] = {"type": "enabled"}
	host.chat_shot_pending = auto_shot
	host._request_chat(body, has_pic, auto_shot)
	if has_pic:
		host._clear_chat_pic()


static func _request_chat(host, body: Dictionary, has_pic: bool, auto_shot: bool)-> void:
	host.chat_req_body = body.duplicate(true)
	host.chat_req_has_pic = has_pic
	host.chat_req_auto_shot = auto_shot
	host.chat_using_fallback = false
	var pc = host._primary_text_config()
	if pc["key"] == "":
		host.chat_shot_pending = false
		host.chat_busy = false
		host.chat_send.disabled = false
		host.talk_until = 0.0
		host._chat_status("先填 API Key")
		return
	# 手机端 UI 不走桌面 chat_ui，host.http 可能是空的；请求前兜底创建，
	# 否则 HTTPRequest.request 会返回 null，看起来像“请求发不出去”。
	if host.http == null:
		host.http = HTTPRequest.new()
		host.http.name = "ChatHTTP"
		host.http.timeout = 45.0
		host.add_child(host.http)
		host.http.request_completed.connect(host._on_chat_done)
	host.chat_using_fallback = not bool(pc["is_agnes"])
	var req_body = body.duplicate(true)
	req_body["model"] = pc["model"]
	NiuAgentLog.model_request(host, "chat", str(pc["model"]), host._join_api(pc["base"], "/chat/completions"), req_body,
		{"provider": "agnes" if bool(pc["is_agnes"]) else "deepseek", "has_pic": has_pic, "auto_shot": auto_shot})
	var err = host.http.request(
		host._join_api(pc["base"], "/chat/completions"),
		["Content-Type: application/json", "Authorization: Bearer " + str(pc["key"])],
		HTTPClient.METHOD_POST,
		JSON.stringify(req_body)
	)
	if err != OK:
		print("[聊天] request err=", err, " url=", host._join_api(pc["base"], "/chat/completions"), " keylen=", str(pc["key"]).length(), " busy=", host.http.get_http_client_status())
		if pc["is_agnes"] and host._try_chat_fallback("请求发不出去"):
			return
		host.chat_shot_pending = false
		host.chat_busy = false
		host.chat_send.disabled = false
		host.talk_until = 0.0
		host._chat_status("请求发不出去（错误码 %d）" % err)
		if auto_shot:
			host._append_chat("牛牛", "这张我拍下来了，但请求没发出去，我不敢瞎说看到了啥。", Color(0.86, 0.94, 0.9))


static func _try_chat_fallback(host, reason: String)-> bool:
	if host.chat_using_fallback or host.api_key.strip_edges() == "" or host.chat_req_body.is_empty():
		return false
	host.chat_using_fallback = true
	var fallback_body = host.chat_req_body.duplicate(true)
	fallback_body["model"] = host._deepseek_model()
	if host.chat_req_has_pic:
		fallback_body["thinking"] = {"type": "disabled"}
	print("[聊天] Agnes 没回（", reason, "），切 DeepSeek 备用")
	NiuAgentLog.event(host, "model_fallback", {"from": "agnes", "to": "deepseek", "reason": reason})
	NiuAgentLog.model_request(host, "chat_fallback", host._deepseek_model(),
		"https://api.deepseek.com/chat/completions", fallback_body,
		{"provider": "deepseek", "reason": reason})
	host.chat_busy = true
	if host.chat_send:
		host.chat_send.disabled = true
	host.talk_until = host.t + 30.0
	host._chat_status("Agnes 没回（%s），换 DeepSeek 备用…" % reason)
	var err = host.http.request(
		"https://api.deepseek.com/chat/completions",
		["Content-Type: application/json", "Authorization: Bearer " + host.api_key],
		HTTPClient.METHOD_POST,
		JSON.stringify(fallback_body)
	)
	if err != OK:
		host.chat_using_fallback = false
		host.chat_busy = false
		if host.chat_send:
			host.chat_send.disabled = false
		host.talk_until = 0.0
		return false
	return true


static func _request_sticker(host, auto := false)-> void:
	if host.gen_busy or host.chat_busy:
		if not auto:
			host._chat_status("牛牛手上还有事没做完，等一下下")
		return
	if host.agnes_key.strip_edges() == "":
		if not auto:
			host._chat_status("先填 Agnes 生图 Key，才能做表情包")
		return
	host._generate_image(host._pick_sticker_prompt(), true, auto)


static func _manual_sticker(host)-> void:
	if not host.chat_open:
		host._open_chat()
	host._request_sticker(false)


static func _tick_stickers(host, delta: float)-> void:
	if not host.sticker_on or host.gen_busy or host.chat_busy:
		return
	if host.sticker_cd <= 0.0:
		host.sticker_cd = float(host.sticker_interval_min) * 60.0
	host.sticker_cd -= delta
	if host.sticker_cd > 0.0:
		return
	host.sticker_cd = float(host.sticker_interval_min) * 60.0 + randf_range(-120.0, 240.0)
	if host.agnes_key.strip_edges() != "":
		host._request_sticker(true)


static func _sticker_has_any(t: String, keys: Array) -> bool:
	for k in keys:
		if t.contains(str(k)):
			return true
	return false


static func _sticker_tags_from_text(text: String) -> Array:
	var t := text.to_lower()
	var tags: Array = []
	if _sticker_has_any(t, ["开心", "高兴", "快乐", "哈哈", "笑", "好耶", "棒", "顺利", "可爱", "喜欢", "心动", "甜", "兴奋", "激动", "来劲", "happy", "fun", "excited", "glad", "joy", "cheerful", "great", "awesome"]):
		tags.append("happy")
	if _sticker_has_any(t, ["累", "难过", "伤心", "委屈", "哭", "压力", "焦虑", "烦", "失落", "不开心", "安慰", "陪", "抱", "低落", "疲惫", "心累", "难受", "郁闷", "孤独", "sad", "tired", "down", "upset", "stress", "emo"]):
		tags.append("comfort")
	if _sticker_has_any(t, ["困", "睡", "晚安", "熬夜", "梦", "哈欠", "休息", "困倦", "眯", "sleep", "night", "bed", "dream"]):
		tags.append("sleepy")
	if _sticker_has_any(t, ["吃", "饿", "好吃", "饭", "零食", "奶茶", "草", "馋", "甜品", "夜宵", "火锅", "烧烤", "面", "肉", "food", "hungry", "eat", "milk"]):
		tags.append("food")
	if _sticker_has_any(t, ["生气", "气死", "讨厌", "凶", "吵架", "哼", "烦死", "愤怒", "火大", "抓狂", "恼", "不爽", "angry", "mad", "frustrated", "annoyed"]):
		tags.append("angry")
	if _sticker_has_any(t, ["加油", "考试", "工作", "上班", "学习", "面试", "努力", "坚持", "冲刺", "项目", "代码", "加班", "赶稿", "deadline", "cheer", "work", "debug"]):
		tags.append("cheer")
	if _sticker_has_any(t, ["偷看", "探头", "害羞", "调皮", "逗", "悄悄", "看看", "逗我", "逗你", "peek", "shy", "wink"]):
		tags.append("tease")
	if _sticker_has_any(t, ["比心", "爱心", "亲亲", "抱抱", "想你", "爱你", "么么", "贴贴", "抱紧", "love", "heart", "miss", "kiss"]):
		tags.append("love")
	if tags.is_empty():
		tags.append("daily")
	return tags


static func _sticker_tags_path(path: String) -> String:
	return path + ".tags.json"


static func _sticker_read_tags(path: String) -> Array:
	var tp := _sticker_tags_path(path)
	if FileAccess.file_exists(tp):
		var d = JSON.parse_string(FileAccess.get_file_as_string(tp))
		if typeof(d) == TYPE_DICTIONARY and d.get("tags") is Array and not (d["tags"] as Array).is_empty():
			var out: Array = []
			for tag in d["tags"]:
				var s := str(tag).strip_edges().to_lower()
				if s != "":
					out.append(s)
			if not out.is_empty():
				return out
	# 旧表情没有标签：按来源给一个保守默认，至少不会每次都被当成同一种。
	var base := path.get_file().to_lower()
	if base.begins_with("gallery_"):
		return ["photo", "daily"]
	if base.begins_with("niuniu_sticker_"):
		return ["cute", "happy"]
	return ["daily"]


static func _sticker_write_tags(path: String, tags: Array) -> void:
	if path == "" or not FileAccess.file_exists(path):
		return
	var clean: Array = []
	for tag in tags:
		var s := str(tag).strip_edges().to_lower()
		if s != "" and not clean.has(s):
			clean.append(s)
	var f := FileAccess.open(_sticker_tags_path(path), FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"tags": clean, "ts": Time.get_unix_time_from_system()}))
	f.close()


static func _sticker_files(host) -> Array:
	var out: Array = []
	var dir := ProjectSettings.globalize_path(host.STICKER_DIR)
	var d := DirAccess.open(dir)
	if d == null:
		return out
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not d.current_is_dir() and f.to_lower().ends_with(".png"):
			out.append(dir.path_join(f))
		f = d.get_next()
	d.list_dir_end()
	out.sort_custom(func(a, b): return FileAccess.get_modified_time(str(a)) > FileAccess.get_modified_time(str(b)))
	return out


static func _pick_sticker_for_context(host, text: String) -> String:
	var files := _sticker_files(host)
	if files.is_empty():
		return ""
	var moods := _sticker_tags_from_text(text)
	var scored: Array = []
	for p in files:
		var tags := _sticker_read_tags(str(p))
		var score := 0
		for m in moods:
			if tags.has(str(m)):
				score += 3
		if tags.has("cute"):
			score += 1
		if tags.has("photo"):
			score += 1
		if tags.has("daily"):
			score += 1
		if score > 0:
			scored.append({"path": str(p), "score": score})
	var pool: Array = scored if not scored.is_empty() else files.map(func(p): return {"path": str(p), "score": 1})
	# 刚发过的那张先让一让，避免连续两次同一颗贴图。
	if pool.size() > 1 and str(host.last_auto_sticker_path) != "":
		pool = pool.filter(func(x): return str(x["path"]) != str(host.last_auto_sticker_path))
	if pool.is_empty():
		return str(files[randi() % files.size()])
	var total := 0
	for x in pool:
		total += int(x["score"])
	var roll := randi() % maxi(1, total)
	for x in pool:
		roll -= int(x["score"])
		if roll < 0:
			return str(x["path"])
	return str(pool[randi() % pool.size()]["path"])


static func _maybe_chat_sticker(host)-> void:
	if not host.sticker_on or host.gen_busy or host.chat_busy or not host.chat_open:
		return
	if host.t - float(host.last_auto_sticker_at) < 40.0:
		return
	if randf() >= host.sticker_chat_chance:
		return
	var ctx := str(host.last_user_say)
	if str(host.last_niuniu_say) != "":
		ctx += " " + str(host.last_niuniu_say)
	var p := _pick_sticker_for_context(host, ctx)
	if p == "":
		return
	var say_pending := str(host.last_user_say)
	host.last_auto_sticker_at = host.t
	host.last_auto_sticker_path = p
	print("[表情] 自动附一张：", p.get_file(), " mood=", _sticker_tags_from_text(ctx))
	await host.get_tree().create_timer(randf_range(0.45, 0.9)).timeout
	# 等这一下期间主人又发了新消息，就别把旧表情插到新话题里。
	if not host.chat_open or host.chat_busy or not host.sticker_on or str(host.last_user_say) != say_pending:
		return
	host._append_chat("牛牛", "", Color(0.86, 0.94, 0.9), p, p, "sticker")


static func _sticker_interval_text(host)-> String:
	if host.sticker_interval_min % 60 == 0:
		return "间隔：每 %d 小时" % (host.sticker_interval_min / 60)
	return "间隔：每 %d 分钟" % host.sticker_interval_min


static func _toggle_sticker_auto(host)-> void:
	host.sticker_on = not host.sticker_on
	if host.sticker_on:
		host.sticker_cd = float(host.sticker_interval_min) * 60.0
	host._sync_settings()
	host._save_cfg()


static func _cycle_sticker_interval(host)-> void:
	var vals = [30, 60, 120, 240]
	var idx = vals.find(host.sticker_interval_min)
	host.sticker_interval_min = int(vals[(idx + 1) % vals.size()]) if idx >= 0 else 60
	host.sticker_cd = float(host.sticker_interval_min) * 60.0
	host._sync_settings()
	host._save_cfg()


static func _debug_chatpic(host)-> void:
	host._open_chat()
	await host.get_tree().create_timer(0.5).timeout
	var p = "F:/桌宠开发记录/shots/chat_big.png"
	if not FileAccess.file_exists(p):
		p = "F:/桌宠开发记录/shots/cap_fixed.png"
	host._set_chat_pic(Image.load_from_file(p))
	await host.get_tree().create_timer(0.4).timeout
	host._send_chat("这张图里有什么？一句话说")


static func _debug_chatlyr(host)-> void:
	host._open_chat()
	await host.get_tree().create_timer(3.0).timeout
	host._debug_lyr()


static func _debug_hist(host)-> void:
	host._open_chat()
	await host.get_tree().create_timer(1.0).timeout
	host._open_history()
	print("[自测] 历史条数=", host.chat_hist_all.size(), " 页=", host.chat_hist_page)

static func _show_bubble(host, text: String)-> void:
	EventBus.show_bubble.emit(text, 0.0)


static func _chat_status(host, s: String)-> void:
	if host.chat_status:
		host.chat_status.text = s


static func _place_chat_fade(host)-> void:
	if host.chat_top_fade:
		host.chat_top_fade.visible = false


static func _write_chat_all(host)-> void:
	DirAccess.make_dir_recursive_absolute(host.DATA_DIR)
	ChatStorage.rewrite_all(host.chat_hist_all, host._chat_log_path())


static func _save_chat_log(host)-> void:
	# 兼容旧调用：不再自动写盘，真正保存走 host._save_chat_now
	pass



static func _pick_sticker_prompt(host) -> String:
	return host.STICKER_PROMPTS[randi() % host.STICKER_PROMPTS.size()]

static func _on_trigger_ai_request(host, prompt: String)-> void:
	if host.chat_busy or prompt.strip_edges() == "":
		return
	if not host._has_text_key():
		return
	if not host.chat_open:
		host._open_chat()
	var req_msgs: Array = []
	if host.msgs.size() > 6:
		req_msgs = host.msgs.slice(host.msgs.size() - 6)
	else:
		req_msgs = host.msgs.duplicate()
	req_msgs.append({"role": "user", "content": prompt})
	host.chat_busy = true
	host.chat_retry_stage = 0
	host.chat_format_retry = 0
	if host.chat_send:
		host.chat_send.disabled = true
	host.talk_until = host.t + 30.0
	host.chat_shot_pending = false
	host._chat_status("牛牛在留意你复制的内容…")
	host._set_clip("Talk", 0.2)
	NiuAgentLog.event(host, "agent_trigger", {"prompt": prompt.substr(0, 900), "msgs": req_msgs.size()})
	var body = {
		"model": host._primary_text_config()["model"],
		"messages": [{"role": "system", "content": host._sys_prompt() + " 现在主人刚复制了一段内容，你要给一句主动建议；用 {\"action\":\"advise\",\"args\":{\"reply\":\"...\"}} 返回。"}] + req_msgs,
		"temperature": 0.9,
		"max_tokens": 500,
		"stream": false,
		"response_format": {"type": "json_object"},
	}
	host._request_chat(body, false, false)

static func _try_local_tool_cmd(host, text: String)-> bool:
	var t = text.strip_edges()
	var rest = ""
	for p in ["帮我打开", "给我打开", "打开", "启动"]:
		if t.begins_with(p):
			rest = t.substr(p.length()).strip_edges()
			break
	if rest != "":
		var key = ""
		if rest.contains("记事本"):
			key = "notepad"
		elif rest.contains("计算器"):
			key = "calc"
		elif rest.contains("画图"):
			key = "mspaint"
		elif rest.contains("资源管理器") or rest.contains("文件管理器"):
			key = "explorer"
		if key != "":
			host._on_ai_tool_call("open_app", {"name": key})
			return true
	# 执行 tools 目录里的脚本：只认 .py 文件名，不接受路径
	if (t.contains("执行") or t.contains("运行")) and (t.contains("bridge") or t.contains(".py")):
		var script = "bridge.py"
		if not t.contains("bridge"):
			var re = RegEx.new()
			re.compile("[A-Za-z0-9_\\-]+\\.py")
			var m = re.search(t)
			if m != null:
				script = m.get_string()
		host._on_ai_tool_call("run_python", {"script": script})
		host._append_chat("牛牛", "脚本已启动：" + script, Color(0.86, 0.94, 0.9))
		return true
	if t in ["睡觉", "睡吧", "去睡觉", "睡一会"]:
		host._on_ai_tool_call("sleep", {})
		return true
	return false
