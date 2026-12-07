extends RefCounted

# 从 main.gd 成组搬出（2026-12-06），逐函数包装回主脚本，行为不变。

static func _parse_flags(host)-> void:
	for a in OS.get_cmdline_user_args():
		if a == "--noshadow":
			host.no_shadow = true
		elif a == "--nonormal":
			host.no_normal = true
		elif a == "--flat":
			host.flat_mat = true
		elif a == "--unlit":
			host.unlit = true
		elif a.begins_with("--send="):
			host.send_text = a.substr(7)
		elif a == "--nomip":
			host.no_mip = true
		elif a == "--blinkhold":
			host.dbg_blink_hold = true
		elif a == "--scrolltop":
			host.dbg_scrolltop = true
		elif a.begins_with("--lit="):
			var ps = a.substr(6).split(",")
			if ps.size() == 4:
				host.lit_override = Vector4(float(ps[0]), float(ps[1]), float(ps[2]), float(ps[3]))
		elif a.begins_with("--shot="):
			host.dbg_shot = a.substr(7)
		elif a.begins_with("--open="):
			host.dbg_open = a.substr(7)
		elif a.begins_with("--skin="):
			host.dbg_skin = a.substr(7)
		elif a.begins_with("--lang="):
			host.dbg_lang = a.substr(7)
		elif a.begins_with("--meshy-test="):
			host.meshy_test_path = a.substr(13)
		elif a.begins_with("--meshy-out="):
			host.meshy_test_out = a.substr(12)
		elif a.begins_with("--meshy-mode="):
			host.meshy_test_mode = a.substr(13)
		elif a == "--stickertest":
			host.dbg_sticker_test = true
		elif a.begins_with("--stickershot="):
			host.dbg_sticker_shot = a.substr(14)


static func _other_alive(host)-> bool:
	if not FileAccess.file_exists(host.ALIVE_PATH):
		return false
	var f = FileAccess.open(host.ALIVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var pid = int(f.get_line().strip_edges())
	var ts = float(f.get_line().strip_edges())
	f.close()
	if pid <= 0 or pid == OS.get_process_id():
		return false
	if Time.get_unix_time_from_system() - ts > 30.0:
		return false
	# 注意：OS.is_process_running() 对别的进程会误报 false，
	# 所以用 tasklist 真查这个 PID 还在不在。
	return host._pid_alive(pid)


static func _pid_alive(host, pid: int)-> bool:
	if OS.get_name() != "Windows":
		return false
	var out = []
	# 用 CSV 输出判断，避免依赖中文/英文系统的提示文案
	OS.execute("tasklist", ["/FI", "PID eq %d" % pid, "/NH", "/FO", "CSV"], out, false)
	var s = ""
	for line in out:
		s += str(line)
	if s.strip_edges() == "":
		return false
	# CSV 第二列就是 PID，形如 "...","23700","..."
	return s.contains(",\"%d\"," % pid) or s.contains(",%d," % pid)


static func _write_alive(host)-> void:
	var f = FileAccess.open(host.ALIVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_line(str(OS.get_process_id()))
	f.store_line(str(Time.get_unix_time_from_system()))
	f.close()


static func _fix_texture_filter(host)-> void:
	for mi in host.model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat: Material = mi.mesh.surface_get_material(i)
			if mat == null:
				continue
			var m = mat.duplicate() as BaseMaterial3D
			if m == null:
				continue
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR if host.mobile_mode else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			if m is StandardMaterial3D:
				var sm = m as StandardMaterial3D
				sm.metallic = 0.0
				sm.roughness = 0.74 if host.mobile_mode else 1.0
				sm.albedo_texture = host._soft_fur_texture(sm.albedo_texture, 2048 if host.mobile_mode else 512)
				if host.mobile_mode:
					# 整屏主角保留一点毛丝方向，但压掉原贴图里的高频黑点，避免看起来“脏/粗糙”。
					if sm.normal_texture != null:
						sm.normal_texture = host._soft_fur_texture(sm.normal_texture, 1024)
						sm.normal_scale = 0.16
						sm.normal_enabled = false
					sm.rim_enabled = true
					sm.rim = 0.36
					sm.rim_tint = 0.32
					sm.albedo_color = Color(0.99, 0.98, 0.95, 1.0)
				else:
					sm.normal_enabled = false
			if host.unlit:
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.set_surface_override_material(i, m)


static func _compute_aabb(host)-> AABB:
	var res = AABB()
	var first = true
	for n in host.model.find_children("*", "MeshInstance3D", true, false):
		var mi = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf = host.rig.global_transform.affine_inverse() * mi.global_transform
		var b: AABB = xf * mi.mesh.get_aabb()
		if first:
			res = b
			first = false
		else:
			res = res.merge(b)
	return res


static func _calc_feet_px(host)-> float:
	var vp = host.get_viewport().get_visible_rect().size
	var feet = host.rig.global_transform * Vector3(0, host.body_aabb.position.y, 0)
	return host.cam.unproject_position(feet).y * (float(DisplayServer.window_get_size().y) / vp.y)


static func _add_quilt(host)-> void:
	host.quilt = host.NiuModelController.create_quilt()
	if host.quilt != null:
		host.rig.add_child(host.quilt)


static func _add_lids(host)-> void:
	var tex = load("res://lid_skin.png") as Texture2D
	if tex == null:
		push_warning("眼皮贴图读取失败")
		return
	host.lid_layer = CanvasLayer.new()
	host.lid_layer.layer = 0   # 0 = 盖在 3D 上、仍在 UI 的 CanvasLayer 下面
	host.add_child(host.lid_layer)
	for k in 2:
		var tr = TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.visible = false
		host.lid_layer.add_child(tr)
		host.lid_rects.append(tr)


static func _apply_lids(host, amount: float)-> void:
	if host.lid_rects.is_empty() or host.cam == null:
		return
	host.lid_amt = lerpf(host.lid_amt, amount, 0.5)
	var vp = host.get_viewport().get_visible_rect().size
	var base = 0.150 / 2.32 * vp.y      # 世界 0.132 对应的屏幕像素
	for k in 2:
		var tr: TextureRect = host.lid_rects[k]
		if host.lid_amt < 0.02:
			tr.visible = false
			continue
		tr.visible = true
		var eye_world: Vector3 = host._eye_world_pos(k)
		var sp: Vector2 = host.cam.unproject_position(eye_world)
		# 眼皮是屏幕空间贴片，不参与 3D 遮挡；转到侧面/后背时必须按眼睛朝向手动隐藏，
		# 否则牛牛背对镜头时还会凭空眨眼。
		var to_cam: Vector3 = host.cam.global_position - eye_world
		if host.model.global_transform.basis.z.dot(to_cam.normalized()) < 0.18:
			tr.visible = false
			continue
		# 睁→闭：高度从 0.16 长到 0.61 左右，宽度略放大；
		# 之前的 1.35 宽 × 0.95 高太大，盖上像两块大胶布；现在按眼窝大小收一圈。
		var sleeping: bool = host.state == host.S.SLEEP
		var hh: float = base * (0.16 + 0.45 * host.lid_amt)
		var ww: float = base * (0.46 + 0.26 * host.lid_amt)
		var y_lift: float = base * 0.02
		if sleeping:
			# 睡着后头是侧倒/前倾的；只保留比眼窝略大一点的椭圆，
			# 不再用 1.0×1.1 的大贴片压到鼻梁上。
			hh = base * 0.56
			ww = base * 0.64
			y_lift = -base * 0.02
		tr.size = Vector2(ww, hh)
		tr.position = sp - Vector2(ww, hh) * 0.5 + Vector2(0, y_lift)
		tr.modulate.a = clampf(host.lid_amt * 1.8, 0.0, 1.0)


static func _release(host)-> void:
	if host.state == host.S.DRAG:
		host.state = host.S.FALL
		host.fall_v = 0.0
		host.NiuWindowGuard.set_position(
			DisplayServer.window_get_position() + Vector2i(int(clampf(host.drag_vel * 3.0, -80, 80)), 0)
		)
		host.drag_vel = 0.0
		print("[互动] 松手，自由下落")


static func _land(host, power: float)-> void:
	host.state = host.S.IDLE
	host.fall_v = 0.0
	host.idle_clock = 0.0
	var k = clampf(0.74 - power * 0.1, 0.48, 0.76)
	host.act_pos.y = 0.0
	var tw = host.create_tween()
	tw.tween_property(host, "act_squash", k, 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(host, "act_squash", 1.0, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


static func _act_once(host, name: String, dur: float)-> void:
	if host.anim == null or not host.anim.has_animation(name):
		return
	host.clip = name
	host.anim.play(name, 0.18)
	var an = host.anim.get_animation(name)
	if an and an.loop_mode == Animation.LOOP_NONE:
		# 一次性动画播完就停最后一帧，别让锁时长超过它导致"卡姿态"
		host.oneshot_until = host.t + minf(dur, an.length)
	else:
		host.oneshot_until = host.t + dur


static func _look_around(host)-> void:
	var tw = host.create_tween()
	tw.tween_property(host, "act_rot:y", 15.0 * host.MODEL_FACING, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(host, "act_rot:y", -15.0 * host.MODEL_FACING, 0.6)
	tw.tween_property(host, "act_rot:y", 0.0, 0.35)


static func _greet_line(host)-> String:
	var h = host._hour()
	if host.buddy_days > 1 and randf() < 0.5:
		return "第 %d 天见面啦～" % host.buddy_days
	if h < 5:
		return "还没睡？哞…"
	if h < 10:
		return "早上好！"
	if h < 12:
		return "上午好～"
	if h < 14:
		return "午饭吃了吗"
	if h < 18:
		return "下午好，别太累"
	if h < 23:
		return "晚上好～"
	return "该睡啦"


static func _bump_buddy_day(host)-> void:
	var d = Time.get_date_string_from_system()
	if host.last_day != d:
		if host.last_day != "":
			host.buddy_days += 1
		host.last_day = d
		host.pet_today = 0
		host._save_cfg()


static func _hit_local(host, vpos: Vector2):
	if host.body_aabb.size == Vector3.ZERO:
		return null
	var from = host.cam.project_ray_origin(vpos)
	var dir = host.cam.project_ray_normal(vpos)
	var inv = host.rig.global_transform.affine_inverse()
	return host.body_aabb.grow(0.04).intersects_ray(inv * from, (inv.basis * dir).normalized())


static func _part_at(host, pos: Vector2)-> String:
	var hp: Variant = host._hit_local(pos)
	if hp == null:
		return "belly"
	var v: Vector3 = hp
	if v.y > 0.30:
		return "head"
	if v.y < -0.62:
		return "feet"
	# 相机在正面，射线打不到背后的尾巴（z 为负），这条基本只做兜底
	if v.z < -0.18:
		return "tail"
	return "belly"


static func _spin(host)-> void:
	host.idle_clock = 0.0
	host._show_bubble("看我转圈！")
	var tw = host.create_tween()
	tw.tween_property(host, "act_rot:y", 360.0 * host.MODEL_FACING, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(host, "act_pos:y", 0.16, 0.35).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_property(host, "act_pos:y", 0.0, 0.4).set_trans(Tween.TRANS_BOUNCE)
	tw.chain().tween_callback(func(): host.act_rot.y = 0.0)


static func _accept_rect(host)-> Rect2:
	var r = host._body_window_rect()
	if host.bubble and host.bubble.visible:
		r = r.merge(host._ui_rect(host.bubble))
	if host.ring_open:
		var vp = host.get_viewport().get_visible_rect().size
		var k = Vector2(DisplayServer.window_get_size()) / vp
		r = r.merge(Rect2(host.ring_rect.position * k, host.ring_rect.size * k))
	if host.set_open and host.set_panel and host.set_panel.visible and host.set_panel.get_parent() == host.ui:
		r = r.merge(host._ui_rect(host.set_panel))
	if host.music_bar != null and host.music_bar.visible:
		r = r.merge(host._ui_rect(host.music_bar))
	# SetWindowRgn 会把窗口裁成这个矩形。头会随呼吸/说话/起跳/唱歌上下动，
	# 以前只留 4px，头顶正好被裁出一条平线；这里给头顶多留一段。
	r = r.grow(38.0)
	r.position.y -= 56.0
	r.size.y += 56.0
	return r


static func _ui_rect(host, c: Control)-> Rect2:
	var vp = host.get_viewport().get_visible_rect().size
	var k = Vector2(DisplayServer.window_get_size()) / vp
	return Rect2(c.position * k, c.size * k)


static func _zoom_next(host, dir: int)-> void:
	var i = 0
	var best = INF
	for idx in host.zoom_steps.size():
		var d: float = absf(float(host.zoom_steps[idx]) - host.zoom)
		if d < best:
			best = d
			i = idx
	host._set_zoom(float(host.zoom_steps[clampi(i + dir, 0, host.zoom_steps.size() - 1)]))


static func _setup_mobile_window(host)-> void:
	var win: Window = host.get_window()
	win.content_scale_size = Vector2i(540, 960)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if OS.has_feature("mobile"):
		win.mode = Window.MODE_FULLSCREEN
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	else:
		win.mode = Window.MODE_WINDOWED
		win.size = Vector2i(540, 960)
		win.transparent_bg = false
		win.borderless = false
	host.get_viewport().transparent_bg = false
	RenderingServer.set_default_clear_color(Color("#F7F4EE"))
	# 手机版没有桌面窗口可以走，锁定原地，避免旧配置把牛牛拉去“溜达”。
	host.locked = true
	host.follow_mouse = false
	host.peek_on = false


static func _apply_zoom(host, keep_bottom: bool)-> void:
	if host.zoom_busy:
		return                       # 连续滚轮时别叠加，等上一次改完窗口再算
	host.zoom_busy = true
	var old_size = DisplayServer.window_get_size()
	var old_pos = DisplayServer.window_get_position()
	var new_size = Vector2i(int(host.base_size.x * host.zoom), int(host.base_size.y * host.zoom))
	var bottom = old_pos.y + old_size.y
	host.NiuWindowGuard.set_size(new_size)
	var ny = bottom - new_size.y if keep_bottom else old_pos.y
	host.NiuWindowGuard.set_position(Vector2i(old_pos.x - (new_size.x - old_size.x) / 2, ny))
	# 等窗口真的画完一帧，视口尺寸才更新，否则 host.feet_px 会按旧尺寸算偏。
	# 用 process_frame 而不是 frame_post_draw：窗口被挪到屏幕外/最小化时不渲染，等 post_draw 会一直挂住。
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	host.feet_px = host._calc_feet_px()
	host._snap_on_screen()
	# 缩放窗口时把面板也重新铺一遍，不然面板还停在旧尺寸上
	if host.music_panel != null and host.music_panel.visible:
		host._place_music_panel()
	if host.music_bar != null and host.music_bar.visible:
		host._place_music_bar()
	host.zoom_busy = false


static func _build_ui(host)-> void:
	host.ui_font = SystemFont.new()
	host.ui_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "SimHei", "Noto Sans CJK SC"])

	host.bubble = PanelContainer.new()
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.11, 0.88)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	sb.set_border_width_all(1)
	sb.border_color = Color(1, 1, 1, 0.12)
	host.bubble.add_theme_stylebox_override("panel", sb)
	host.bubble_label = Label.new()
	host.bubble_label.add_theme_font_override("font", host.ui_font)
	host.bubble_label.add_theme_font_size_override("font_size", 16)
	host.bubble_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	host.bubble.add_child(host.bubble_label)
	host.bubble.visible = false
	host.bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.ui.add_child(host.bubble)

	host.menu = PanelContainer.new()
	var mb = StyleBoxFlat.new()
	mb.bg_color = Color(0.09, 0.1, 0.13, 0.96)
	mb.set_corner_radius_all(12)
	mb.content_margin_left = 8
	mb.content_margin_right = 8
	mb.content_margin_top = 8
	mb.content_margin_bottom = 8
	mb.set_border_width_all(1)
	mb.border_color = Color(1, 1, 1, 0.1)
	host.menu.add_theme_stylebox_override("panel", mb)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	host.menu.add_child(vb)

	var items = [
		["⚙ 设置…", func(): host._toggle_set(true), "settings"],
		["♪ 音乐…", func(): host._open_music_panel(), "music"],
		["跟我聊天…", func(): host._open_chat(), "chat"],
		["📔 日记本…", func(): _open_diary(host), "diary"],
		["画一张…", func(): host._start_draw_prompt(), "draw"],
		["Meshy 解密…", func(): host._open_meshy_tool(), "meshy"],
		["说句话", func(): host._show_bubble(host.LINES_IDLE.pick_random()), "say"],
		["跟着鼠标走：关", func(): host._toggle_follow(), "follow"],
		["锁定位置：关", func(): host._toggle_lock(), "lock"],
		["声音：开", func(): host._toggle_sound(), "sound"],
		["睡一会儿 / 叫醒", func(): host._toggle_sleep(), "sleep"],
		["置顶：开", func(): host._toggle_on_top(), "ontop"],
		["鼠标穿透：开", func(): host._toggle_passthrough(), "pass"],
		["回到右下角", func(): host._go_home(), "home"],
		["退出", func(): host._quit(), "quit"],
	]
	for it in items:
		var b = Button.new()
		b.text = it[0]
		b.name = "mi_" + str(it[2])
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(156, 30)
		b.add_theme_font_override("font", host.ui_font)
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", Color(0.86, 0.89, 0.94))
		b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
		var hb = StyleBoxFlat.new()
		hb.bg_color = Color(0.3, 0.5, 1.0, 0.28)
		hb.set_corner_radius_all(7)
		b.add_theme_stylebox_override("hover", hb)
		var pb2 = StyleBoxFlat.new()
		pb2.bg_color = Color(1, 1, 1, 0.06)
		pb2.set_corner_radius_all(7)
		b.add_theme_stylebox_override("pressed", pb2)
		b.pressed.connect(it[1])
		b.pressed.connect(host._close_menu)
		vb.add_child(b)
	host.menu.visible = false
	host.ui.add_child(host.menu)
	host._build_chat_ui()
	host._build_settings_ui()
	host._build_music_bar()
	host._build_lyric_ui()
	host._build_music_panel()
	host.music_panel.visible = false
	host.music_panel_open = false
	host._apply_pet_theme()
	host._refresh_menu_text()


static func _open_diary(host) -> void:
	if host.diary_win != null and is_instance_valid(host.diary_win):
		host.diary_win.queue_free()
		host.diary_win = null
	var win := Window.new()
	win.title = "牛牛的日记"
	win.size = Vector2i(660, 710)
	win.min_size = Vector2i(520, 540)
	win.transparent_bg = true
	win.borderless = true
	win.visible = false
	win.set_flag(Window.FLAG_RESIZE_DISABLED, true)
	win.close_requested.connect(func(): win.hide())
	var ink := Color8(76, 64, 50)
	var muted := Color8(146, 131, 111)
	var sage := Color8(104, 137, 116)
	var sage_bg := Color8(228, 238, 230)
	var line := Color8(232, 221, 205)
	var accent := Color8(190, 146, 101)
	var paper := Color8(252, 248, 240)
	var card_bg := Color8(255, 253, 249)

	var root := MarginContainer.new()
	win.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 12)
	root.add_theme_constant_override("margin_right", 12)
	root.add_theme_constant_override("margin_top", 12)
	root.add_theme_constant_override("margin_bottom", 12)
	var paper_panel := PanelContainer.new()
	var pp := StyleBoxFlat.new()
	pp.bg_color = paper
	pp.set_corner_radius_all(18)
	pp.border_width_left = 1
	pp.border_width_top = 1
	pp.border_width_right = 1
	pp.border_width_bottom = 1
	pp.border_color = Color8(236, 227, 212)
	pp.shadow_color = Color(0.25, 0.18, 0.10, 0.18)
	pp.shadow_size = 10
	pp.shadow_offset = Vector2(0, 3)
	paper_panel.add_theme_stylebox_override("panel", pp)
	paper_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(paper_panel)
	var content := MarginContainer.new()
	content.add_theme_constant_override("margin_left", 26)
	content.add_theme_constant_override("margin_right", 26)
	content.add_theme_constant_override("margin_top", 22)
	content.add_theme_constant_override("margin_bottom", 18)
	paper_panel.add_child(content)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	content.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	head.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			win.start_drag()
	)
	vb.add_child(head)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(42, 42)
	var badge_s := StyleBoxFlat.new()
	badge_s.bg_color = accent
	badge_s.set_corner_radius_all(12)
	badge_s.content_margin_left = 6
	badge_s.content_margin_right = 6
	badge_s.content_margin_top = 3
	badge_s.content_margin_bottom = 3
	badge.add_theme_stylebox_override("panel", badge_s)
	var bl := Label.new()
	bl.text = "牛"
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bl.add_theme_font_override("font", host.ui_font)
	bl.add_theme_font_size_override("font_size", 18)
	bl.add_theme_color_override("font_color", Color8(255, 252, 246))
	badge.add_child(bl)
	head.add_child(badge)
	var tt := VBoxContainer.new()
	tt.add_theme_constant_override("separation", 2)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tt)
	var title := Label.new()
	title.text = "牛牛的日记"
	title.add_theme_font_override("font", host.ui_font)
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", ink)
	tt.add_child(title)
	var sub := Label.new()
	sub.text = "每天的小事，牛牛都替你记着"
	sub.add_theme_font_override("font", host.ui_font)
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", muted)
	tt.add_child(sub)
	var close := Button.new()
	close.text = "✕"
	close.flat = true
	close.custom_minimum_size = Vector2(34, 34)
	close.add_theme_font_override("font", host.ui_font)
	close.add_theme_font_size_override("font_size", 17)
	close.add_theme_color_override("font_color", muted)
	close.add_theme_color_override("font_hover_color", ink)
	var close_hover := StyleBoxFlat.new()
	close_hover.bg_color = Color8(241, 232, 218)
	close_hover.set_corner_radius_all(9)
	close.add_theme_stylebox_override("hover", close_hover)
	close.pressed.connect(func(): win.hide())
	head.add_child(close)

	var sep := HSeparator.new()
	var sep_s := StyleBoxLine.new()
	sep_s.color = line
	sep_s.thickness = 1
	sep.add_theme_stylebox_override("separator", sep_s)
	vb.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	var vbar := scroll.get_v_scroll_bar()
	vbar.custom_minimum_size = Vector2(8, 0)
	var off := StyleBoxFlat.new()
	off.bg_color = Color(0, 0, 0, 0)
	vbar.add_theme_stylebox_override("scroll", off)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color8(187, 166, 137, 160)
	grab.set_corner_radius_all(4)
	grab.content_margin_left = 2
	grab.content_margin_right = 2
	vbar.add_theme_stylebox_override("grabber", grab)
	var grab_h := StyleBoxFlat.new()
	grab_h.bg_color = accent
	grab_h.set_corner_radius_all(4)
	grab_h.content_margin_left = 2
	grab_h.content_margin_right = 2
	vbar.add_theme_stylebox_override("grabber_highlight", grab_h)
	vbar.add_theme_stylebox_override("grabber_pressed", grab_h)

	var entries: Array = []
	var path := ProjectSettings.globalize_path("user://data/diary/diary.jsonl")
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			while not f.eof_reached():
				var ln := f.get_line().strip_edges()
				if ln == "":
					continue
				var d = JSON.parse_string(ln)
				if d is Dictionary and str(d.get("text", "")).strip_edges() != "":
					entries.append(d)
			f.close()
	if entries.is_empty():
		var empty := CenterContainer.new()
		empty.custom_minimum_size = Vector2(0, 300)
		var ev := VBoxContainer.new()
		ev.add_theme_constant_override("separation", 8)
		empty.add_child(ev)
		var eicon := Label.new()
		eicon.text = "📔"
		eicon.add_theme_font_size_override("font_size", 38)
		eicon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ev.add_child(eicon)
		var et := Label.new()
		et.text = "还没有日记"
		et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		et.add_theme_font_override("font", host.ui_font)
		et.add_theme_font_size_override("font_size", 17)
		et.add_theme_color_override("font_color", ink)
		ev.add_child(et)
		var es := Label.new()
		es.text = "牛牛正在攒第一篇，过一会儿再来翻翻～"
		es.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		es.add_theme_font_override("font", host.ui_font)
		es.add_theme_font_size_override("font_size", 13)
		es.add_theme_color_override("font_color", muted)
		ev.add_child(es)
		list.add_child(empty)
	else:
		var start := maxi(0, entries.size() - 12)
		for i in range(entries.size() - 1, start - 1, -1):
			var e = entries[i]
			var card := PanelContainer.new()
			var cs := StyleBoxFlat.new()
			cs.bg_color = card_bg
			cs.set_corner_radius_all(12)
			cs.border_width_left = 4
			cs.border_color = accent
			cs.content_margin_left = 17
			cs.content_margin_right = 16
			cs.content_margin_top = 13
			cs.content_margin_bottom = 13
			cs.shadow_color = Color(0.25, 0.18, 0.10, 0.05)
			cs.shadow_size = 2
			cs.shadow_offset = Vector2(0, 1)
			card.add_theme_stylebox_override("panel", cs)
			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 7)
			card.add_child(cv)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			cv.add_child(row)
			var pill := PanelContainer.new()
			var ps := StyleBoxFlat.new()
			ps.bg_color = sage_bg
			ps.set_corner_radius_all(8)
			ps.content_margin_left = 8
			ps.content_margin_right = 8
			ps.content_margin_top = 2
			ps.content_margin_bottom = 2
			pill.add_theme_stylebox_override("panel", ps)
			var dl := Label.new()
			dl.text = _diary_day_label(str(e.get("date", "")))
			dl.add_theme_font_override("font", host.ui_font)
			dl.add_theme_font_size_override("font_size", 11)
			dl.add_theme_color_override("font_color", sage)
			pill.add_child(dl)
			row.add_child(pill)
			var tm := Label.new()
			tm.text = str(e.get("time", ""))
			tm.add_theme_font_override("font", host.ui_font)
			tm.add_theme_font_size_override("font_size", 11)
			tm.add_theme_color_override("font_color", muted)
			row.add_child(tm)
			var body := RichTextLabel.new()
			body.bbcode_enabled = false
			body.fit_content = true
			body.scroll_active = false
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			body.add_theme_font_override("normal_font", host.ui_font)
			body.add_theme_font_size_override("normal_font_size", 16)
			body.add_theme_color_override("default_color", ink)
			body.add_theme_constant_override("line_separation", 6)
			body.text = str(e.get("text", ""))
			cv.add_child(body)
			var sign := Label.new()
			sign.text = "—— 牛牛"
			sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			sign.add_theme_font_override("font", host.ui_font)
			sign.add_theme_font_size_override("font_size", 11)
			sign.add_theme_color_override("font_color", Color8(168, 151, 128))
			cv.add_child(sign)
			list.add_child(card)

	var foot := Label.new()
	foot.text = "最近 12 篇 · 牛牛会自己记着"
	foot.add_theme_font_override("font", host.ui_font)
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", muted)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(foot)

	host.diary_win = win
	# 只有一篇时别把窗口撑成 710 高，底部会留一大块空纸；按篇数自适应。
	var win_h := 570 if entries.size() <= 1 else (640 if entries.size() == 2 else 710)
	win.size = Vector2i(660, win_h)
	win.min_size = Vector2i(520, 520)
	host.add_child(win)
	var scr := DisplayServer.screen_get_usable_rect()
	win.position = scr.position + (scr.size - win.size) / 2
	win.mode = Window.MODE_WINDOWED
	win.always_on_top = true
	win.visible = true
	win.grab_focus()


static func _diary_day_label(d: String) -> String:
	var parts := d.split("-")
	if parts.size() >= 3:
		return "%d月%d日" % [int(parts[1]), int(parts[2])]
	return d


static func _kiss(host)-> void:
	host.affinity = clampi(host.affinity + 2, 0, 100)
	host._refresh_menu_text()
	host._save_cfg()
	host._show_bubble(["mua～", "亲亲！", "最喜欢你了", "哞～❤"][randi() % 4])
	host._play_sfx("kiss", 1.0)
	host._pop_hearts(4)
	host._emoji("💗", 2, Color(1.0, 0.55, 0.7), 24)
	host._act_once("Happy", 1.4)
	var tw = host.create_tween()
	tw.tween_property(host, "act_pos:y", 0.10, 0.14).set_trans(Tween.TRANS_SINE)
	tw.tween_property(host, "act_pos:y", 0.0, 0.30).set_trans(Tween.TRANS_BOUNCE)


static func _row_btn(host, i: int)-> Button:
	if host.music_list_box == null or i < 0 or i >= host.music_list_box.get_child_count():
		return null
	var r = host.music_list_box.get_child(i)
	if r == null or r.get_child_count() == 0:
		return null
	return r.get_child(0) as Button


static func _lyr_line(host, fs: int, col: Color, shadow := true)-> Label:
	var l = Label.new()
	l.text = ""
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", host.ui_font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if shadow:
		# 投影：压在浅色壁纸、网页、游戏画面上都得看得清
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.60))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 2)
		l.add_theme_constant_override("shadow_outline_size", 5)
	return l


static func _lyr_grip_hit(host, p: Vector2)-> bool:
	if host.lyr_resize_grip == null or not host.lyr_resize_grip.visible or host.lyr_locked:
		return false
	return host.lyr_resize_grip.get_rect().grow(4.0).has_point(p)


static func _layout_glass(host)-> void:
	if host.lyr_glass == null or host.little_win == null:
		return
	var win_w = maxf(1.0, float(host.little_win.size.x))
	var win_h = maxf(1.0, float(host.little_win.size.y))
	var w = 0.0
	if host.lyr_cur != null and host.lyr_cur.text != "":
		w = maxf(w, host.ui_font.get_string_size(host.lyr_cur.text, HORIZONTAL_ALIGNMENT_LEFT, -1, host.lyr_fs_cur).x)
	for l in [host.lyr_prev, host.lyr_next]:
		if l != null and (l as Label).text != "":
			w = maxf(w, host.ui_font.get_string_size((l as Label).text, HORIZONTAL_ALIGNMENT_LEFT, -1, host.lyr_fs_near).x)
	if w <= 0.0:
		host.lyr_glass.visible = false
		if host.lyr_lock_btn:
			host.lyr_lock_btn.visible = false
		if host.lyr_resize_grip:
			host.lyr_resize_grip.visible = false
		return
	var rows = maxi(1, ceili(w / maxf(80.0, win_w - 60.0)))
	var gw = maxf(220.0, win_w - 24.0)
	var gh = clampf(float(host.lyr_fs_cur) * 3.9 + float(rows - 1) * float(host.lyr_fs_cur) * 1.42, 92.0, win_h - 12.0)
	var m = host.lyr_glass.material as ShaderMaterial
	if m != null:
		m.set_shader_parameter("sz", Vector2(gw, gh))
		m.set_shader_parameter("rad", clampf(gh * 0.26, 16.0, 40.0))
	host.lyr_glass.position = Vector2((win_w - gw) * 0.5, (win_h - gh) * 0.5)
	host.lyr_glass.size = Vector2(gw, gh)
	host.lyr_glass.visible = true
	# 控件贴着玻璃片右上/右下，不飘在透明 window 的边缘。
	if host.lyr_lock_btn:
		host.lyr_lock_btn.visible = true
		host.lyr_lock_btn.position = host.lyr_glass.position + Vector2(host.lyr_glass.size.x - 34.0, 4.0)
		host.lyr_lock_btn.size = Vector2(28, 28)
	if host.lyr_resize_grip:
		host.lyr_resize_grip.visible = not host.lyr_locked
		host.lyr_resize_grip.position = host.lyr_glass.position + host.lyr_glass.size - Vector2(28.0, 28.0)
		host.lyr_resize_grip.size = Vector2(24, 24)


static func _float_zzz(host)-> void:
	if host.ui == null:
		return
	var head = host.rig.global_transform * Vector3(0.10, 0.72, 0.0)
	var sp = host.cam.unproject_position(head)
	var l = Label.new()
	l.text = "z"
	l.add_theme_font_override("font", host.ui_font)
	l.add_theme_font_size_override("font_size", 15 if randf() < 0.5 else 20)
	l.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.75))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = sp + Vector2(randf_range(-6, 16), -8)
	host.ui.add_child(l)
	var tw = host.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - randf_range(26, 42), 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "position:x", l.position.x + randf_range(-14, 14), 1.8)
	tw.tween_property(l, "modulate:a", 0.0, 1.8).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


static func _paw(host)-> void:
	if host.ui == null:
		return
	var foot = host.rig.global_transform * Vector3(randf_range(-0.22, 0.22), host.body_aabb.position.y + 0.01, 0.0)
	var sp = host.cam.unproject_position(foot)
	if host.paw_pool.is_empty():
		for _i in 8:
			var p = Panel.new()
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.32, 0.28, 0.26, 0.20)
			sb.set_corner_radius_all(4)
			p.add_theme_stylebox_override("panel", sb)
			p.size = Vector2(10, 6)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			host.ui.add_child(p)
			host.paw_pool.append(p)
	var pw: Panel = host.paw_pool[host.paw_idx % host.paw_pool.size()]
	host.paw_idx += 1
	if pw.has_meta("tw"):
		var old = pw.get_meta("tw")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	pw.position = sp + Vector2(-5, 0)
	pw.modulate.a = 1.0
	pw.visible = true
	var tw = host.create_tween()
	tw.tween_property(pw, "modulate:a", 0.0, 2.6).set_delay(1.2)
	tw.tween_callback(func(): pw.visible = false)
	pw.set_meta("tw", tw)


static func _remember_line(host)-> String:
	var s = host.last_user_say.strip_edges()
	if s == "":
		return ""
	if s.length() > 12:
		s = s.substr(0, 12) + "…"
	return "你上次说「%s」，我记着呢" % s


static func _go_home(host)-> void:


	var usable = DisplayServer.screen_get_usable_rect()
	var win = DisplayServer.window_get_size()
	host.NiuWindowGuard.set_position(Vector2i(usable.end.x - win.x - 40, host._ground_y() - host.BOTTOM_GAP))


static func _quit(host)-> void:
	var now = Time.get_ticks_msec() / 1000.0
	if now - host.quit_armed > 3.0:
		host.quit_armed = now
		host._show_bubble("再点一次「退出」我才走哦")
		var b = host.menu.find_child("mi_quit", true, false) as Button
		if b:
			b.text = "退出（再点一次）"
		return
	host._save_cfg_now()
	# 给守护脚本留个记号：看到它就不再把我拉起来（这个路径和 启动牛牛.vbs 里写死的一致）
	var qf = FileAccess.open("F:/桌宠/quit.flag", FileAccess.WRITE)
	if qf:
		qf.store_line("quit")
		qf.close()
	host.get_tree().quit()


static func _panel_style(host, bg: Color, radius: int, border: Color)-> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.set_border_width_all(1)
	sb.border_color = border
	return sb


static func _mini(host, txt: String, cb: Callable, h := 44)-> Button:
	var b = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_override("font", host.ui_font)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(0.9, 0.93, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_stylebox_override("normal", host._panel_style(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.10)))
	b.add_theme_stylebox_override("hover", host._panel_style(Color(0.32, 0.52, 1.0, 0.26), 8, Color(1, 1, 1, 0.18)))
	b.add_theme_stylebox_override("pressed", host._panel_style(Color(0.32, 0.52, 1.0, 0.42), 8, Color(1, 1, 1, 0.22)))
	b.pressed.connect(cb)
	return b


static func _set_row(host, c: Container, label: String, ctrl: Control)-> void:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var l = Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(120, 0)
	l.add_theme_font_override("font", host.ui_font)
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	h.add_child(l)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ctrl is Button:
		(ctrl as Button).alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.add_child(ctrl)
	c.add_child(h)


static func _grp(host, c: Container, title: String)-> void:
	var l = Label.new()
	l.text = "· " + title
	l.add_theme_font_override("font", host.ui_font)
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Color(0.55, 0.72, 1.0, 0.9))
	c.add_child(l)


static func _toggle_mcp(host)-> void:
	host.mcp_on = not host.mcp_on
	if host.mcp_on:
		host._mcp_start()
		host._mcp_probe()
	else:
		host.mcp_ready = false
		host.mcp_last_status = "已关闭"
	host._sync_settings()
	host._save_cfg()


static func _toggle_mcp_windows(host)-> void:
	host.mcp_windows_on = not host.mcp_windows_on
	host._sync_settings()
	host._save_cfg()


static func _toggle_mcp_pond(host)-> void:
	host.mcp_pond_on = not host.mcp_pond_on
	host._sync_settings()
	host._save_cfg()


static func _toggle_mcp_web(host)-> void:
	host.mcp_web_read_on = not host.mcp_web_read_on
	host._sync_settings()
	host._save_cfg()


static func _toggle_mcp_auto_consent(host)-> void:
	host.mcp_auto_consent = not host.mcp_auto_consent
	host.mcp_last_status = "接管确认已改，重启牛牛后生效" if host.mcp_on else host.mcp_last_status
	host._show_bubble("接管确认：自动允许" if host.mcp_auto_consent else "接管确认：每次询问")
	host._sync_settings()
	host._save_cfg()


static func _mcp_test_settings(host)-> void:
	if not host.mcp_on:
		host._show_bubble("先打开 MCP 总开关")
		return
	host.mcp_probe_tries = 0
	host.mcp_last_status = "正在测试…"
	host._mcp_start()
	host._mcp_probe()
	host._sync_settings()
	host._show_bubble("正在测桌面和浏览器技能…")


static func _refresh_model_log(host)-> void:
	if host.model_log_lab == null:
		return
	var lines: Array = []
	var path := ProjectSettings.globalize_path("user://logs/agent.log")
	# 读当前日志和上一份轮转日志，重启/写满后仍能看到之前的调用。
	for p in [path + ".1", path]:
		if not FileAccess.file_exists(str(p)):
			continue
		var f = FileAccess.open(str(p), FileAccess.READ)
		if f == null:
			continue
		var raw := f.get_as_text()
		f.close()
		var all := raw.split("\n")
		var start := 0
		for i in range(start, all.size()):
			var s := str(all[i]).strip_edges()
			if s == "":
				continue
			var d = JSON.parse_string(s)
			if typeof(d) != TYPE_DICTIONARY:
				continue
			var ev := str(d.get("event", ""))
			var kind := str(d.get("kind", ""))
			var dd = d.get("detail", {})
			if not (dd is Dictionary):
				dd = {}
			var ts := str(d.get("ts", ""))
			var hh := ts.substr(11, 8) if ts.length() >= 19 else ts
			if ev == "model_request":
				var provider := str(d.get("provider", "?"))
				var model := str(d.get("model", "?"))
				var endpoint := str(d.get("endpoint", ""))
				var short := endpoint.replace("https://", "").replace("/chat/completions", "")
				lines.append("[color=#ffd28a]%s[/color]  请求  [b]%s[/b] · %s  [color=#8fa4bd]%s[/color]" % [hh, provider, model, short])
			elif ev == "model_response":
				var resp_model := str(d.get("model", ""))
				if resp_model == "":
					var raw_obj = JSON.parse_string(str(d.get("raw", "")))
					if raw_obj is Dictionary:
						resp_model = str((raw_obj as Dictionary).get("model", ""))
				if resp_model == "":
					resp_model = "?"
				var http_code: Variant = d.get("http", "?")
				if typeof(http_code) == TYPE_FLOAT:
					http_code = int(http_code)
				lines.append("[color=#8fa4bd]%s[/color]  响应  HTTP %s · %s" % [hh, str(http_code), resp_model])
			elif ev == "model_fallback":
				lines.append("[color=#ff9c9c]%s[/color]  回退  %s → %s  [color=#8fa4bd]%s[/color]" % [hh, str(d.get("from", "?")), str(d.get("to", "?")), str(d.get("reason", ""))])
			elif ev == "agent_action":
				lines.append("[color=#9be7c4]%s[/color]  动作  [b]%s[/b]  [color=#8fa4bd]%s[/color]" % [hh, str(d.get("action", "?")), JSON.stringify(d.get("args", {}))])
			elif ev == "mcp_call":
				lines.append("[color=#b9c7ff]%s[/color]  工具  %s/%s  %s" % [hh, str(d.get("server", "?")), str(d.get("tool", "?")), "成功" if bool(d.get("ok", false)) else "失败"])
			elif ev == "proactive" and kind == "diary_request":
				lines.append("[color=#d8b4fe]%s[/color]  日记  [b]%s[/b] · %s  %s" % [hh, str(dd.get("provider", "?")), str(dd.get("model", "?")), "思考" if bool(dd.get("thinking", false)) else "普通"])
			elif ev == "proactive" and kind == "diary_written":
				lines.append("[color=#d8b4fe]%s[/color]  日记 写入  %s · %s 字" % [hh, str(dd.get("date", "?")), str(dd.get("chars", "?"))])
			elif ev == "proactive" and kind == "diary_reject_fake_body":
				lines.append("[color=#ff9c9c]%s[/color]  日记 拦截现实身体动作，稍后重试" % hh)
			elif ev == "proactive" and (kind == "diary_fail" or kind == "diary_request_fail"):
				lines.append("[color=#ff9c9c]%s[/color]  日记 请求失败  [color=#8fa4bd]%s[/color]" % [hh, str(dd.get("code", dd.get("err", "?")))])
	if lines.is_empty():
		host.model_log_lab.text = "还没有模型调用记录。发一句话后回来点「刷新日志」。"
	else:
		host.model_log_lab.text = "\n".join(lines)
		await host.get_tree().process_frame
		await host.get_tree().process_frame
		if is_instance_valid(host.model_log_lab):
			host.model_log_lab.scroll_to_line(maxi(0, host.model_log_lab.get_line_count() - 1))


static func _save_mcp_settings(host)-> void:
	var old_port: int = int(host.mcp_port)
	var old_interval: float = float(host.mcp_action_interval)
	if host.mcp_port_edit != null:
		var p := int(host.mcp_port_edit.text.strip_edges())
		if p >= 1024 and p <= 65535:
			host.mcp_port = p
	if host.mcp_interval_edit != null:
		var iv := int(host.mcp_interval_edit.text.strip_edges())
		if iv >= 0 and iv <= 120:
			host.mcp_action_interval = float(iv)
		host.mcp_interval_edit.text = str(int(host.mcp_action_interval))
	if host.mcp_port != old_port or not is_equal_approx(host.mcp_action_interval, old_interval):
		host.mcp_last_status = "MCP 设置已保存，重启牛牛后生效"
		host._show_bubble("MCP 设置已保存，重启牛牛后生效")
	else:
		host.mcp_last_status = "MCP 设置已保存"
		host._show_bubble("MCP 设置已保存")
	host._sync_settings()
	host._save_cfg()


static func _sync_settings(host)-> void:
	if host.set_panel == null:
		return
	var m = {
		"tg_sound": "音效：开" if host.sound_on else "音效：关",
		"tg_follow": "跟着鼠标走：开" if host.follow_mouse else "跟着鼠标走：关",
		"tg_lock": "锁定位置：开" if host.locked else "锁定位置：关",
		"tg_look": "眼神看鼠标：开" if host.look_mouse else "眼神看鼠标：关",
		"tg_chatter": "自己说话：开" if host.chatter_on else "自己说话：关",
		"tg_auto": "日夜自适应：开" if host.auto_light else "日夜自适应：关",
		"tg_think": "思考模式：开" if host.thinking_on else "思考模式：关",
		"tg_peek": "偷看屏幕：开" if host.peek_on else "偷看屏幕：关",
		"tg_social": host._social_interval_text(),
		"tg_sticker": "自动发表情包：开" if host.sticker_on else "自动发表情包：关",
		"tg_sticker_int": host._sticker_interval_text(),
		"tg_perm": "文件访问：" + host.PERM_NAMES[host.file_perm],
		"tg_top": "总在最前：开" if host.on_top else "总在最前：关",
		"tg_lyric": "桌面歌词：开" if host.lyric_on else "桌面歌词：关",
		"tg_lthru": "歌词穿透：开" if host.lyric_through else "歌词穿透：关",
		"tg_llock": "锁定歌词：开" if host.lyr_locked else "锁定歌词：关",
		"tg_lang": "语言：中文" if host.lang == "zh" else "Language: English",
		"tg_mcp": "总开关：开" if host.mcp_on else "总开关：关",
		"tg_mcp_win": "Windows-MCP：开" if host.mcp_windows_on else "Windows-MCP：关",
		"tg_mcp_pond": "Pond 浏览器：开" if host.mcp_pond_on else "Pond 浏览器：关",
		"tg_mcp_web": "网页读取：开" if host.mcp_web_read_on else "网页读取：关",
		"tg_mcp_consent": "接管确认：自动允许" if host.mcp_auto_consent else "接管确认：每次询问",
	}
	for k in m:
		var b = host.set_panel.find_child(k, true, false) as Button
		if b:
			b.text = m[k]
	var cur_preset = host._lyric_preset_key(host.lyr_size)
	for lk2 in ["s", "m", "l"]:
		var lb2 = host.set_panel.find_child("lyr_size_" + str(lk2), true, false) as Button
		if lb2:
			var base2: String = str({"s": "小", "m": "中", "l": "大"}.get(str(lk2), str(lk2)))
			lb2.text = ("● " if cur_preset == str(lk2) else "") + base2
	for tn in host.CHAT_SKINS:
		var tb = host.set_panel.find_child("theme_" + str(tn), true, false) as Button
		if tb:
			var base: String = str({"candy": "糖果", "journal": "手账", "cloud": "云朵"}.get(str(tn), str(tn)))
			tb.text = ("● " if host.chat_skin == str(tn) else "") + base
	if host.vol_slider and not host.vol_slider.has_focus():
		host.vol_slider.set_value_no_signal(roundf(host.sfx_vol * 100.0))
	if host.bright_slider and not host.bright_slider.has_focus():
		host.bright_slider.set_value_no_signal(roundf(host.user_bright * 100.0))
	var kk = host.set_panel.find_child("set_key", true, false) as LineEdit
	if kk and not kk.has_focus():
		kk.text = host.api_key
	var mm = host.set_panel.find_child("set_model", true, false) as LineEdit
	if mm and not mm.has_focus():
		mm.text = host.api_model
	var ak = host.set_panel.find_child("set_agnes_key", true, false) as LineEdit
	if ak and not ak.has_focus():
		ak.text = host.agnes_key
	var at = host.set_panel.find_child("set_agnes_text", true, false) as LineEdit
	if at and not at.has_focus():
		at.text = host.agnes_text_model
	var agi = host.set_panel.find_child("set_agnes_image", true, false) as LineEdit
	if agi and not agi.has_focus():
		agi.text = host.agnes_image_model
	if host.mcp_status_lab:
		host.mcp_status_lab.text = "总开关：%s · %s · 端口 %d" % ["开" if host.mcp_on else "关", host.mcp_last_status, host.mcp_port]
	if host.mcp_win_lab:
		host.mcp_win_lab.text = "Windows-MCP：%s" % ("已连接" if host.mcp_windows_on and host.mcp_on and host.mcp_win_ready else ("连接中" if host.mcp_windows_on and host.mcp_on else "已关闭"))
	if host.mcp_pond_lab:
		host.mcp_pond_lab.text = "Pond：%s" % ("已连接" if host.mcp_pond_on and host.mcp_on and host.mcp_pond_ready else ("连接中" if host.mcp_pond_on and host.mcp_on else "已关闭"))
	if host.mcp_web_lab:
		host.mcp_web_lab.text = "网页读取：%s" % ("已连接" if host.mcp_web_read_on and host.mcp_on and host.mcp_ready else ("连接中" if host.mcp_web_read_on and host.mcp_on else "已关闭"))
	if host.mcp_port_edit and not host.mcp_port_edit.has_focus():
		host.mcp_port_edit.text = str(host.mcp_port)
	if host.mcp_interval_edit and not host.mcp_interval_edit.has_focus():
		host.mcp_interval_edit.text = str(int(host.mcp_action_interval))
	host._localize_settings()
	host._apply_settings_skin()


static func _reset_settings(host)-> void:
	host.sfx_vol = 1.0
	host.user_bright = 1.0
	host.sound_on = true
	host.locked = false
	host.follow_mouse = false
	host.look_mouse = true
	host.chatter_on = true
	host.auto_light = true
	host.thinking_on = false
	host.mcp_on = true
	host.mcp_windows_on = true
	host.mcp_pond_on = true
	host.mcp_web_read_on = true
	host.mcp_port = 19817
	host.mcp_auto_consent = true
	host.mcp_action_interval = 10.0
	host.social_interval_min = 60
	host.chatter_cd = 3600.0
	host.peek_cd = 3600.0
	host.lyr_size = Vector2i(640, 130)
	host.lyr_locked = false
	if host.little_win:
		host.little_win.size = host.lyr_size
		host._place_lyric_win()
		host._apply_lyric_scale()
		host._sync_lyric_lock_ui()
	host._sync_settings()
	host._refresh_menu_text()
	host._save_cfg()
	host._show_bubble("都调回默认啦")
	host._play_sfx("pop", 1.0)


static func _cycle_social_interval(host)-> void:
	var vals = [30, 60, 120, 240]
	var idx = vals.find(host.social_interval_min)
	host.social_interval_min = int(vals[(idx + 1) % vals.size()]) if idx >= 0 else 60
	var gap = float(host.social_interval_min) * 60.0
	host.chatter_cd = gap
	host.peek_cd = gap
	host._sync_settings()
	host._save_cfg()


static func _social_interval_text(host)-> String:
	if host.social_interval_min % 60 == 0:
		return "主动搭话：每 %d 小时" % (host.social_interval_min / 60)
	return "主动搭话：每 %d 分钟" % host.social_interval_min


static func _apply_language(host)-> void:
	if host.chat_sub_lab:
		host.chat_sub_lab.text = host._t("在线", "Online")
	if host.chat_name_lab:
		host.chat_name_lab.text = host._t("牛牛", "NiuNiu")
	if host.chat_tagline:
		host.chat_tagline.text = host._t("有你在，真好 ♡", "So glad you're here ♡")
	if host.chat_input:
		host.chat_input.placeholder_text = host._t("和牛牛说说话吧…", "Say something to NiuNiu…")
	if host.chat_hist_title:
		host.chat_hist_title.text = host._t("聊天记录", "Chat history")
	if host.chat_save_btn:
		host.chat_save_btn.text = host._t("保存记录", "Save")
	if host.chat_hist_search:
		host.chat_hist_search.placeholder_text = host._t("搜聊天记录…", "Search messages…")
	if host.chat_chip_row:
		for c in host.chat_chip_row.get_children():
			if c is Button and (c as Button).has_meta("zh_label"):
				var b = c as Button
				b.text = str(b.get_meta("en_label" if host.lang == "en" else "zh_label"))
	if host.music_search:
		host.music_search.placeholder_text = host._t("搜歌名 / 歌手", "Search song / artist")
	if host.set_panel:
		var tl = host.set_panel.find_child("set_title", true, false) as Label
		if tl:
			tl.text = host._t("牛牛 · 设置", "NiuNiu · Settings")
		var bl = host.set_panel.find_child("tg_lang", true, false) as Button
		if bl:
			bl.text = host._t("语言：中文", "Language: English")
	host._localize_settings()
	host._localize_music()
	host._refresh_menu_text()
	host._refresh_chat_save_ui()
	host._apply_menu_language()
	host._sync_chat_mode_ui()


static func _localize_settings(host)-> void:
	if host.set_panel == null:
		return
	var zh = {
		"牛牛 · 设置": "NiuNiu · Settings",
		"所有偏好都在这里": "All preferences in one place",
		"修改会自动保存": "Changes are saved automatically",
		"声音": "Sound", "互动": "Interaction", "外观": "Appearance",
		"主题": "Theme", "语言": "Language", "AI 助手": "AI Assistant",
		"Agnes 网关（默认）": "Agnes Gateway (default)",
		"DeepSeek 备用": "DeepSeek fallback",
		"网关 Key": "Gateway key", "文本模型": "Text model", "画图模型": "Image model",
		"备用 Key": "Fallback key", "备用模型": "Fallback model",
		"桌面歌词": "Desktop Lyrics", "权限": "Permissions",
		"窗口与数据": "Window & data",
		"· 声音": "· Sound", "· 互动": "· Interaction", "· 外观": "· Appearance",
		"· 主题": "· Theme", "· 语言": "· Language", "· AI 助手": "· AI Assistant",
		"· Agnes 网关（默认）": "· Agnes Gateway (default)",
		"· DeepSeek 备用": "· DeepSeek fallback",
		"· 桌面歌词": "· Desktop Lyrics", "· 权限": "· Permissions",
		"· 窗口与数据": "· Window & data",
		"音效开关": "SFX", "音量": "Volume", "跟鼠标": "Follow mouse",
		"锁定位置": "Lock position", "锁位置": "Lock position", "眼神跟随": "Eye tracking",
		"自言自语": "Self talk", "主动互动": "Proactive chat", "主动搭话": "Proactive chat",
		"歌词大小": "Lyric size", "锁定": "Lock", "置顶": "Topmost",
		"数据": "Data", "位置": "Position", "打开数据文件夹": "Open data folder",
		"回到屏幕右下角": "Move to bottom-right",
		"亮度": "Brightness", "日夜": "Auto day/night",
		"大小": "Size", "密钥": "API key", "模型": "Model",
		"偷看": "Peek", "思考": "Thinking", "歌词": "Lyrics",
		"穿透": "Click-through", "文件": "Files",
		"恢复默认": "Reset", "完成": "Done", "保存 AI 设置": "Save AI settings",
		"− 变小": "− Smaller", "+ 变大": "+ Bigger", "－ 变小": "− Smaller", "＋ 变大": "+ Bigger",
		"变小": "Smaller", "变大": "Bigger",
		"小": "Small", "中": "Medium", "大": "Large",
		"● 小": "● Small", "● 中": "● Medium", "● 大": "● Large",
		"糖果": "Candy", "手账": "Journal", "云朵": "Cloud",
		"● 糖果": "● Candy", "● 手账": "● Journal", "● 云朵": "● Cloud",
		"主动搭话：每 30 分钟": "Proactive chat: every 30 min",
		"主动搭话：每 1 小时": "Proactive chat: every hour",
		"主动搭话：每 2 小时": "Proactive chat: every 2 hours",
		"主动搭话：每 4 小时": "Proactive chat: every 4 hours",
		"音效：开": "SFX: On", "音效：关": "SFX: Off",
		"跟着鼠标走：开": "Follow mouse: On", "跟着鼠标走：关": "Follow mouse: Off",
		"锁定位置：开": "Lock: On", "锁定位置：关": "Lock: Off",
		"眼神看鼠标：开": "Eye tracking: On", "眼神看鼠标：关": "Eye tracking: Off",
		"自己说话：开": "Self talk: On", "自己说话：关": "Self talk: Off",
		"日夜自适应：开": "Auto day/night: On", "日夜自适应：关": "Auto day/night: Off",
		"思考模式：开": "Thinking: On", "思考模式：关": "Thinking: Off",
		"偷看屏幕：开": "Peek screen: On", "偷看屏幕：关": "Peek screen: Off",
		"桌面歌词：开": "Lyrics: On", "桌面歌词：关": "Lyrics: Off",
		"歌词穿透：开": "Lyric click-through: On", "歌词穿透：关": "Lyric click-through: Off",
		"锁定歌词：开": "Lyrics locked: On", "锁定歌词：关": "Lyrics locked: Off",
		"总在最前：开": "Topmost: On", "总在最前：关": "Topmost: Off",
		"语言：中文": "Language: English",
	}
	var tr = {}
	if host.lang == "en":
		tr = zh
	else:
		# 反向映射，切回中文时把英文标签恢复回来
		for k in zh:
			tr[str(zh[k])] = str(k)
	for n in host.set_panel.find_children("*", "", true, false):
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


static func _skin(host)-> Dictionary:
	var t = clampf(host.chat_theme_t, 0.0, 1.0)
	var a: Dictionary = host.THEME_STOPS[0]
	var b: Dictionary = host.THEME_STOPS[host.THEME_STOPS.size() - 1]
	for i in range(host.THEME_STOPS.size() - 1):
		var s0: Dictionary = host.THEME_STOPS[i]
		var s1: Dictionary = host.THEME_STOPS[i + 1]
		if t >= float(s0["at"]) and t <= float(s1["at"]):
			a = s0
			b = s1
			break
	var span = maxf(0.0001, float(b["at"]) - float(a["at"]))
	var k = (t - float(a["at"])) / span
	k = k * k * (3.0 - 2.0 * k)
	var out: Dictionary = {}
	for key in a.keys():
		if key == "at":
			continue
		var va = a[key]
		var vb = b[key]
		if va is Color and vb is Color:
			out[key] = (va as Color).lerp(vb as Color, k)
		elif va is float and vb is float:
			out[key] = lerpf(float(va), float(vb), k)
		else:
			out[key] = va if k < 0.5 else vb
	out["at"] = t
	var card_c: Color = out["card"]
	# 中间过渡时按卡片明度自动换深/浅字，避免灰底灰字看不清
	if card_c.get_luminance() > 0.42:
		out["text"] = Color("3f2b33")
	else:
		out["text"] = Color("f4eff6")
	out["sub"] = (out["text"] as Color).lerp(card_c, 0.34)
	var near: Dictionary = host.THEME_STOPS[0]
	for s in host.THEME_STOPS:
		if absf(float(s["at"]) - t) < absf(float(near["at"]) - t):
			near = s
	out["label"] = str(near["label"])
	return out


static func _cow_head(host, sz: int)-> Control:
	if host.cow_tex == null:
		var p = "F:/新建游戏项目/ui_cow.png"
		if FileAccess.file_exists(p):
			var img = Image.load_from_file(p)
			if img != null and not img.is_empty():
				host.cow_tex = ImageTexture.create_from_image(img)
	if host.cow_tex != null:
		var t = TextureRect.new()
		t.custom_minimum_size = Vector2(sz, sz)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.texture = host.cow_tex
		return t
	var l = Label.new()
	l.text = "🐮"
	l.custom_minimum_size = Vector2(sz, sz)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", int(sz * 0.8))
	return l


static func _circle_btn(host, txt: String, sz := 46, tip := "")-> Button:
	var b = Button.new()
	b.text = txt
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(sz, sz)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", host._chat_font_get())
	b.add_theme_font_size_override("font_size", int(sz * 0.40))
	return b


static func _input_avatar(host)-> Control:
	var ring = PanelContainer.new()
	ring.custom_minimum_size = Vector2(46, 46)
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rs = StyleBoxFlat.new()
	rs.bg_color = Color("ffffff")
	rs.set_corner_radius_all(23)
	rs.set_border_width_all(2)
	rs.border_color = Color("ffc7d8")
	ring.add_theme_stylebox_override("panel", rs)
	ring.add_child(host._cow_head(40))
	return ring


static func _wire_cursor(host, c: Control, shape: int)-> void:
	if c == null or c.has_meta("cursor_wired"):
		return
	c.set_meta("cursor_wired", true)
	c.mouse_entered.connect(func(): DisplayServer.cursor_set_shape(shape))
	c.mouse_exited.connect(func(): DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW))


static func _wire_jelly_button(host, b: Button)-> void:
	if b == null or b.has_meta("jelly_wired"):
		return
	b.set_meta("jelly_wired", true)
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func(): host._jelly_scale(b, true))
	b.mouse_exited.connect(func(): host._jelly_scale(b, false))


static func _add_button_gloss(host, b: Button)-> void:
	if b == null or host.bubble_shine_tex == null or b.has_meta("gloss_added"):
		return
	b.set_meta("gloss_added", true)
	var g = TextureRect.new()
	g.texture = host.bubble_shine_tex
	g.anchor_left = 0.0
	g.anchor_right = 1.0
	g.anchor_top = 0.0
	g.offset_left = 8
	g.offset_right = -8
	g.offset_top = 2
	g.offset_bottom = 28
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.stretch_mode = TextureRect.STRETCH_SCALE
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.modulate = Color(1, 1, 1, 0.38)
	b.add_child(g)


static func _skin_t_from_name(host, n: String)-> float:
	match n:
		"candy", "berry":
			return 0.0
		"journal", "midnight":
			return 0.5
		"cloud", "cream":
			return 1.0
	return 0.0


static func _normalize_skin(host, n: String)-> String:
	match n:
		"berry":
			return "candy"
		"cream":
			return "cloud"
		"midnight":
			return "journal"
	return n if host.CHAT_SKINS.has(n) else "candy"


static func _mem_add(host, tag: String)-> void:
	tag = tag.strip_edges()
	if tag.length() < 2 or tag.length() > 12 or host.mem_tags.has(tag):
		return
	host.mem_tags.append(tag)
	if host.mem_tags.size() > 24:
		host.mem_tags = host.mem_tags.slice(host.mem_tags.size() - 24)
	host._save_memory()
	if host.chat_mem_box:
		host._render_mem()


static func _mem_del(host, tag: String)-> void:
	host.mem_tags.erase(tag)
	host._save_memory()
	host._render_mem()


static func _mem_scan(host, text: String)-> void:
	var re = RegEx.new()
	re.compile("我?(?:最|超|很|特别|比较)?(?:喜欢|爱玩|爱听|爱|在玩|玩|打|讨厌|不喜欢|不吃|怕)([^\\s，。！？、,.!?]{2,10})")
	for m in re.search_all(text):
		var tag = m.get_string(1)
		if ["许嵩", "周杰伦", "汪苏泷", "徐良"].has(tag):
			continue   # 歌手单独记成"喜欢X"
		host._mem_add(tag)
	# 点名歌手也算
	for who in ["许嵩", "周杰伦", "汪苏泷", "徐良"]:
		if text.contains(who) and (text.contains("喜欢") or text.contains("爱听")):
			host._mem_add("喜欢" + who)


static func _render_mem(host)-> void:
	if host.chat_mem_box == null:
		return
	for c in host.chat_mem_box.get_children():
		c.queue_free()
	var fnt = host._chat_font_get()
	if host.mem_tags.is_empty():
		var e = Label.new()
		e.text = "还没记住什么，多聊几句就有了"
		e.add_theme_font_override("font", fnt)
		e.add_theme_font_size_override("font_size", 13)
		e.add_theme_color_override("font_color", host._skin()["sub"])
		host.chat_mem_box.add_child(e)
		return
	for tag in host.mem_tags:
		var row = HBoxContainer.new()
		var l = Label.new()
		l.text = "· " + str(tag)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_override("font", fnt)
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", host._skin()["text"])
		row.add_child(l)
		var x = Button.new()
		x.text = "✕"
		x.flat = true
		x.custom_minimum_size = Vector2(26, 24)
		x.add_theme_font_override("font", fnt)
		x.add_theme_font_size_override("font_size", 13)
		x.pressed.connect(func(): host._mem_del(str(tag)))
		row.add_child(x)
		host.chat_mem_box.add_child(row)


static func _now_local_text(host)-> String:
	var d = Time.get_datetime_dict_from_system()
	var wd = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
	var wi = clampi(int(d.get("weekday", 0)), 0, 6)
	return "%d年%d月%d日 %s %02d:%02d" % [int(d["year"]), int(d["month"]), int(d["day"]), wd[wi], int(d["hour"]), int(d["minute"])]


static func _chat_sys_prompt(host)-> String:
	var base = host.SYS_PROMPT
	if not host.mem_tags.is_empty():
		var ps: Array = []
		for i in mini(10, host.mem_tags.size()):
			ps.append(str(host.mem_tags[i]))
		base += " 你记得主人的这些事：" + "、".join(ps) + "。自然地用上，别生硬罗列，也不用每次都提。"
	base += " 现在的本地时间是 " + host._now_local_text() + "。主人问现在几点、今天几号、星期几时，直接按这个回答。"
	if host.lang == "en":
		base += " The user has set the interface language to English. Reply in natural English unless they write in Chinese."
	if host.mobile_mode:
		base += "\n\n【手机伴生版能力｜最高优先级】\n" \
			+ "1. 你运行在 Android 手机 App 里，不是 Windows 电脑；没有桌面、浏览器、文件系统、Python 和键鼠控制。\n" \
			+ "2. 可以直接聊天、点歌、看收藏图、写牛牛日记、逛小卖部、签到、做表情包；主人让你画图、生成图片、生成动漫人物时，直接说“好，我画”，系统会自动生成，不要拒绝。\n" \
			+ "3. 手机版没有“干活模式”，也没有聊天窗顶部的「干」按钮；绝对不要让主人去点「干」或切到干活模式。\n" \
			+ "4. 主人要你操作电脑、浏览器、读写本地文件、看源码时，直接说“这个手机版做不了，去桌面版找牛牛”，不要假装做过，也不要列桌面图标冒充代码。\n" \
			+ "5. 主人问你的代码/项目结构时，说明代码在电脑项目 F:/新建游戏项目 和手机项目 F:/牛牛手机版，手机端读不到，不要猜文件内容。\n" \
			+ "6. 正文只用自然语言；唯一例外是回复最后按下面的【隐藏状态协议】追加一行状态标记，那是系统数据，不是给主人看的 JSON。"
	else:
		base += "\n\n【纯聊天模式｜最高优先级】现在只是聊天，不是干活。\n" \
			+ "1. 只输出自然语言回复，不要输出 JSON、不要输出 action/args、不要用 ```json 包裹。\n" \
			+ "2. 不要调用任何工具，不要假装打开软件、操作电脑、读网页或执行代码。\n" \
			+ "3. 像桌宠朋友一样聊天：一般 1~3 句；主人认真问问题或让你讲清楚时再展开。\n" \
			+ "4. 主人明确要你操作电脑、查资料、写文件、跑代码时，提醒他点聊天窗顶部的「干」切到干活模式，不要在聊天模式里硬做。\n" \
			+ "5. 不要输出 <System>、DSML、工具返回、tabId、ok 之类的东西。"
	var aff = host.get_node_or_null("Affection")
	if aff != null and aff.has_method("chat_prompt"):
		base += "\n\n" + str(aff.chat_prompt())
	return base


static func _sys_prompt(host)-> String:
	var base = host.SYS_PROMPT
	if host.mem_tags.is_empty():
		base = host.SYS_PROMPT
	else:
		var ps: Array = []
		for i in mini(10, host.mem_tags.size()):
			ps.append(str(host.mem_tags[i]))
		base = host.SYS_PROMPT + " 你记得主人的这些事：" + "、".join(ps) + "。自然地用上，别生硬罗列，也不用每次都提。"
	base += " 现在的本地时间是 " + host._now_local_text() + "。主人问现在几点、今天几号、星期几时，直接按这个回答，不要说你没表、不知道时间。"
	if host.lang == "en":
		base += " The user has set the interface language to English. Reply in natural English unless they write in Chinese."
	base += "\n\n【工具协议｜最高优先级】你必须只输出一个 JSON 对象，不能输出任何解释性文字，不能用 ```json 包裹。\n" \
		+ "先理解主人的真实意图，再选最合适的动作。主人明确让你操控电脑、关窗口、点击、输入时，必须直接执行 desktop 动作；不要回问“是哪一个”、不要只告诉主人“点右上角的叉”、不要把操作步骤当成回复。只有操作对象完全缺失且无法从 Snapshot 的窗口列表推断时，才允许问一次。\n" \
		+ "一次输出一个 JSON 动作；系统会把工具结果回给你，你可以连续做下一步，直到事情真正完成。主人一句话里提了多件事时，先做最明确的那件。\n" \
		+ "可用动作：\n" \
		+ "1. 普通聊天：{\"action\":\"chat\",\"args\":{\"reply\":\"你的回复\"}}\n" \
		+ "2. 看到主人复制的内容需要主动建议：{\"action\":\"advise\",\"args\":{\"reply\":\"简短建议\"}}\n" \
		+ "3. 播放音乐：{\"action\":\"play_music\",\"args\":{\"song\":\"歌名\"}}\n" \
		+ "4. 音乐控制：{\"action\":\"music_control\",\"args\":{\"op\":\"next|prev|pause|resume|stop\"}}\n" \
		+ "5. 打开软件：{\"action\":\"open_app\",\"args\":{\"name\":\"notepad|calc|mspaint|explorer|word|excel|powerpoint|wps|code|edge|chrome|firefox\"}}\n" \
		+ "6. 打开网址：{\"action\":\"open_url\",\"args\":{\"url\":\"https://...\"}}\n" \
		+ "7. 在桌面新建文本文件：{\"action\":\"write_desktop_note\",\"args\":{\"filename\":\"牛牛想对你说.txt\",\"content\":\"要写进文件的完整内容\"}}\n" \
		+ "8. 在桌面新建文件夹：{\"action\":\"create_desktop_folder\",\"args\":{\"name\":\"新文件夹\"}}\n" \
		+ "9. 查看桌面：{\"action\":\"list_desktop\",\"args\":{}}\n" \
		+ "10. 打开桌面上的文件/文件夹：{\"action\":\"open_desktop_item\",\"args\":{\"name\":\"文件名或文件夹名\"}}\n" \
		+ "11. 现场执行 Python 代码：{\"action\":\"execute_code\",\"args\":{\"code\":\"完整 Python 代码\"}}\n" \
		+ "12. 运行 tools 目录里已有的脚本：{\"action\":\"run_python\",\"args\":{\"script\":\"bridge.py\"}}\n" \
		+ "13. 睡觉：{\"action\":\"sleep\",\"args\":{}}\n" \
		+ "14. 操作 Windows 桌面（截图/看窗口/点击/输入/快捷键/滚动/开软件/关窗口/抓网页）：{\"action\":\"desktop\",\"args\":{\"op\":\"status|snapshot|screenshot|click|type|key|scroll|move|wait|app|switch|close|scrape\", ...}}\n" \
		+ "    桌面例子：截图 {\"op\":\"screenshot\"}；看窗口元素 {\"op\":\"snapshot\"}；点击坐标 {\"op\":\"click\",\"x\":100,\"y\":200}；按文字点按钮 {\"op\":\"click\",\"text\":\"关闭\",\"window\":\"画图\"}；按标签点 {\"op\":\"click\",\"label\":12}；关窗口（最稳） {\"op\":\"close\",\"name\":\"Adobe Creative Cloud\"} 或 {\"op\":\"close\",\"names\":[\"窗口一\",\"窗口二\"]}；切到窗口 {\"op\":\"switch\",\"name\":\"记事本\"}；输入 {\"op\":\"type\",\"text\":\"你好\",\"x\":100,\"y\":200}；快捷键 {\"op\":\"key\",\"keys\":\"ctrl+c\"}；开软件 {\"op\":\"app\",\"name\":\"计算器\"}；抓公开网页 {\"op\":\"scrape\",\"url\":\"https://...\"}。\n" \
		+ "    如果 Snapshot 的 UI 树里没有子元素或没有 #编号，绝不能猜 label；直接改用 close（按窗口标题）或 click text（按按钮文字）。主人说“后面两个”“这两个窗口”时，从 Snapshot 的 Opened Windows 顺序取对应标题，直接 close，不要再问。\n" \
		+ "15. 操作浏览器（复用主人已登录的 Chrome/Edge）：{\"action\":\"browser\",\"args\":{\"op\":\"status|open|read|snapshot|click|fill|press|scroll|screenshot|handoff|tabs|act|close\", ...}}\n" \
		+ "    浏览器例子：打开并读正文 {\"op\":\"open\",\"url\":\"https://...\",\"max_chars\":4000}；读当前页 {\"op\":\"read\"}；看可点元素 {\"op\":\"snapshot\"}；点击 {\"op\":\"click\",\"target\":\"@e3\"}；填表 {\"op\":\"fill\",\"target\":\"input[name=q]\",\"value\":\"...\"}；按回车 {\"op\":\"press\",\"key\":\"Enter\"}；关闭牛牛刚打开的浏览器页面 {\"op\":\"close\"}；遇到登录/验证码 {\"op\":\"handoff\",\"message\":\"请登录后点继续\"}。\n" \
		+ "    如果 Pond 报 No Pond browser extension，绝对不要连续重复 pond_status 或 pond_navigate；browser open 会自动用 Chrome 打开并读正文。主人说“搜索X、介绍、最后关闭页面”时，直接 {\"op\":\"open\",\"url\":\"https://www.bing.com/search?q=...\",\"max_chars\":4000,\"close_after\":true}，拿到正文就总结，不要再空转。关闭浏览器页面必须用 browser close；不要用 desktop close 猜标题，找不到窗口就停手，绝不能改发全局快捷键。\n" \
		+ "16. 读普通网页正文（不需要登录）：{\"action\":\"web_read\",\"args\":{\"url\":\"https://...\",\"max_chars\":4000}}\n" \
		+ "17. 直接调用 MCP 高级工具（需要精确控制时）：{\"action\":\"mcp_call\",\"args\":{\"server\":\"windows|pond\",\"tool\":\"工具名\",\"args\":{...}}}\n" \
		+ "    Windows 常用工具：Snapshot、Screenshot、Click、Type、Scroll、Move、Shortcut、App、Scrape、FileSystem、Clipboard、Wait、WaitFor。\n" \
		+ "    Pond 工具：pond_status、pond_tabs、pond_navigate、pond_snapshot、pond_act、pond_screenshot、pond_handoff。\n" \
		+ "选择原则：已登录/要点击填表的网页用 browser（Pond）；普通公开网页先 web_read，读不到再用 browser 或 desktop scrape；操作本机软件、桌面、窗口用 desktop；复杂精确动作才用 mcp_call。\n" \
		+ "安全：不要关机、重启、格式化、删文件、改注册表、杀进程；遇到 Windows 返回 USER_CONTROL / CONTROL_DENIED 或 Pond 需要登录/验证码，立刻停手让主人接管，不要跟主人抢鼠标键盘。桌面动作失败时不要原样重试，也不要手点盲猜坐标；先看 Snapshot 的窗口列表，再用 close 或 click text，或用 switch 聚焦后按快捷键。\n" \
		+ "当主人让你写代码、运行程序、做数学计算或处理文件时，优先用第 11 个动作现场写 Python 并执行；不要假装运行，也不要只找 tools 里的固定脚本。\n" \
		+ "当主人让你写文档、写文件、写便签或把某段话放到桌面时，必须用第 7 个动作；不要把这种请求当成歌名或普通聊天。\n" \
		+ "当主人说“打开记事本/画图/Word 并写/输入/填一段内容”时，这是多步任务：先 open_app，工具返回后必须继续用 desktop type（或 mcp_call Type）把内容真正输入进去；绝不能只 open_app 就回“帮你打开了”然后停住。\n" \
		+ "当主人让你截图、看屏幕、看窗口、点击、输入时，必须优先用第 14 个 desktop 动作；不要用 execute_code + PIL 代替，也不要说自己不能截屏。\n" \
		+ "当主人说“接管电脑”“你来操作”“帮我关掉”时，你必须自己执行到窗口真的关掉/页面真的打开为止；不许回复“你自己点右上角”，也不许刚 Snapshot 一次就停下来说“点偏了”。\n" \
		+ "如果主人只说“你控制我的电脑”但没有给具体动作，不要用 open_app 或聊天糊弄；先 desktop snapshot 看当前窗口，再问一句“要我点哪里/输入什么”，或按上一条明确任务直接做。连续两次都只 open_app 会被主人当成没接管。\n" \
		+ "主人给了保存路径时，desktop args 必须原样带 path，例如：{\"action\":\"desktop\",\"args\":{\"op\":\"screenshot\",\"path\":\"F:/桌宠开发记录/shots/mcp/shot.png\"}}。\n" \
		+ "当主人让你打开/浏览网页、读已登录页面时，用第 15 个 browser 或第 16 个 web_read；不要用 execute_code 模拟浏览器。\n" \
		+ "工具结果只会由系统在你输出 action 之后，以【工具名】前缀回给你；你绝不能自己编造 ok、tabId、【windows·…】这类工具返回，也不能假装已经打开或已经看到。\n" \
		+ "示例：主人说“用浏览器打开 example.com 并读正文” → {\"action\":\"browser\",\"args\":{\"op\":\"open\",\"url\":\"https://example.com\",\"max_chars\":4000}}\n" \
		+ "示例：主人说“页面没关/关掉那个搜索页” → {\"action\":\"browser\",\"args\":{\"op\":\"close\"}}\n" \
		+ "除 JSON 外一个字都不要多说。"
	if host.mcp_tools_prompt.strip_edges() != "":
		base += "\n\n【MCP 真实工具清单｜启动时从 /tools 动态读取】\n" \
			+ "这些工具名和参数是桥里真实存在的，不是猜的。优先用上面的 desktop/browser/web_read 高层动作；" \
			+ "高层动作覆盖不了时，用 mcp_call 指定 server + tool + args：\n" \
			+ str(host.mcp_tools_prompt) + "\n"
	var aff = host.get_node_or_null("Affection")
	if aff != null and aff.has_method("chat_prompt"):
		base += "\n\n" + str(aff.chat_prompt())
	return base


static func _save_key(host)-> void:
	var ki = host.chat_panel.find_child("key_input", true, false) as LineEdit
	if ki == null:
		return
	host.api_key = ki.text.strip_edges()
	host._save_cfg()
	host._chat_status("已保存，API Key 存在 F 盘 data/pet.cfg" if host.api_key != "" else "已清空 Key")
	if host.api_key != "":
		host._show_bubble("连上啦，随时聊～")


static func _primary_text_config(host)-> Dictionary:
	# 主人要求默认走 Agnes；Agnes 的 .com 与 .cn 都已实测可用。
	# 如果 Agnes 请求失败，调用层再自动回退到 DeepSeek 备用，而不是一开始就固定 DeepSeek。
	if host.agnes_key.strip_edges() != "":
		var am = host.agnes_text_model.strip_edges()
		if am == "":
			am = "agnes-3.0-flash"
		return {
			"base": host.agnes_base.strip_edges() if host.agnes_base.strip_edges() != "" else "https://apihub.agnes-ai.cn/v1",
			"key": host.agnes_key.strip_edges(),
			"model": am,
			"is_agnes": true,
		}
	if host.api_key.strip_edges() != "":
		return {
			"base": "https://api.deepseek.com",
			"key": host.api_key.strip_edges(),
			"model": host._deepseek_model(),
			"is_agnes": false,
		}
	return {
		"base": "https://api.deepseek.com",
		"key": host.api_key.strip_edges(),
		"model": host._deepseek_model(),
		"is_agnes": false,
	}


static func _draw_intent_text(host, text: String)-> String:
	var t := text.strip_edges()
	for lead in ["牛牛，", "牛牛,", "牛牛", "请", "麻烦"]:
		t = t.trim_prefix(lead).strip_edges()
	for lead in ["帮我", "给我", "替我", "能不能", "可以"]:
		t = t.trim_prefix(lead).strip_edges()
	var verbs := ["画：", "画:", "画 ", "画一个", "画一张", "画", "生成图片", "生成一张图", "生成一张", "生成一个", "生成", "生图", "来一张", "做一张", "做一个"]
	var has_verb := false
	for v in verbs:
		if t.begins_with(v):
			has_verb = true
			break
	if not has_verb:
		return ""
	var media := ["图片", "图", "小姐姐", "人物", "角色", "头像", "壁纸", "表情", "插画", "海报", "场景", "动漫", "二次元", "照片", "猫", "狗", "牛", "女孩", "男孩", "人", "风景", "山", "城市", "星空", "花", "房间", "怪物", "龙"]
	var has_media := false
	for m in media:
		if t.contains(m):
			has_media = true
			break
	if not has_media:
		return ""
	for v in ["生成图片", "生成一张图", "生成一张", "生成一个", "生成", "生图", "画：", "画:", "画一个", "画一张", "画 ", "画", "来一张", "做一张", "做一个"]:
		if t.begins_with(v):
			t = t.substr(v.length()).strip_edges()
			break
	t = t.trim_prefix("：").trim_prefix(":").strip_edges()
	for lead in ["一个", "一张", "一幅", "一只", "一位"]:
		if t.begins_with(lead):
			t = t.substr(lead.length()).strip_edges()
			break
	return t


static func _is_draw_command(host, text: String)-> bool:
	return _draw_intent_text(host, text) != ""


static func _draw_prompt_of(host, text: String)-> String:
	return _draw_intent_text(host, text)


static func _start_draw_prompt(host)-> void:
	if not host.chat_open:
		host._open_chat()
	if host.chat_input:
		host.chat_input.text = "画："
		host.chat_input.caret_column = host.chat_input.text.length()
		host.chat_input.grab_focus()
	host._chat_status("在「画：」后面写想画什么，比如「画：一只圆滚滚的小牛」")


static func _puff(host, at_x: float)-> void:
	if host.ui == null:
		return
	var feet = host.rig.global_transform * Vector3(at_x, host.body_aabb.position.y + 0.02, 0.0)
	var sp = host.cam.unproject_position(feet)
	for i in 2:
		var l = Label.new()
		l.text = "◦"
		l.add_theme_font_override("font", host.ui_font)
		l.add_theme_font_size_override("font_size", 16 + i * 6)
		l.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.position = sp + Vector2(randf_range(-16, 16) - host.walk_dir * 6.0, -4 + randf_range(-4, 4))
		host.ui.add_child(l)
		var tw = host.create_tween()
		tw.set_parallel(true)
		tw.tween_property(l, "position:y", l.position.y - randf_range(6, 14), 0.5)
		tw.tween_property(l, "position:x", l.position.x - host.walk_dir * randf_range(6, 16), 0.5)
		tw.tween_property(l, "modulate:a", 0.0, 0.5)
		tw.chain().tween_callback(l.queue_free)


static func _ensure_data_dir(host)-> void:
	DirAccess.make_dir_recursive_absolute(host.DATA_DIR)
	for fn in ["pet.cfg", "chat_log.jsonl", "pet_memory.json", "pet.alive", "chat_history.json"]:
		var dst: String = host.DATA_DIR + "/" + str(fn)
		var old: String = "user://" + str(fn)
		if not FileAccess.file_exists(dst) and FileAccess.file_exists(old):
			var bytes = FileAccess.get_file_as_bytes(old)
			var w = FileAccess.open(dst, FileAccess.WRITE)
			if w:
				w.store_buffer(bytes)
				w.close()


static func _save_cfg_now(host)-> void:
	host.cfg_dirty = false
	var cfg = ConfigFile.new()
	# 先读旧配置：旧实例 / 旧进程内存里没有 Key 时，不能把用户刚填的 Key 覆盖成空。
	var old_api_key := ""
	var old_agnes_key := ""
	if cfg.load(host.CFG_PATH) == OK:
		old_api_key = str(cfg.get_value("ai", "api_key", ""))
		old_agnes_key = str(cfg.get_value("ai", "agnes_key", ""))
	# 截图自测窗口故意放在屏幕外；这时绝不能把测试坐标写回用户配置。
	if host.dbg_shot == "":
		cfg.set_value("pet", "pos", DisplayServer.window_get_position())
	cfg.set_value("pet", "zoom", host.zoom)
	cfg.set_value("pet", "on_top", host.on_top)
	cfg.set_value("pet", "passthrough", host.passthrough)
	cfg.set_value("pet", "affinity", host.affinity)
	cfg.set_value("pet", "buddy_days", host.buddy_days)
	cfg.set_value("pet", "last_day", host.last_day)
	cfg.set_value("pet", "follow", host.follow_mouse)
	cfg.set_value("pet", "pet_today", host.pet_today)
	cfg.set_value("pet", "sound", host.sound_on)
	cfg.set_value("pet", "locked", host.locked)
	cfg.set_value("pet", "bright", host.user_bright)
	cfg.set_value("pet", "vol", host.sfx_vol)
	cfg.set_value("pet", "chatter", host.chatter_on)
	cfg.set_value("pet", "auto_light", host.auto_light)
	cfg.set_value("pet", "look", host.look_mouse)
	cfg.set_value("pet", "peek", host.peek_on)
	cfg.set_value("pet", "social_interval_min", host.social_interval_min)
	cfg.set_value("pet", "sticker", host.sticker_on)
	cfg.set_value("pet", "sticker_interval_min", host.sticker_interval_min)
	cfg.set_value("chat", "skin", host.chat_skin)
	cfg.set_value("chat", "theme_t", host.chat_theme_t)
	cfg.set_value("pet", "perm", host.file_perm)
	cfg.set_value("pet", "lang", host.lang)
	cfg.set_value("pet", "lyric_on", host.lyric_on)
	cfg.set_value("pet", "lyric_through", host.lyric_through)
	cfg.set_value("pet", "lyric_pos", host.lyr_pos)
	cfg.set_value("pet", "lyric_size", host.lyr_size)
	cfg.set_value("pet", "lyric_locked", host.lyr_locked)
	cfg.set_value("ai", "api_key", host.api_key if host.api_key.strip_edges() != "" else old_api_key)
	cfg.set_value("ai", "model", host.api_model)
	cfg.set_value("ai", "agnes_key", host.agnes_key if host.agnes_key.strip_edges() != "" else old_agnes_key)
	cfg.set_value("ai", "agnes_base", host.agnes_base)
	cfg.set_value("ai", "agnes_text_model", host.agnes_text_model)
	cfg.set_value("ai", "agnes_image_model", host.agnes_image_model)
	cfg.set_value("ai", "thinking", host.thinking_on)
	cfg.set_value("ai", "last_user_say", host.last_user_say)
	cfg.set_value("mcp", "enabled", host.mcp_on)
	cfg.set_value("mcp", "windows", host.mcp_windows_on)
	cfg.set_value("mcp", "pond", host.mcp_pond_on)
	cfg.set_value("mcp", "web_read", host.mcp_web_read_on)
	cfg.set_value("mcp", "port", host.mcp_port)
	cfg.set_value("mcp", "auto_consent", host.mcp_auto_consent)
	cfg.set_value("mcp", "action_interval", host.mcp_action_interval)
	cfg.set_value("meshy", "mode", host.meshy_mode)
	cfg.set_value("meshy", "outdir", host.meshy_outdir)
	cfg.set_value("meshy", "render", host.meshy_render)
	cfg.set_value("meshy", "last_file", host.meshy_last_file)
	cfg.save(host.CFG_PATH)


static func _load_cfg(host)-> void:
	# v4：内置一份默认 AI 配置（用户授权从本机配置复制），首次安装即可直接聊天。
	# 仍然以 user://data/pet.cfg 优先；这里只填 Key 和默认模型，不改任何业务请求格式。
	var seed = ConfigFile.new()
	if seed.load("res://assets/default_keys.cfg") == OK:
		var seed_key = str(seed.get_value("ai", "api_key", "")).strip_edges()
		var seed_agnes = str(seed.get_value("ai", "agnes_key", "")).strip_edges()
		if seed_key != "" and host.api_key.strip_edges() == "":
			host.api_key = seed_key
		if seed_agnes != "" and host.agnes_key.strip_edges() == "":
			host.agnes_key = seed_agnes
		if host.agnes_base.strip_edges() == "":
			host.agnes_base = str(seed.get_value("ai", "agnes_base", host.agnes_base))
		if host.agnes_text_model.strip_edges() == "":
			host.agnes_text_model = str(seed.get_value("ai", "agnes_text_model", host.agnes_text_model))
		if host.agnes_image_model.strip_edges() == "":
			host.agnes_image_model = str(seed.get_value("ai", "agnes_image_model", host.agnes_image_model))
	var cfg = ConfigFile.new()
	if cfg.load(host.CFG_PATH) != OK:
		return
	host.zoom = cfg.get_value("pet", "zoom", host.zoom)
	host.on_top = cfg.get_value("pet", "on_top", host.on_top)
	host.passthrough = cfg.get_value("pet", "passthrough", host.passthrough)
	host.affinity = cfg.get_value("pet", "affinity", host.affinity)
	host.buddy_days = cfg.get_value("pet", "buddy_days", host.buddy_days)
	host.last_day = cfg.get_value("pet", "last_day", host.last_day)
	host.follow_mouse = cfg.get_value("pet", "follow", host.follow_mouse)
	host.pet_today = cfg.get_value("pet", "pet_today", host.pet_today)
	host.sound_on = cfg.get_value("pet", "sound", host.sound_on)
	host.locked = cfg.get_value("pet", "locked", host.locked)
	host.user_bright = cfg.get_value("pet", "bright", host.user_bright)
	host.sfx_vol = cfg.get_value("pet", "vol", host.sfx_vol)
	host.chatter_on = cfg.get_value("pet", "chatter", host.chatter_on)
	host.auto_light = cfg.get_value("pet", "auto_light", host.auto_light)
	host.look_mouse = cfg.get_value("pet", "look", host.look_mouse)
	host.peek_on = cfg.get_value("pet", "peek", host.peek_on)
	host.social_interval_min = clampi(int(cfg.get_value("pet", "social_interval_min", host.social_interval_min)), 10, 1440)
	host.chatter_cd = maxf(60.0, float(host.social_interval_min) * 60.0)
	host.peek_cd = maxf(60.0, float(host.social_interval_min) * 60.0)
	host.sticker_on = bool(cfg.get_value("pet", "sticker", host.sticker_on))
	host.sticker_interval_min = int(cfg.get_value("pet", "sticker_interval_min", host.sticker_interval_min))
	if not [30, 60, 120, 240].has(host.sticker_interval_min):
		host.sticker_interval_min = 60
	host.sticker_cd = randf_range(15.0 * 60.0, 35.0 * 60.0)
	var saved_skin = host._normalize_skin(str(cfg.get_value("chat", "skin", host.chat_skin)))
	host.chat_skin = saved_skin
	host.chat_theme_t = host._skin_t_from_name(saved_skin)
	if host.chat_panel != null:
		host._apply_chat_skin()
		host._apply_pet_theme()
	host.file_perm = int(cfg.get_value("pet", "perm", host.file_perm))
	host.lang = str(cfg.get_value("pet", "lang", host.lang))
	if host.lang != "en":
		host.lang = "zh"
	host._apply_language()
	host.lyric_on = bool(cfg.get_value("pet", "lyric_on", host.lyric_on))
	host.lyric_through = bool(cfg.get_value("pet", "lyric_through", host.lyric_through))
	host.lyr_pos = cfg.get_value("pet", "lyric_pos", host.lyr_pos)
	var saved_lyr_size = cfg.get_value("pet", "lyric_size", host.lyr_size)
	if saved_lyr_size is Vector2i:
		host.lyr_size = Vector2i(
			clampi(saved_lyr_size.x, host.LYR_MIN_W, host.LYR_MAX_W),
			clampi(saved_lyr_size.y, host.LYR_MIN_H, host.LYR_MAX_H))
	host.lyr_locked = bool(cfg.get_value("pet", "lyric_locked", host.lyr_locked))
	if host.little_win != null:
		host.little_win.size = host.lyr_size
		host._apply_lyric_scale()
		host._sync_lyric_lock_ui()
	host._apply_lyric_through()
	if host.api_key == "":
		host.api_key = cfg.get_value("ai", "api_key", host.api_key)
	if host.api_key == "":
		# 想让脚本或快捷方式带 Key 的话走环境变量，别写进命令行
		host.api_key = OS.get_environment("NUUNIU_KEY").strip_edges()
	host.api_model = cfg.get_value("ai", "model", host.api_model)
	var cfg_agnes := str(cfg.get_value("ai", "agnes_key", ""))
	if cfg_agnes.strip_edges() != "":
		host.agnes_key = cfg_agnes
	if host.agnes_key.strip_edges() == "":
		host.agnes_key = OS.get_environment("NUUNIU_AGNES_KEY").strip_edges()
	host.agnes_base = str(cfg.get_value("ai", "agnes_base", host.agnes_base))
	if host.agnes_base.strip_edges() == "":
		host.agnes_base = "https://apihub.agnes-ai.cn/v1"
	host.agnes_text_model = str(cfg.get_value("ai", "agnes_text_model", host.agnes_text_model))
	if host.agnes_text_model.strip_edges() == "":
		host.agnes_text_model = "agnes-3.0-flash"
	host.agnes_image_model = str(cfg.get_value("ai", "agnes_image_model", host.agnes_image_model))
	if host.agnes_image_model.strip_edges() == "":
		host.agnes_image_model = "agnes-image-2.5-flash"
	host.thinking_on = cfg.get_value("ai", "thinking", host.thinking_on)
	host.last_user_say = cfg.get_value("ai", "last_user_say", host.last_user_say)
	host.mcp_on = bool(cfg.get_value("mcp", "enabled", host.mcp_on))
	host.mcp_windows_on = bool(cfg.get_value("mcp", "windows", host.mcp_windows_on))
	host.mcp_pond_on = bool(cfg.get_value("mcp", "pond", host.mcp_pond_on))
	host.mcp_web_read_on = bool(cfg.get_value("mcp", "web_read", host.mcp_web_read_on))
	host.mcp_port = clampi(int(cfg.get_value("mcp", "port", host.mcp_port)), 1024, 65535)
	host.mcp_auto_consent = bool(cfg.get_value("mcp", "auto_consent", host.mcp_auto_consent))
	host.mcp_action_interval = clampf(float(cfg.get_value("mcp", "action_interval", host.mcp_action_interval)), 0.0, 120.0)
	host.meshy_mode = str(cfg.get_value("meshy", "mode", host.meshy_mode))
	if host.meshy_mode not in ["glb", "blend", "both"]:
		host.meshy_mode = "both"
	host.meshy_outdir = str(cfg.get_value("meshy", "outdir", host.meshy_outdir))
	host.meshy_render = bool(cfg.get_value("meshy", "render", host.meshy_render))
	host.meshy_last_file = str(cfg.get_value("meshy", "last_file", host.meshy_last_file))
	host.NiuWindowGuard.set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, host.on_top)
	# 没存过位置就按 host._setup_window 算出来的贴右下角走（get_value 给 null 默认值会报错）
	if host.dbg_shot == "" and cfg.has_section_key("pet", "pos"):
		var saved_pos = cfg.get_value("pet", "pos")
		if saved_pos is Vector2i:
			var usable = DisplayServer.screen_get_usable_rect()
			if usable.has_point(saved_pos):
				# 旧配置可能把牛牛留在屏幕中间；加载时拉回右下角活动区
				var wsz = DisplayServer.window_get_size()
				var max_x = usable.end.x - wsz.x - 48
				var min_x = maxi(usable.position.x + 24, max_x - 360)
				saved_pos.x = clampi(saved_pos.x, min_x, max_x)
				saved_pos.y = clampi(saved_pos.y, usable.position.y + 16, usable.end.y - wsz.y - 16)
				host.NiuWindowGuard.set_position(saved_pos)
	host._refresh_menu_text()


static func _debug_dots(host)-> void:
	for yy in [0.24, 0.32, 0.40, 0.48]:
		for xx in [-0.24, -0.16, -0.08, 0.0, 0.08, 0.16, 0.24]:
			var sm = SphereMesh.new()
			sm.radius = 0.012
			sm.height = 0.024
			var mi = MeshInstance3D.new()
			mi.mesh = sm
			var m = StandardMaterial3D.new()
			m.albedo_color = Color(1, 0.1, 0.1)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.material_override = m
			mi.position = Vector3(xx, yy, 0.53)
			host.model.add_child(mi)


static func _debug_bilitest(host)-> void:
	host._open_music_panel()
	host.music_search.text = "许嵩"
	await host._do_music_search()


static func _debug_setend(host)-> void:
	host._toggle_set(true)
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	for c in host.set_panel.find_children("*", "ScrollContainer", true, false):
		(c as ScrollContainer).scroll_vertical = 99999
	print("[自测] 设置项 歌词=", host.set_panel.find_child("tg_lyric", true, false) != null,
		" 穿透=", host.set_panel.find_child("tg_lthru", true, false) != null)


static func _debug_theme(host, t: float)-> void:
	host.chat_theme_t = clampf(t, 0.0, 1.0)
	host.chat_skin = host._nearest_skin(host.chat_theme_t)
	if host.chat_theme_slider:
		host.chat_theme_slider.set_value(host.chat_theme_t)
	host._apply_chat_skin()
	host._open_chat()


static func _debug_skin(host, name: String)-> void:
	host.chat_skin = name
	host.chat_theme_t = host._skin_t_from_name(name)
	if host.chat_theme_slider:
		host.chat_theme_slider.set_value(host.chat_theme_t)
	host._apply_chat_skin()
	host._open_chat()
	print("[自测] 皮肤=", host.chat_skin)


static func _debug_mem(host)-> void:
	host._open_chat()
	host._mem_scan("我最喜欢周杰伦，也爱玩王者荣耀，讨厌下雨天")
	print("[自测] 记忆=", host.mem_tags)
	await host.get_tree().create_timer(0.8).timeout
	host._open_history()
	print("[自测] 记忆卡片=", host.chat_mem_box.get_child_count())


static func _debug_lyr(host)-> void:
	host.lyric_on = true
	host._open_lyrics()
	var list: Array = [{ "rid": "5358830", "name": "别咬我", "artist": "许嵩", "dur": 242.0, "src": "kuwo", "ver": 0 }]
	print("[自测] 搜到 ", list.size(), " 首")
	if list.is_empty():
		return
	host.music.playlist = list
	# 挑时长最长的那首，基本就是完整版
	var bi = 0
	var bd = 0.0
	for i in list.size():
		var d = float((list[i] as Dictionary).get("dur", 0.0))
		if d > bd:
			bd = d
			bi = i
	await host.music._play_index(bi)
	for k in 8:
		await host.get_tree().create_timer(0.8).timeout
		if not host.lyric_lines.is_empty():
			break
	print("[自测] 歌词 ", host.lyric_lines.size(), " 句，当前第 ", host.lyric_idx, " 句：", host.music_lyric.text if host.music_lyric else "")


static func _debug_locallib(host)-> void:
	host._open_music_panel()
	await host.get_tree().create_timer(0.4).timeout
	host._show_local_library()


static func _debug_mflow(host)-> void:
	host._open_music_panel()
	host.music_search.text = "许嵩"
	await host._do_music_search()
	print("[自测] 过滤后 ", host.music_list_box.get_child_count() if host.music_list_box else -1, " 条")
	var nb = 0
	var nk = 0
	for s in host.music_shown:
		if str((s as Dictionary).get("src", "")) == "bili":
			nb += 1
		else:
			nk += 1
	print("[自测] B站 ", nb, " 首 / 酷我 ", nk, " 首")
	# 下载第一首 B 站（基本是完整版）；没有 B 站就下第一首
	var bi = 0
	for i in host.music_shown.size():
		if str((host.music_shown[i] as Dictionary).get("src", "")) == "bili":
			bi = i
			break
	if host.music_shown.size() > 0:
		print("[自测] 下载 ", bi, " ", str((host.music_shown[bi] as Dictionary).get("name", "")))
		await host._download_one(host.music_shown[bi], host._row_btn(bi))
		await host.get_tree().create_timer(0.3).timeout
	host._show_local_library()
	print("[本地] 列表 ", host.music_list_box.get_child_count() if host.music_list_box else -1, " 条")
	for i in mini(6, host.music_list_box.get_child_count()):
		var b2 = host._row_btn(i)
		if b2:
			print("[本地] ", i, " ", b2.text)


static func _debug_dl(host)-> void:
	host._open_music_panel()
	host.music_search.text = "周杰伦"
	await host._do_music_search()
	var bi = 0
	for i in host.music_shown.size():
		if str((host.music_shown[i] as Dictionary).get("src", "")) == "bili":
			bi = i
			break
	print("[自测] 点存 ", bi)
	await host._download_one(host.music_shown[bi], host._row_btn(bi))
	await host.get_tree().create_timer(0.4).timeout
	print("[自测] 面板 ", host.music_panel.size, " 窗口 ", DisplayServer.window_get_size(), " 状态=", host.music_status.text)

static func _save_cfg(host)-> void:
	host.cfg_dirty = true
	host.cfg_timer = 0.5


static func _hour(host)-> int:
	return int(Time.get_datetime_dict_from_system()["hour"])


static func _sync_meshy_render_enabled(host)-> void:
	if host.meshy_render_check != null:
		host.meshy_render_check.disabled = host.meshy_mode == "glb"



static func _hit(host, vpos: Vector2) -> bool:
	return host._hit_local(vpos) != null


static func _t(host, zh: String, en: String) -> String:
	return zh if host.lang == "zh" else en
