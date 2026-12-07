extends RefCounted

# 从 main.gd 成组搬出（2026-12-06），逐函数包装回主脚本，行为不变。

static func _place_music_panel(host)-> void:
	if host.music_panel == null or host.music_win == null:
		return
	var usr = DisplayServer.screen_get_usable_rect()
	var w = mini(960, usr.size.x - 32)
	var h = mini(1040, usr.size.y - 32)
	host.music_win.size = Vector2i(w, h)
	host.music_panel.grow_horizontal = Control.GROW_DIRECTION_END
	host.music_panel.grow_vertical = Control.GROW_DIRECTION_END
	host.music_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.music_panel.offset_left = 18
	host.music_panel.offset_top = 18
	host.music_panel.offset_right = -18
	host.music_panel.offset_bottom = -18
	host.music_panel.clip_contents = true
	host.music_panel.custom_minimum_size = Vector2(0, 0)
	host.music_win.position = host._place_music_near_chat(Vector2i(w, h))


static func _open_music_panel(host)-> void:
	if host.music_panel == null or host.music_win == null:
		return
	host._close_ring()
	if host.chat_open:
		host._close_chat()
	if host.music_bar:
		host.music_bar.visible = false
	host.music_panel_open = true
	host.music_panel.visible = true
	host.music_panel.modulate.a = 1.0
	host.music_win.always_on_top = host.on_top
	host.music_win.visible = true
	host._place_music_panel()
	if host.music_now:
		host.music_now.text = host._t("现在播放：", "Now playing: ") + (host.cur_song if host.cur_song != "" else host._t("还没有点歌", "nothing yet"))
	host.music_win.grab_focus()
	if host.music_list_box and host.music_list_box.get_child_count() == 0:
		host._show_local_library()
	host._clear_passthrough_now()


static func _close_music_panel(host)-> void:
	if host.music_panel == null:
		return
	host.music_panel_open = false
	var tw = host.create_tween()
	tw.tween_property(host.music_panel, "modulate:a", 0.0, 0.12)
	tw.tween_callback(func():
		host.music_panel.visible = false
		if host.music_win:
			host.music_win.visible = false)
	# 等淡出结束再恢复穿透区域，否则退场那 0.12 秒会被裁一刀
	host.pt_timer = 0.25
	host.pt_last = Rect2()


static func _do_music_search(host)-> void:
	if host.music == null or host.music_search == null:
		return
	var kw = host.music_search.text.strip_edges()
	if kw == "":
		host._music_note("输入点什么再搜")
		return
	host._music_note("搜索中…")
	# B站两页（一页只有 20 条，常常全是翻跳/片段），酷我再补 30 首
	var bili: Array = await host.music.search_bili(kw, 1)
	var bili2: Array = await host.music.search_bili(kw, 2)
	host._music_note("B站 %d 首，再问下酷我…" % (bili.size() + bili2.size()))
	var kuwo: Array = await host.music.search(kw)
	var list: Array = bili + bili2 + kuwo
	# 原版优先：原唱排前面，翻唱/现场中间，DJ/伴奏沉底
	list.sort_custom(func(a, b): return int(a.get("ver", 0)) < int(b.get("ver", 0)))
	host.music_raw = list
	host._apply_music_filter(kw)


static func _apply_music_filter(host, kw := "")-> void:
	var out: Array = []
	for s in host.music_raw:
		if not (s is Dictionary):
			continue
		if host.music_only_orig and int((s as Dictionary).get("ver", 0)) >= 2:
			continue
		out.append(s)
	host.music_shown = out
	host._fill_music_list(out, kw)


static func _fill_music_list(host, list: Array, kw := "")-> void:
	host.music_page_data = list.duplicate()
	host.music_page_kw = kw
	host.music_page = 0
	host._render_music_page()


static func _music_turn_page(host, step: int)-> void:
	if host.music_page_data.size() <= host.music_page_size:
		return
	host.music_page = clampi(host.music_page + step, 0, host._music_page_count() - 1)
	host._render_music_page()


static func _update_music_pager(host)-> void:
	if host.music_page_label == null:
		return
	var total = host.music_page_data.size()
	var pages = host._music_page_count()
	var show = total > host.music_page_size
	if host.music_pager:
		host.music_pager.visible = show
	host.music_page_label.text = host._t("第 %d / %d 页", "Page %d / %d") % [mini(host.music_page + 1, pages), pages]
	if host.music_prev_btn:
		host.music_prev_btn.text = host._t("上一页", "Prev")
		host.music_prev_btn.disabled = host.music_page <= 0
		host.music_prev_btn.modulate.a = 0.55 if host.music_prev_btn.disabled else 1.0
		host.music_prev_btn.add_theme_color_override("font_disabled_color", host._skin()["sub"])
	if host.music_next_btn:
		host.music_next_btn.text = host._t("下一页", "Next")
		host.music_next_btn.disabled = host.music_page >= pages - 1
		host.music_next_btn.modulate.a = 0.55 if host.music_next_btn.disabled else 1.0
		host.music_next_btn.add_theme_color_override("font_disabled_color", host._skin()["sub"])


static func _render_music_page(host)-> void:
	if host.music_list_box == null:
		return
	for c in host.music_list_box.get_children():
		host.music_list_box.remove_child(c)   # 先摘掉再删，不然这一帧里还能数到旧行
		c.queue_free()
	var total = host.music_page_data.size()
	var pages = host._music_page_count()
	host.music_page = clampi(host.music_page, 0, pages - 1)
	if total == 0:
		host._music_note("没搜到「%s」" % host.music_page_kw if host.music_page_kw != "" else "本地还没有歌：先搜一首，点右边的「存」下载下来")
		host._update_music_pager()
		host.call_deferred("_place_music_panel")
		return
	var start = host.music_page * host.music_page_size
	var end = mini(start + host.music_page_size, total)
	for gi in range(start, end):
		var s: Dictionary = host.music_page_data[gi]
		var sk = host._skin()
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var src = str(s.get("src", "kuwo"))
		var tag = "本" if src == "local" else ("B" if src == "bili" else "K")
		var b = Button.new()
		if src == "local":
			b.text = "[%s] %s" % [tag, str(s.get("name", ""))]
		else:
			b.text = "[%s] %s  ·  %s" % [tag, str(s.get("name", "")), str(s.get("artist", ""))]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.tooltip_text = b.text
		b.custom_minimum_size = Vector2(0, 68)   # 宽度给 0，否则按钮按文本长度把面板撑爆
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", host.ui_font)
		b.add_theme_font_size_override("font_size", 22)
		b.add_theme_color_override("font_color", sk["text"])
		b.add_theme_color_override("font_hover_color", sk["accent_ink"])
		b.add_theme_stylebox_override("normal", host._panel_style(host._music_row_color(sk), 14, sk["border"]))
		var bh = host._panel_style(sk["accent"], 14, sk["accent"])
		bh.bg_color.a = 0.45
		b.add_theme_stylebox_override("hover", bh)
		b.add_theme_stylebox_override("pressed", bh)
		var idx = gi
		b.pressed.connect(func():
			host._close_music_panel()
			host.music.play_from(host.music_page_data, idx))
		row.add_child(b)
		var dl = Button.new()
		dl.flat = false
		dl.custom_minimum_size = Vector2(96, 54)
		dl.set_meta("music_action", true)
		dl.add_theme_font_override("font", host.ui_font)
		dl.add_theme_font_size_override("font_size", 18)
		dl.add_theme_color_override("font_color", sk["sub"])
		var song = s
		if src == "local":
			dl.text = host._t("删除", "Delete")
			dl.tooltip_text = "从本地曲库删除这首歌（点两次确认）"
			dl.add_theme_color_override("font_color", Color(0.86, 0.33, 0.42))
			dl.add_theme_stylebox_override("normal", host._panel_style(Color(1, 0.87, 0.89, 0.72), 14, Color(1, 0.66, 0.71, 0.75)))
			dl.add_theme_stylebox_override("hover", host._panel_style(Color(1, 0.82, 0.86, 0.85), 14, Color(1, 0.62, 0.68, 0.9)))
			dl.pressed.connect(func():
				if not dl.has_meta("arm"):
					dl.set_meta("arm", true)
					dl.text = host._t("确认", "Confirm")
					dl.custom_minimum_size.x = 96
					dl.add_theme_stylebox_override("normal", host._panel_style(Color(1, 0.72, 0.78, 0.9), 14, Color(1, 0.52, 0.60, 1.0)))
					host.get_tree().create_timer(2.4).timeout.connect(func():
						if is_instance_valid(dl):
							dl.remove_meta("arm")
							dl.text = host._t("删除", "Delete")
							dl.add_theme_stylebox_override("normal", host._panel_style(Color(1, 0.87, 0.89, 0.72), 14, Color(1, 0.66, 0.71, 0.75))))
					return
				dl.remove_meta("arm")
				dl.disabled = true
				dl.text = "…"
				var ok: bool = host.music.delete_local(song)
				if ok:
					host.music_raw = host.music.local_files(host.music.download_dir())
					host.music_shown = host.music_raw
					host._fill_music_list(host.music_raw, "")
					host._music_note("已删除：%s" % str(song.get("name", "")))
				else:
					dl.disabled = false
					dl.text = host._t("删除", "Delete")
					host._music_note("删除失败：%s" % str(song.get("name", ""))))
		else:
			dl.text = host._t("存", "Save")
			dl.tooltip_text = "下载到本地（F:\\桌宠音乐）"
			dl.add_theme_color_override("font_color", Color(0.18, 0.55, 0.36))
			dl.add_theme_stylebox_override("normal", host._panel_style(Color(0.84, 0.96, 0.89, 0.7), 14, Color(0.55, 0.82, 0.67, 0.8)))
			dl.add_theme_stylebox_override("hover", host._panel_style(Color(0.76, 0.93, 0.83, 0.9), 14, Color(0.45, 0.76, 0.60, 0.95)))
			dl.pressed.connect(func(): host._download_one(song, dl))
		row.add_child(dl)
		host.music_list_box.add_child(row)
	var page_text = host._t("第 %d / %d 页", "Page %d / %d") % [host.music_page + 1, pages]
	var note_fmt = host._t("共 %d 首 · %s · 点歌名播放，「存」= 下载，「删除」= 删本地", "Total %d · %s · click a song to play, Save = download, Delete = remove local")
	host._music_note(note_fmt % [total, page_text])
	host._localize_music()
	host._update_music_pager()
	# 列表一填进来，PanelContainer 会按内容重新算最小尺寸，面板会被撑大，
	# 这里立刻把尺寸拉回窗口大小，免得点完搜索又"复原"成被裁的样子。
	host.call_deferred("_place_music_panel")


static func _build_music_bar(host)-> void:
	host.music_bar = PanelContainer.new()
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.075, 0.085, 0.115, 0.88)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 12
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	sb.set_border_width_all(1)
	sb.border_color = Color(0.85, 0.62, 1.0, 0.35)
	host.music_bar.add_theme_stylebox_override("panel", sb)
	host.music_bar.custom_minimum_size = Vector2(0, 44)
	host.music_bar.visible = false
	host.music_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	host.music_bar.add_child(vb)
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 2)
	vb.add_child(hb)
	host.music_title = Label.new()
	host.music_title.text = "♪"
	host.music_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.music_title.clip_text = true
	host.music_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host.music_title.add_theme_font_override("font", host.ui_font)
	host.music_title.add_theme_font_size_override("font_size", 13)
	host.music_title.add_theme_color_override("font_color", Color(0.94, 0.88, 1.0))
	hb.add_child(host.music_title)
	hb.add_child(host._music_btn("词", func(): host._toggle_lyrics()))
	hb.add_child(host._music_btn("☰", func(): host._open_music_panel()))
	hb.add_child(host._music_btn("«", func():
		if host.music != null:
			host.music.prev()))
	host.music_play_btn = host._music_btn("❚❚", func():
		if host.music != null:
			host.music.toggle_pause()
			host._sync_music_btn())
	hb.add_child(host.music_play_btn)
	hb.add_child(host._music_btn("»", func():
		if host.music != null:
			host.music.next()))
	hb.add_child(host._music_btn("✕", func():
		if host.music != null:
			host.music.stop()
		host.music_bar.visible = false))
	host.music_lyric = Label.new()
	host.music_lyric.text = ""
	host.music_lyric.clip_text = true
	host.music_lyric.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host.music_lyric.add_theme_font_override("font", host.ui_font)
	host.music_lyric.add_theme_font_size_override("font_size", 12)
	host.music_lyric.add_theme_color_override("font_color", Color(0.72, 0.78, 0.95, 0.85))
	host.music_lyric.visible = false
	vb.add_child(host.music_lyric)
	host.ui.add_child(host.music_bar)


static func _music_btn(host, txt: String, cb: Callable, min_h := 26)-> Button:
	var b = Button.new()
	b.text = txt
	b.flat = true
	b.custom_minimum_size = Vector2(maxf(30.0, 18.0 + float(txt.length()) * 13.0), min_h)
	b.add_theme_font_override("font", host.ui_font)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color(0.86, 0.9, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.62, 0.82))
	b.pressed.connect(cb)
	return b


static func _place_music_bar(host)-> void:
	if host.music_bar == null:
		return
	var vp = host.get_viewport().get_visible_rect().size
	host.music_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var bw = maxf(280.0, vp.x - 20.0)
	var bh = 62.0 if (host.music_lyric != null and host.music_lyric.visible) else 46.0
	host.music_bar.custom_minimum_size = Vector2(bw, bh)
	host.music_bar.size = Vector2(bw, bh)
	# 窗口为了脚踩地常常有一截探出屏幕底，播放条会跟着被切。
	# 算出伸出多少，把它顶回来。
	var wp = DisplayServer.window_get_position()
	var ws = DisplayServer.window_get_size()
	var scr = DisplayServer.screen_get_size()
	var over = maxi(0, wp.y + ws.y - scr.y)
	host.music_bar.position = Vector2(10.0, maxf(6.0, vp.y - (bh + 10.0) - float(over)))


static func _apply_lyric_scale(host)-> void:
	if host.little_win == null:
		return
	var w = maxf(1.0, float(host.little_win.size.x))
	var h = maxf(1.0, float(host.little_win.size.y))
	var sc = clampf(minf(w / float(host.LYR_WIN_W), h / float(host.LYR_WIN_H)), 0.62, 1.6)
	host.lyr_fs_cur = maxi(14, int(round(float(host.LYR_SIZE_CUR) * sc)))
	host.lyr_fs_near = maxi(9, int(round(float(host.LYR_SIZE_NEAR) * sc)))
	if host.lyr_cur:
		host.lyr_cur.add_theme_font_size_override("font_size", host.lyr_fs_cur)
	if host.lyr_shadow:
		host.lyr_shadow.add_theme_font_size_override("font_size", host.lyr_fs_cur)
	if host.lyr_prev:
		host.lyr_prev.add_theme_font_size_override("font_size", host.lyr_fs_near)
	if host.lyr_next:
		host.lyr_next.add_theme_font_size_override("font_size", host.lyr_fs_near)
	if host.cur_box:
		host.cur_box.custom_minimum_size = Vector2(0, int(float(host.lyr_fs_cur) * 1.42) + 6)


static func _sync_lyric_lock_ui(host)-> void:
	if host.lyr_lock_btn:
		host.lyr_lock_btn.text = "🔒" if host.lyr_locked else "🔓"
		host.lyr_lock_btn.tooltip_text = "解锁歌词（可拖动/缩放）" if host.lyr_locked else "锁定歌词位置和大小"
	if host.lyr_resize_grip:
		host.lyr_resize_grip.visible = not host.lyr_locked


static func _toggle_lyric_lock(host)-> void:
	host.lyr_locked = not host.lyr_locked
	host.lyr_drag = false
	host.lyr_resize = false
	host._sync_lyric_lock_ui()
	if host.set_panel:
		host._sync_settings()
	host._save_cfg()


static func _apply_lyric_through(host)-> void:
	if host.little_win != null:
		host.little_win.mouse_passthrough = host.lyric_through
		host.little_win.unfocusable = host.lyric_through   # 开穿透时也不需要键盘焦点


static func _set_lyric_lines(host)-> void:
	if host.lyr_cur == null:
		return
	var n = host.lyric_lines.size()
	var pre = ""
	var cur = ""
	var nxt = ""
	if n > 0 and host.lyric_idx >= 0 and host.lyric_idx < n:
		cur = str((host.lyric_lines[host.lyric_idx] as Dictionary).get("s", ""))
		if host.lyric_idx > 0:
			pre = str((host.lyric_lines[host.lyric_idx - 1] as Dictionary).get("s", ""))
		if host.lyric_idx + 1 < n:
			nxt = str((host.lyric_lines[host.lyric_idx + 1] as Dictionary).get("s", ""))
	elif n > 0:
		pre = str((host.lyric_lines[0] as Dictionary).get("s", ""))
	elif host.music != null and host.music.is_playing():
		cur = "这首没找到歌词"
	host.lyr_prev.text = pre
	host.lyr_cur.text = cur
	host.lyr_shadow.text = cur
	host.lyr_next.text = nxt
	# 长句换行时把当前句的格子撑高，别把上下句挤掉
	if host.cur_box != null:
		var win_w = maxf(1.0, float(host.little_win.size.x))
		var tw = host.ui_font.get_string_size(cur, HORIZONTAL_ALIGNMENT_LEFT, -1, host.lyr_fs_cur).x
		var rows = maxi(1, ceili(tw / maxf(80.0, win_w - 60.0)))
		host.cur_box.custom_minimum_size = Vector2(0, int(float(host.lyr_fs_cur) * 1.42) * rows + 6)
	if host.lyr_mat != null:
		host.lyr_mat.set_shader_parameter("cut_x", -1.0)
	host._layout_glass()


static func _apply_lyric_theme(host, mode: int)-> void:
	if mode == host.lyr_bright:
		return
	host.lyr_bright = mode
	var bright = mode == 1
	var tc = Color(0.07, 0.09, 0.13) if bright else Color(1, 1, 1)
	var sc = Color(1, 1, 1, 0.0) if bright else Color(0, 0, 0, 0.45)
	if host.lyr_prev != null:
		host.lyr_prev.add_theme_color_override("font_color", Color(tc.r, tc.g, tc.b, 0.72 if bright else 0.62))
	if host.lyr_next != null:
		host.lyr_next.add_theme_color_override("font_color", Color(tc.r, tc.g, tc.b, 0.72 if bright else 0.62))
	if host.lyr_cur != null:
		host.lyr_cur.add_theme_color_override("font_color", Color(tc.r, tc.g, tc.b, 1.0))
	if host.lyr_shadow != null:
		host.lyr_shadow.add_theme_color_override("font_color", sc)
	for l in [host.lyr_prev, host.lyr_next]:
		if l != null:
			(l as Label).add_theme_color_override("font_shadow_color", sc)
	if host.lyr_mat != null:
		host.lyr_mat.set_shader_parameter("col_done", Color(tc.r, tc.g, tc.b, 1.0))
		host.lyr_mat.set_shader_parameter("col_todo", Color(tc.r, tc.g, tc.b, 0.58 if bright else 0.46))
	var m = host.lyr_glass.material as ShaderMaterial
	if m != null:
		if bright:
			m.set_shader_parameter("mix_col", Color(0.965, 0.968, 0.98))
			m.set_shader_parameter("mix_amt", 0.36)
			m.set_shader_parameter("glass_a", 0.46)
		else:
			m.set_shader_parameter("mix_col", Color(0.062, 0.072, 0.100))
			m.set_shader_parameter("mix_amt", 0.24)
			m.set_shader_parameter("glass_a", 0.56)


static func _place_lyric_win(host)-> void:
	if host.little_win == null:
		return
	var sr = DisplayServer.screen_get_usable_rect()
	var sz = Vector2i(
		clampi(host.lyr_size.x, host.LYR_MIN_W, host.LYR_MAX_W),
		clampi(host.lyr_size.y, host.LYR_MIN_H, host.LYR_MAX_H))
	var p = host.lyr_pos
	if p.x < 0 or p.y < 0:
		p = Vector2i(sr.position.x + maxi(0, (sr.size.x - sz.x) / 2),
			sr.position.y + sr.size.y - sz.y - 100)
	p.x = clampi(p.x, sr.position.x, maxi(sr.position.x, sr.position.x + sr.size.x - sz.x))
	p.y = clampi(p.y, sr.position.y, maxi(sr.position.y, sr.position.y + sr.size.y - sz.y))
	host.little_win.size = sz
	host.little_win.position = p
	host.lyr_size = sz
	host._apply_lyric_scale()


static func _show_lyrics(host)-> void:
	if host.little_win == null:
		return
	if not host.little_win.visible:
		host._place_lyric_win()
	var keep = host._front_chat_id()
	host.little_win.visible = true
	host._set_lyric_lines()
	host._tick_lyric(true)
	host._grab_backdrop()
	host._refront(keep)


static func _toggle_lyrics(host, on := -1)-> void:
	if typeof(on) == TYPE_BOOL:
		host.lyric_on = bool(on)
	elif int(on) == -1:
		host.lyric_on = not host.lyric_on
	else:
		host.lyric_on = int(on) != 0
	if host.little_win != null:
		if host.lyric_on:
			host._show_lyrics()
		else:
			var keep = host._front_chat_id()
			host.little_win.visible = false
			host._refront(keep)
	host.lyr_idle = 0.0
	host._sync_settings()
	host._save_cfg()


static func _end_lyric_drag(host)-> void:
	if not host.lyr_drag:
		return
	host.lyr_drag = false
	host.lyr_pos = host.little_win.position
	host._save_cfg()
	host._grab_backdrop()


static func _end_lyric_resize(host)-> void:
	if not host.lyr_resize:
		return
	host.lyr_resize = false
	host.lyr_size = host.little_win.size
	host._save_cfg()
	host._grab_backdrop()


static func _tick_lyric_drag(host)-> void:
	if not host.lyr_drag or host.little_win == null:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		host._end_lyric_drag()
		return
	host.little_win.position = Vector2i(Vector2(DisplayServer.mouse_get_position()) - host.lyr_drag_off)


static func _tick_lyric_resize(host)-> void:
	if not host.lyr_resize or host.little_win == null:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		host._end_lyric_resize()
		return
	var d = DisplayServer.mouse_get_position() - host.lyr_resize_start_mouse
	var nw = clampi(host.lyr_resize_start_size.x + d.x, host.LYR_MIN_W, host.LYR_MAX_W)
	var nh = clampi(host.lyr_resize_start_size.y + d.y, host.LYR_MIN_H, host.LYR_MAX_H)
	if host.little_win.size != Vector2i(nw, nh):
		host.little_win.size = Vector2i(nw, nh)
		host.lyr_size = host.little_win.size
		host._apply_lyric_scale()
		host._set_lyric_lines()
		host._layout_glass()


static func _refetch_lyrics(host)-> void:
	if host.music == null:
		return
	host.lyric_seq += 1
	var me = host.lyric_seq
	host.lyric_lines = []
	host.lyric_idx = -1
	if host.music_lyric != null:
		host.music_lyric.text = ""
		host.music_lyric.visible = false
		host._place_music_bar()
	var lines: Array = await host.music.fetch_lyrics(host.music.cur)
	if me != host.lyric_seq:
		return   # 期间又换歌了，这批扔掉
	host.lyric_lines = lines
	host.lyric_idx = -1
	if lines.is_empty():
		if host.music_lyric != null:
			host.music_lyric.text = "（这首歌没找到歌词）"
			host.music_lyric.visible = true
			host._place_music_bar()
		host._set_lyric_lines()
		return
	host._set_lyric_lines()
	if host.little_win != null and host.little_win.visible:
		host._tick_lyric(true)


static func _tick_lyric(host, force := false)-> void:
	if host.music == null:
		return
	var p: Vector2 = host.music.progress()
	if host.lyric_lines.is_empty():
		return
	var pos: float = p.x
	var idx = -1
	for i in host.lyric_lines.size():
		if float((host.lyric_lines[i] as Dictionary).get("t", 0.0)) <= pos + 0.06:
			idx = i
		else:
			break
	# 点亮的横坐标：句首到下一句之间按时间插值
	if host.lyr_mat != null and idx >= 0 and idx < host.lyric_lines.size():
		var t0 = float((host.lyric_lines[idx] as Dictionary).get("t", 0.0))
		var t1 = p.y
		if idx + 1 < host.lyric_lines.size():
			t1 = float((host.lyric_lines[idx + 1] as Dictionary).get("t", t1))
		var frac = clampf((pos - t0) / maxf(0.35, t1 - t0), 0.0, 1.0)
		var cut = -1.0
		if host.lyr_cur != null and host.lyr_cur.text != "":
			var tw = host.ui_font.get_string_size(host.lyr_cur.text, HORIZONTAL_ALIGNMENT_LEFT, -1, host.lyr_fs_cur).x
			cut = (host.lyr_cur.size.x - tw) * 0.5 + tw * frac
		host.lyr_mat.set_shader_parameter("cut_x", cut)
	if idx == host.lyric_idx and not force:
		return
	host.lyric_idx = idx
	var now_s = "…"
	if idx >= 0:
		now_s = str((host.lyric_lines[idx] as Dictionary).get("s", ""))
	if host.music_lyric != null:
		host.music_lyric.text = "♪ " + now_s
		host.music_lyric.visible = true
		host._place_music_bar()
	if host.little_win != null and host.little_win.visible:
		host._set_lyric_lines()


static func _tick_lyric_idle(host, delta: float)-> void:
	if host.music == null:
		return
	# 拖动：窗口不可聚焦收不到移动事件，这里每帧按鼠标位置自己挪
	host._tick_lyric_drag()
	host._tick_lyric_resize()
	# 背景色变了就换配色（只探一条透明边，截图里不会带玻璃自己）
	if host.little_win != null and host.little_win.visible and host.lyr_glass != null and host.lyr_glass.visible:
		host.lyr_grab_t += delta
		if host.lyr_grab_t >= 1.2:
			host.lyr_grab_t = 0.0
			host._probe_brightness()
	if host.music.is_playing():
		host.lyr_idle = 0.0
		if host.lyric_on and host.little_win != null and not host.little_win.visible and not host.lyric_lines.is_empty():
			host._show_lyrics()
	else:
		if host.little_win == null or not host.little_win.visible:
			return
		# 鼠标在歌词上时不自动收起，否则刚好想点锁/缩放图标时它就没了
		if host.lyr_hover:
			host.lyr_idle = 0.0
			return
		host.lyr_idle += delta
		if host.lyr_idle > 4.0:
			var keep = host._front_chat_id()
			host.lyr_hover = false
			host.little_win.visible = false
			host._refront(keep)


static func _show_music_bar(host)-> void:
	if host.music_bar == null:
		return
	host._place_music_bar()
	host.music_bar.visible = true
	host.music_bar.modulate.a = 0.0
	host.create_tween().tween_property(host.music_bar, "modulate:a", 1.0, 0.15)
	host.music_bar_hide = host.t + 6.0


static func _tick_music_bar(host, delta: float)-> void:
	if host.music_bar == null:
		return
	var playing: bool = host.music != null and host.music.is_playing()
	if not playing:
		if host.music_bar.visible and host.music_bar_hide > 0.0 and host.t > host.music_bar_hide:
			host.music_bar_hide = 0.0
			var tw = host.create_tween()
			tw.tween_property(host.music_bar, "modulate:a", 0.0, 0.3)
			tw.tween_callback(func(): host.music_bar.visible = false)
		return
	# 播放中：默认后台播放，脚底控制条只出现几秒；聊天/工具带/音乐面板
	# 打开时也让开，不跟聊天窗口抢位置。
	if host.chat_open or host.ring_open or host.music_panel_open or host.set_open:
		if host.music_bar.visible:
			host.music_bar.visible = false
		return
	if not host.music_bar.visible:
		return
	if host.music_bar_hide > 0.0 and host.t > host.music_bar_hide:
		host.music_bar_hide = 0.0
		var tw = host.create_tween()
		tw.tween_property(host.music_bar, "modulate:a", 0.0, 0.3)
		tw.tween_callback(func(): host.music_bar.visible = false)
		return
	host._place_music_bar()
	host._sync_music_btn()
	var p: Vector2 = host.music.progress()
	if p.y > 1.0:
		var nm = host.cur_song.replace(" - ", " · ")
		if nm.length() > 24:
			nm = nm.substr(0, 24) + "…"
		host.music_title.text = "♪ %d:%02d/%d:%02d  %s" % [int(p.x) / 60, int(p.x) % 60, int(p.y) / 60, int(p.y) % 60, nm]
	else:
		host.music_title.text = "♪ " + host.cur_song.replace(" - ", " · ")


static func _play_music(host)-> void:
	if host.music == null:
		return
	host._play_sfx("pop", 1.1)
	host._show_bubble("来一首…")
	host._act_once("Talk", 2.6)
	host.music.play_random()


static func _extract_song(host, txt: String)-> String:
	var re = RegEx.new()
	re.compile("《([^》]{1,24})》")
	var m = re.search(txt)
	if m != null:
		return m.get_string(1).strip_edges()
	return ""


static func _song_from_text(host, txt: String)-> String:
	var t = txt.strip_edges()
	if t == "":
		return ""
	for v in ["来一首", "放一首", "放首", "来首", "想听", "要听", "给我放", "放", "听", "唱"]:
		var i = t.find(v)
		if i < 0:
			continue
		var rest = t.substr(i + v.length()).strip_edges()
		rest = rest.lstrip("一下点儿个首 ")
		# 尾巴上的语气词、标点、"听"这些统统砍掉
		for cut in ["吧", "啊", "呀", "嘛", "哦", "呗", "，", "。", "！", "？", ",", ".", "!", "?", " ", "听", "给我", "好吗", "行吗", "行不"]:
			var j = rest.find(cut)
			if j > 0:
				rest = rest.substr(0, j)
		rest = rest.strip_edges().lstrip("《").rstrip("》").strip_edges()
		# "周杰伦的稻香" 这种把歌手前缀摘掉，只留歌名
		for who in host.music.SINGERS:
			if rest.begins_with(who + "的") and rest.length() > who.length() + 1:
				rest = rest.substr(who.length() + 1)
				break
		# "许嵩的歌""周杰伦的"这种是歌手不是歌名，交给歌手分支
		if rest.ends_with("的歌") or rest.ends_with("的"):
			return ""
		if rest.length() >= 2 and rest.length() <= 12 and not host.MUSIC_STOP_TITLE.has(rest):
			return rest
	return ""


static func _find_local_song(host, title: String, artist := "")-> Dictionary:
	if host.music == null:
		return {}
	var want = title.strip_edges()
	if want == "":
		return {}
	for e in host.music.local_files():
		var nm = str(e.get("name", ""))
		var ar = str(e.get("artist", ""))
		var ti = nm
		if nm.contains(" - "):
			ti = nm.get_slice(" - ", 1)
		var hit: bool = host.music._name_like(ti, want) or nm.contains(want)
		if not hit:
			continue
		if artist != "" and not (ar.contains(artist) or nm.contains(artist)):
			continue
		return e
	return {}


static func _pick_song(host, list: Array, title: String, artist := "")-> int:
	var best = -1
	var best_key = 99999
	for i in list.size():
		var s: Dictionary = list[i]
		var nm = str(s.get("name", ""))
		var ar = str(s.get("artist", ""))
		var key = 9999
		if host.music._name_like(nm, title) or ar.contains(title):
			key = host.music.version_rank(nm + " " + ar) * 100
			if artist != "":
				if not ar.contains(artist):
					key += 60
			elif host.music.SINGERS.has(ar.strip_edges()):
				key -= 60         # 没点名歌手时，曲库常驻这几位优先
			# 二十来秒的试听片段/铃声，别当正片
			if float(s.get("dur", 0.0)) > 0.0 and float(s.get("dur", 0.0)) < 70.0:
				key += 80
			if nm.strip_edges() == title.strip_edges():
				key -= 12
		if key < best_key:
			best_key = key
			best = i
	return best


static func _song_is_good(host, s: Dictionary, title: String, artist := "")-> bool:
	var nm = str(s.get("name", ""))
	var ar = str(s.get("artist", ""))
	var ok_artist = true if artist == "" else ar.contains(artist)
	return ok_artist and host.music._name_like(nm, title) and host.music.version_rank(nm + " " + ar) == 0 \
		and float(s.get("dur", 0.0)) >= 70.0


static func _try_music_cmd(host, txt: String)-> bool:
	if host.music == null:
		return false
	host.cmd_reply = ""
	var s = txt.strip_edges()
	# 主人拿牛牛自己说过的歌来对质："你不是稻香吗""怎么不是稻香" → 直接放那首
	if host.pending_song != "" and s.contains(host.pending_song) and (s.contains("不是") or s.contains("怎么")):
		host.cmd_reply = "《" + host.pending_song + "》这就放"
		host._play_by_title(host.pending_song, host.pending_artist)
		host._act_once("Talk", 2.6)
		host.last_music_t = host.t
		return true
	# 只认"刚放过的这首"本身，别把"给我讲个故事"这种六字句子当歌名
	if host.pending_song != "" and (s == host.pending_song or s == "《" + host.pending_song + "》") and host.t - host.last_music_t < 300.0:
		host.cmd_reply = "《" + host.pending_song + "》来啦"
		host._play_by_title(host.pending_song, host.pending_artist)
		host._act_once("Talk", 2.6)
		host.last_music_t = host.t
		return true
	# 主人说"放错了/不是这首"：有记着的歌就重放那首，否则就下一首
	if (s.contains("放错") or s.contains("不是这首") or s.contains("放的不是") or s.contains("不对")) \
			and (s.contains("放") or s.contains("这首") or s.contains("歌")):
		if host.pending_song != "":
			host.cmd_reply = "《" + host.pending_song + "》来啦"
			host._play_by_title(host.pending_song, host.pending_artist)
			host._act_once("Talk", 2.6)
			host.last_music_t = host.t
			return true
		if not host.music.playlist.is_empty():
			host.cmd_reply = "那换一首"
			host.music.next()
			host._show_bubble("那换一首")
			host.last_music_t = host.t
			return true
	if s.contains("下一首") or s.contains("换一首") or s.contains("切歌"):
		host.cmd_reply = "换一首"
		host.music.next()
		host._show_bubble("换一首～")
		host.last_music_t = host.t
		return true
	if s.contains("上一首"):
		host.cmd_reply = "回去啦"
		host.music.prev()
		host._show_bubble("回去啦")
		host.last_music_t = host.t
		return true
	if s.contains("不想听") or s.contains("暂停") or s.contains("别放了") or s.contains("不要放") or s.contains("关掉音乐") or s.contains("停一下"):
		host.cmd_reply = "安静了"
		host.music.stop()
		host._show_bubble("好，安静了")
		host.last_music_t = host.t
		return true
	if s.contains("继续放") or s.contains("接着放"):
		host.cmd_reply = "接着放"
		host.music.toggle_pause()
		host.last_music_t = host.t
		return true
	var music_ask = s.contains("放") or s.contains("唱") or s.contains("来一首") or s.contains("来首") \
		or s.contains("点歌") or s.contains("音乐") or s.contains("歌") or s.contains("要听") or s.contains("想听")
	if music_ask:
		# 1) 这句话里点名的歌：《X》，或"放退后听"这种直接捞
		var title = host._extract_song(txt)
		var artist = ""
		for who in host.music.SINGERS:
			if s.contains(who):
				artist = who
				break
		if title == "":
			title = host._song_from_text(s)
		if title == "" and not host.music.playlist.is_empty():
			for one in host.music.playlist:
				var nm = str((one as Dictionary).get("name", ""))
				if nm.length() >= 2 and s.contains(nm):
					title = nm
					if artist == "":
						artist = str((one as Dictionary).get("artist", ""))
					break
		# 2) 自己没点名，就用牛牛刚说过的那首（"《稻香》吧" → "你唱两句"）
		if title == "":
			title = host.pending_song
			if artist == "":
				artist = host.pending_artist
		if title != "":
			host.cmd_reply = "《" + title + "》来啦"
			host._play_by_title(title, artist)
			host._act_once("Talk", 2.6)
			host.last_music_t = host.t
			return true
		if artist != "":
			host.cmd_reply = "放" + artist + "的"
			host._show_bubble("放" + artist + "的～")
			host.pending_artist = artist
			host.pending_song = ""
			host.music.play_random(artist)
			host._act_once("Talk", 2.6)
			host.last_music_t = host.t
			return true
		if s.contains("来一首歌") or s.contains("放首歌") or s.contains("随便放") or s.contains("听点歌") or s.contains("推荐一首"):
			host.cmd_reply = "随便挑一首"
			host._show_bubble("随便挑一首～")
			host.music.play_random()
			host._act_once("Talk", 2.6)
			host.last_music_t = host.t
			return true
		# 没点名具体歌名就不乱放，交给聊天去回答
		return false
	return false


static func _lyric_preset_key(host, sz: Vector2i)-> String:
	if sz.x <= 560:
		return "s"
	if sz.x >= 760:
		return "l"
	return "m"


static func _set_lyric_preset(host, key: String)-> void:
	var preset = {
		"s": Vector2i(520, 118),
		"m": Vector2i(640, 130),
		"l": Vector2i(860, 170),
	}
	var sz: Vector2i = preset.get(key, Vector2i(640, 130))
	host.lyr_size = sz
	if host.little_win:
		host.little_win.size = host.lyr_size
		host._place_lyric_win()
		host._apply_lyric_scale()
		host._set_lyric_lines()
		if host.little_win.visible:
			host._grab_backdrop()
	host._sync_settings()
	host._save_cfg()


static func _localize_music(host)-> void:
	if host.music_panel == null:
		return
	var zh = {
		"♪ 牛牛的音乐": "♪ NiuNiu's Music",
		"只要原版": "Originals only", "本地曲库": "Local library",
		"收起": "Close", "搜索": "Search", "删除": "Delete", "存": "Save",
		"搜歌，或点「本地曲库」放已下载的": "Search, or open Local library",
	}
	var tr = {}
	if host.lang == "en":
		tr = zh
	else:
		for k in zh:
			tr[str(zh[k])] = str(k)
	for n in host.music_panel.find_children("*", "", true, false):
		if n is Label or n is Button:
			var txt = ""
			if n is Button:
				txt = (n as Button).text
			else:
				txt = (n as Label).text
			if tr.has(txt):
				var nt: String = str(tr[txt])
				if n is Button:
					(n as Button).text = nt
				else:
					(n as Label).text = nt
	if host.music_search:
		host.music_search.placeholder_text = host._t("搜歌名 / 歌手", "Search song / artist")
	if host.music_page_label:
		host._update_music_pager()


static func _debug_songtest(host)-> void:
	host._open_chat()
	host.pending_song = ""
	host.pending_artist = ""
	host.last_music_t = -999.0
	await host.get_tree().create_timer(0.5).timeout
	var t1 = "我在打王者，给我放退后听"
	host._append_chat("你", t1, Color(0.78, 0.84, 0.96))
	print("[自测] 指令1=", host._try_music_cmd(t1), " 回复=", host.cmd_reply)
	await host.get_tree().create_timer(9.0).timeout
	print("[自测] 播1 = ", host.cur_song, " playing=", host.music.is_playing())
	var t2 = "退后"
	host._append_chat("你", t2, Color(0.78, 0.84, 0.96))
	print("[自测] 指令2=", host._try_music_cmd(t2), " 回复=", host.cmd_reply)
	await host.get_tree().create_timer(7.0).timeout
	print("[自测] 播2 = ", host.cur_song, " playing=", host.music.is_playing())
	var t3 = "我要听退后"
	host._append_chat("你", t3, Color(0.78, 0.84, 0.96))
	print("[自测] 指令3=", host._try_music_cmd(t3), " 回复=", host.cmd_reply)
	await host.get_tree().create_timer(7.0).timeout
	print("[自测] 播3 = ", host.cur_song, " playing=", host.music.is_playing())

static func _music_note(host, msg: String)-> void:
	if host.music_status:
		host.music_status.text = msg


static func _sync_music_btn(host)-> void:
	if host.music_play_btn and host.music:
		host.music_play_btn.text = "❚❚" if host.music.is_playing() else "▶"


static func _music_surface(host, sk: Dictionary)-> Color:
	var c: Color = (sk["card"] as Color).lerp(sk["card2"] as Color, 0.45)
	return c.darkened(0.10)


static func _music_row_color(host, sk: Dictionary)-> Color:
	return host._music_surface(sk).lightened(0.05)


static func _music_page_count(host)-> int:
	return maxi(1, int(ceil(float(host.music_page_data.size()) / float(host.music_page_size))))



static func _lyr_win_hit_lock(host, p: Vector2) -> bool:
	return host.lyr_lock_btn != null and host.lyr_lock_btn.visible and host.lyr_lock_btn.get_rect().has_point(p)
