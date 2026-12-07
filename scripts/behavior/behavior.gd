extends RefCounted

const NiuAgentLog = preload("res://scripts/core/agent_log.gd")

# 从 main.gd 成组搬出（2026-12-06），逐函数包装回主脚本，行为不变。

static func _setup_window(host)-> void:
	host.NiuWindowGuard.set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	host.NiuWindowGuard.set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, host.on_top)
	host.NiuWindowGuard.set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, true)
	var usable = DisplayServer.screen_get_usable_rect()
	# 用当前实际窗口尺寸算贴底位置：缩放后窗口比 host.base_size 大，按 host.base_size 算会跑出屏幕
	var wsz = DisplayServer.window_get_size()
	host.NiuWindowGuard.set_position(Vector2i(
		usable.end.x - wsz.x - 180,   # 默认贴右下角，不占屏幕中间
		usable.end.y - wsz.y - 170
	))
	# 截图自测：窗口几乎整个推出屏幕左边（只留十几像素），用户看不见，
	# 但窗口仍与桌面有交集，D3D12 会正常渲染、截图能拿到画面
	if host.dbg_shot != "":
		host.NiuWindowGuard.set_position(Vector2i(-380, 260))


static func _play_sfx(host, sname: String, pitch := 1.0)-> void:
	if not host.sound_on or not host.sfx.has(sname):
		return
	if host.sfx_pool.is_empty():
		for i in 6:
			var ap = AudioStreamPlayer.new()
			ap.bus = "Master"
			host.add_child(ap)
			host.sfx_pool.append(ap)
	var p: AudioStreamPlayer = host.sfx_pool[host.sfx_idx % host.sfx_pool.size()]
	host.sfx_idx += 1
	p.stop()
	p.stream = host.sfx[sname]
	p.volume_db = -13.0 + linear_to_db(maxf(host.sfx_vol, 0.01))
	p.pitch_scale = pitch * randf_range(0.97, 1.04)
	p.play()


static func _eye_world_pos(host, k: int)-> Vector3:
	if host.head_rest_ok and host.skel != null and host.bone_head >= 0 and k < host.eye_head_local.size():
		host.skel.force_update_all_bone_transforms()
		return host.skel.global_transform * (host.skel.get_bone_global_pose(host.bone_head) * (host.eye_head_local[k] as Vector3))
	return host.model.to_global(host.EYE_POS[k])


static func _tick_idle(host, delta: float)-> void:
	if host.state == host.S.SLEEP or host.ring_open or host.chat_open or host.set_open or host.menu_open:
		return
	host.next_action -= delta
	if host.next_action <= 0.0 and host.walk_cd <= 0.0:
		host.next_action = randf_range(host.idle_wait.x * 0.55, host.idle_wait.y)
		var r = randf()
		if r < 0.32:
			if host.locked:
				host._act_once("Sit", 3.0)
			else:
				host._start_walk()
		elif r < 0.58:
			host._show_bubble(host.LINES_IDLE.pick_random())
			host._look_around()
		elif r < 0.72:
			host._act_once("Stretch", 2.0)
		elif r < 0.86:
			# 以前这里是 Rub（摸自己），看着像在发呆；换成“干活/说话”姿态
			host._act_once("Talk", 1.6)
		else:
			host._act_once("Sit", 3.2)
	# 跟着鼠标走：鼠标跑远了就小跑过去
	if host.follow_mouse and not host.locked and host.walk_cd <= 0.0 and host.state == host.S.IDLE and not host.chat_open:
		var cx = float(host.win_pos.x) + float(host.win_size.x) * 0.5
		if absf(float(host.mouse_now.x) - cx) > 210.0:
			host._start_walk_to(host.mouse_now.x)

	# 自说自话：按设置里的主动互动间隔来，默认一小时一次
	if host.chatter_on and host.chatter_cd <= 0.0 and host.state == host.S.IDLE and not host.chat_open and not host.peek_busy:
		var social_gap = maxf(300.0, float(host.social_interval_min) * 60.0)
		host.chatter_cd = randf_range(social_gap * 0.95, social_gap * 1.05)
		host.peek_cd = maxf(host.peek_cd, social_gap * 0.95)
		if randf() < 0.7:
			var lines: Array = host.LINES_CHATTER_NIGHT if (host._hour() >= 22 or host._hour() < 6) else host.LINES_CHATTER_DAY
			host._show_bubble(lines.pick_random())
			NiuAgentLog.proactive(host, "chatter", {"hour": host._hour()})
			host._look_around()

	# 鼠标很久没动：主动搭个话
	if host.mouse_idle > 200.0 and not host.lonely_told and host.state == host.S.IDLE and not host.chat_open:
		host.lonely_told = true
		host._show_bubble(host.LINES_LONELY.pick_random())
		NiuAgentLog.proactive(host, "lonely", {"mouse_idle": int(host.mouse_idle)})
		host._pop_hearts(1)

	var limit = host.sleep_after
	if host._hour() < 6 or host._hour() >= 23:
		limit = 240.0
	# 只有"人也不在"（鼠标久没动）才睡，不然就一直陪着你
	if host.idle_clock > limit and host.mouse_idle > limit * 1.5 and host.state == host.S.IDLE:
		host._go_sleep()


static func _start_walk(host)-> void:
	if host.walk_cd > 0.0 or host.locked:
		return
	host._close_ring()
	var usable = DisplayServer.screen_get_usable_rect()
	var pos = DisplayServer.window_get_position()
	var w = DisplayServer.window_get_size().x
	var min_x = usable.position.x + 8
	var max_x = usable.end.x - w - 8
	if max_x - min_x < 60:
		return
	host.walk_dir = 1 if randf() < 0.5 else -1
	if pos.x - min_x < 100:
		host.walk_dir = 1
	elif max_x - pos.x < 100:
		host.walk_dir = -1
	host.walk_left = randf_range(1.4, 3.8) * host.walk_speed
	host.state = host.S.WALK
	host.turn_target = host.walk_dir * 86.0 * host.MODEL_FACING


static func _start_walk_to(host, target_x: int)-> void:
	if host.walk_cd > 0.0 or host.locked:
		return
	var usable = DisplayServer.screen_get_usable_rect()
	var pos = DisplayServer.window_get_position()
	var w = DisplayServer.window_get_size().x
	var min_x = usable.position.x + 8
	var max_x = usable.end.x - w - 8
	if max_x - min_x < 60:
		return
	var cx = pos.x + w / 2
	var dist = absi(target_x - cx)
	if dist < 60:
		return
	host.walk_dir = 1 if target_x > cx else -1
	# 基本走到位（留一点点余量），之前 *0.62 导致永远差一截，看着像不肯过来
	host.walk_left = clampf(float(mini(dist, 900)) * 0.92, 80.0, 820.0)
	host.state = host.S.WALK
	host.turn_target = host.walk_dir * 86.0 * host.MODEL_FACING


static func _tick_walk_legs(host)-> void:
	if host.skel == null:
		return
	if host.state != host.S.WALK:
		return
	var changed = false
	if host.bone_leg_l >= 0 and host.bone_leg_r >= 0:
		var ph = host.t * 11.5
		# 用 custom pose：它在动画姿态之后叠加，不会被 AnimationPlayer 顶掉
		host.skel.set_bone_pose_rotation(host.bone_leg_l, Quaternion(Vector3(1, 0, 0), sin(ph) * 0.20))
		host.skel.set_bone_pose_rotation(host.bone_leg_r, Quaternion(Vector3(1, 0, 0), -sin(ph) * 0.20))
		changed = true
	if changed:
		host.skel.force_update_all_bone_transforms()


static func _update_walk(host, delta: float)-> void:
	var usable = DisplayServer.screen_get_usable_rect()
	var pos = host.win_pos
	var w = host.win_size.x
	var step = host.walk_speed * delta * host.walk_dir
	var nx = pos.x + int(round(step))
	# 只在右下角一小段区域内溜达，别横穿屏幕中间挡住主人
	var max_x = usable.end.x - w - 48
	var min_x = maxi(usable.position.x + 24, max_x - 360)
	if nx <= min_x or nx >= max_x:
		nx = clampi(nx, min_x, max_x)
		host.walk_dir = -host.walk_dir
		host.turn_target = host.walk_dir * 86.0 * host.MODEL_FACING
	host.NiuWindowGuard.set_position(Vector2i(nx, pos.y))
	host.walk_left -= absf(step)
	host.step_acc += absf(step)
	if host.step_acc > 62.0:
		host.step_acc = 0.0
		host._puff(-0.12 * host.walk_dir)
		# 走路不再播放脚步音效：桌面陪伴时不希望每一步都“咔哒”响。
	host.paws_acc += absf(step)
	if host.paws_acc > 52.0:
		host.paws_acc = 0.0
		host._paw()
	if host.walk_left <= 0.0:
		host.state = host.S.IDLE
		host.turn_target = 0.0
		host.step_acc = 0.0
		# 走完先歇几秒，别让上面的随机动作/跟鼠标逻辑立刻又拉起下一次走路。
		host.walk_cd = randf_range(3.5, 7.0)
		host.next_action = maxf(host.next_action, host.walk_cd + randf_range(1.0, 3.0))


static func _update_drag(host)-> void:
	var m = DisplayServer.mouse_get_position()
	host.drag_vel = m.x - host.drag_prev
	host.drag_prev = m.x
	host.NiuWindowGuard.set_position(m - host.drag_offset)


static func _start_drag(host)-> void:
	host.state = host.S.DRAG
	host.drag_offset = DisplayServer.mouse_get_position() - DisplayServer.window_get_position()
	host.drag_prev = DisplayServer.mouse_get_position().x
	host.drag_vel = 0.0
	host._show_bubble("呀！")
	print("[互动] 开始拖拽")


static func _update_fall(host, delta: float)-> void:
	host.fall_v += 2600.0 * delta
	var pos = DisplayServer.window_get_position()
	var ny = pos.y + int(host.fall_v * delta)
	# 落地时也要留出底部空隙，不然自由落体会直接停在屏幕最底下
	var ground = host._ground_y() - host.BOTTOM_GAP
	if ny >= ground:
		host.NiuWindowGuard.set_position(Vector2i(pos.x, ground))
		host._land(maxf(1.0, host.fall_v / 300.0))
		return
	host.NiuWindowGuard.set_position(Vector2i(pos.x, ny))


static func _play_once(host, name: String)-> void:
	if host.anim == null or not host.anim.has_animation(name):
		return
	host.clip = name
	host.anim.play(name, 0.06)
	host.oneshot_until = host.t + host.anim.get_animation(name).length - 0.05


static func _click_line(host, is_head: bool)-> String:
	if host.affinity >= 80 and is_head:
		return ["哞…最喜欢你了", "多摸一会儿", "嘿嘿"].pick_random()
	if host.affinity >= 40:
		return ["我在呢", "嗯？", "摸摸头", "舒服～"].pick_random()
	return host.LINES_CLICK.pick_random()


static func _update_hover(host)-> void:
	if host.menu_open:
		# 菜单开着时鼠标移走也要复位，不然关掉菜单后身体会一直"卡"在放大状态
		if host.hover:
			host.hover = false
			host.create_tween().tween_property(host, "act_scale", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
		return
	var inside = host._hit(host.get_viewport().get_mouse_position())
	if inside != host.hover:
		host.hover = inside
		host.create_tween().tween_property(host, "act_scale", host.hover_scale if host.hover else 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	# 鼠标凑得很近（但还没碰到）：轻轻蹦一下打招呼
	if not inside and host.near_cd <= 0.0 and host.state == host.S.IDLE and not host.chat_open:
		var reach = 220 if host.state == host.S.SLEEP else 96
		if Rect2i(host.win_pos, host.win_size).grow(reach).has_point(host.mouse_now):
			host.near_cd = 22.0
			if host.state == host.S.SLEEP:
				host._wake_up()
				return
			host._show_bubble(host.LINES_NEAR.pick_random())
			host._pop_hearts(1)
			var tw2 = host.create_tween()
			tw2.tween_property(host, "act_squash", 1.09, 0.12).set_trans(Tween.TRANS_SINE)
			tw2.tween_property(host, "act_squash", 1.0, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


static func _pet_part(host, part: String)-> void:
	host.state = host.S.HAPPY
	host._play_sfx("pop", 1.0 if part == "belly" else 1.1)
	match part:
		"head":
			host._act_once("Rub", 1.1)
			host._show_bubble(host._click_line(true))
			host._pop_hearts(3)
		"feet":
			host._act_once("Happy", 0.9)
			host._show_bubble(host.LINES_FEET.pick_random())
			host._pop_hearts(1)
		"tail":
			host._act_once("Rub", 1.1)
			host._show_bubble(host.LINES_TAIL.pick_random())
			host._pop_hearts(1)
		_:
			host._act_once("Happy", 0.9)
			host._show_bubble(host.LINES_BELLY.pick_random())
			host._pop_hearts(2)
	host.affinity = clampi(host.affinity + 1, 0, 100)
	host.pet_today += 1
	if randf() < 0.45:
		var sy: String = ["❤", "✨", "♪"][randi() % 3]
		host._emoji(sy, 1, Color(1, 0.72, 0.78))
	host._refresh_menu_text()
	host._save_cfg()
	print("[互动] 摸 ", part, " 亲密度=", host.affinity)
	var tw = host.create_tween()
	tw.tween_property(host, "act_squash", 0.9, 0.07).set_ease(Tween.EASE_OUT)
	tw.tween_property(host, "act_squash", 1.0, 0.34).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await host.get_tree().create_timer(0.9).timeout
	if host.state == host.S.HAPPY:
		host.state = host.S.IDLE


static func _go_sleep(host)-> void:
	host.state = host.S.SLEEP
	host._close_ring()
	host._play_sfx("yawn")
	host._show_bubble(host.LINES_SLEEP.pick_random())


static func _wake_up(host)-> void:
	host.state = host.S.IDLE
	host.idle_clock = 0.0
	host.next_action = randf_range(3.0, 6.0)
	host._play_sfx("moo", 1.12)
	host._show_bubble(host.LINES_WAKE.pick_random())
	var tw = host.create_tween()
	tw.tween_property(host, "act_squash", 1.12, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(host, "act_squash", 1.0, 0.3)


static func _update_passthrough(host, delta: float)-> void:
	# 走路/拖拽时窗口一直在动，热区不能等 0.12 秒的固定定时器，
	# 否则点到的是一帧前牛牛所在的位置，表现就是“有时候点不到”。
	if host.win_pos != host.pt_last_win:
		host.pt_last_win = host.win_pos
		host.pt_dirty = true
	if host.state != host.pt_state:
		host.pt_state = host.state
		host.pt_dirty = true
	host.pt_timer -= delta
	if not host.pt_dirty and host.pt_timer > 0.0:
		return
	host.pt_timer = 0.12
	host.pt_dirty = false
	# 窗口最小化/尺寸异常时相机投影会除零，直接跳过这轮
	var wsz = DisplayServer.window_get_size()
	if wsz.x < 8 or wsz.y < 8:
		return
	# 面板/菜单/设置这类"画在牛牛窗口里"的整窗 UI 打开时必须关掉穿透：
	# window_set_mouse_passthrough 设的是窗口区域(SetWindowRgn)，它会把窗口
	# 裁剪成只留牛牛那一块，连画面一起裁掉。
	# 聊天已经改成独立窗口了，这里不用再为它关穿透。
	# 睡着时牛牛是躺倒的，热区按直立姿态算会偏到头顶上方；睡着期间整个窗口都可点，
	# 不然会出现"睡着后怎么点都叫不醒、选项也弹不出来"
	if not host.passthrough or host.menu_open or host.music_panel_open or host.ring_open or host.state == host.S.SLEEP \
			or (host.chat_restore_btn != null and host.chat_restore_btn.visible):
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array())
		host.pt_last = Rect2()
		return
	var r = host._accept_rect()
	if r.size.x <= 2.0 or r.size.y <= 2.0:
		return
	if host.pt_last.size != Vector2.ZERO and absf(r.position.x - host.pt_last.position.x) < 2.0 \
			and absf(r.position.y - host.pt_last.position.y) < 2.0 \
			and absf(r.size.x - host.pt_last.size.x) < 2.0 and absf(r.size.y - host.pt_last.size.y) < 2.0:
		return
	host.pt_last = r
	DisplayServer.window_set_mouse_passthrough(PackedVector2Array([
		r.position,
		r.position + Vector2(r.size.x, 0),
		r.position + r.size,
		r.position + Vector2(0, r.size.y),
	]))


static func _body_window_rect(host)-> Rect2:
	var vp = host.get_viewport().get_visible_rect().size
	var k = Vector2(DisplayServer.window_get_size()) / vp
	var xf = host.rig.global_transform
	var mn = Vector2(INF, INF)
	var mx = Vector2(-INF, -INF)
	for i in 8:
		var s = host.cam.unproject_position(xf * host.body_aabb.get_endpoint(i))
		mn = Vector2(minf(mn.x, s.x), minf(mn.y, s.y))
		mx = Vector2(maxf(mx.x, s.x), maxf(mx.y, s.y))
	return Rect2(mn * k, (mx - mn) * k)


static func _bar_button(host, tag: String, tip: String, col: Color, cw := 62.0)-> PanelContainer:
	var sk = host._skin()
	var pc = PanelContainer.new()
	pc.custom_minimum_size = Vector2(cw, 64)
	pc.size = Vector2(cw, 64)
	var sb = StyleBoxFlat.new()
	sb.bg_color = sk["card"]
	sb.bg_color.a = 0.96
	sb.set_corner_radius_all(20)
	sb.set_border_width_all(2)
	sb.border_color = Color(col.r, col.g, col.b, 0.85)
	sb.shadow_color = sk["shadow"]
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 6)
	pc.add_theme_stylebox_override("panel", sb)
	var vb = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", -2)
	var l1 = Label.new()
	l1.text = tag
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.add_theme_font_override("font", host.ui_font)
	l1.add_theme_font_size_override("font_size", int(minf(22.0, cw * 0.40)))
	l1.add_theme_color_override("font_color", sk["text"])
	var l2 = Label.new()
	l2.text = tip
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.add_theme_font_override("font", host.ui_font)
	l2.add_theme_font_size_override("font_size", int(clampf(cw * 0.18, 8.0, 11.0)))
	l2.add_theme_color_override("font_color", sk["sub"])
	l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(l1)
	vb.add_child(l2)
	pc.add_child(vb)
	pc.mouse_filter = Control.MOUSE_FILTER_STOP
	pc.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			host._bar_do(tip)
	)
	pc.mouse_entered.connect(func(): pc.modulate = Color(1.08, 1.08, 1.08, 1.0))
	pc.mouse_exited.connect(func(): pc.modulate = Color.WHITE)
	return pc


static func _open_ring(host, at: Vector2)-> void:
	# 设置面板 / 聊天 / 右键菜单开着的时候不要再弹工具带，否则会盖在面板上。
	# 但窗口用右上角 ✕ 关掉后标记可能还残留，先按"窗口是否真的可见"自愈一次，
	# 否则一次关窗就可能让工具带永远弹不出来。
	if host.set_open and (host.set_win == null or not host.set_win.visible):
		host.set_open = false
	if host.music_panel_open and (host.music_win == null or not host.music_win.visible):
		host.music_panel_open = false
	if host.chat_open and (host.chat_win == null or not host.chat_win.visible \
			or host.chat_win.mode == Window.MODE_MINIMIZED or not host.chat_wanted_open):
		host.chat_open = false
	if host.menu_open and (host.menu == null or not host.menu.visible):
		host.menu_open = false
	if host.set_open or host.menu_open or host.music_panel_open:
		# 面板开着也允许摸牛牛：不弹工具带，直接给一个摸头/摸肚子反馈。
		host._pet_part(host._part_at(at))
		return
	host._close_menu()
	host._close_ring()
	# 工具带画在牛牛窗口底部，超出身体热区。穿透窗口会把底部裁掉，
	# 表现就是“点了有反应，但工具栏不显示/显示一半”。开环前先整个窗口解除裁剪。
	host._clear_passthrough_now()
	host.ring_open = true
	# 打开的那一刻就把"摸哪里"算好：之后模型可能转身/走动，再按坐标算会打空
	host.ring_part = host._part_at(at)
	host.state = host.S.IDLE
	host.next_action = 6.0
	var vp = host.get_viewport().get_visible_rect().size
	var items = [
		["干", "干活", Color(0.45, 0.82, 0.72)],
		["聊", "聊天", Color(0.55, 0.78, 1.0)],
		["玩", "玩耍", Color(1.0, 0.85, 0.45)],
		["歌", "唱歌", Color(0.85, 0.62, 1.0)],
		["亲", "亲香", Color(1.0, 0.62, 0.82)],
		["睡", "睡觉", Color(0.72, 0.8, 0.98)],
		["⚙", "设置", Color(0.66, 0.74, 0.9)],
	]
	var n = items.size()
	var pad = 8.0
	var gap = 3.0
	var ch = 64.0
	# 格子宽度按窗口宽度自适应：缩小窗口时 8 个键也不会被挤出界
	var cw = floorf(minf(66.0, (vp.x - pad * 2.0 - gap * float(n - 1)) / float(n)))
	var total = float(n) * cw + float(n - 1) * gap
	var x0 = floorf((vp.x - total) * 0.5)
	var y0 = vp.y - ch - 18.0
	host.ring = Control.new()
	host.ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.ring.size = vp
	host.ui.add_child(host.ring)
	if host.music_bar:
		host.music_bar.visible = false
	for i in n:
		var it = items[i]
		var b = host._bar_button(str(it[0]), str(it[1]), it[2], cw)
		var target = Vector2(x0 + float(i) * (cw + gap), y0)
		b.position = Vector2(target.x, y0 + 26.0)
		b.pivot_offset = Vector2(cw * 0.5, ch * 0.5)
		b.scale = Vector2(0.8, 0.8)
		b.modulate.a = 0.0
		host.ring.add_child(b)
		var tw = host.create_tween()
		tw.set_parallel(true)
		tw.tween_property(b, "position", target, 0.22).set_delay(i * 0.018).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE, 0.22).set_delay(i * 0.018).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate:a", 1.0, 0.14).set_delay(i * 0.018)
	host.ring_rect = Rect2(x0 - 6.0, y0 - 6.0, total + 12.0, ch + 18.0)
	host._play_sfx("pop", 1.25)


static func _close_ring(host)-> void:
	host.ring_open = false
	host.ring_rect = Rect2()
	if host.ring:
		host.ring.queue_free()
		host.ring = null
	host._request_passthrough_update()


static func _bar_do(host, act: String)-> void:
	var part = host.ring_part
	host._close_ring()
	match act:
		"干活":
			host._open_work_skills()
		"聊天":
			host._open_chat("chat")
		"玩耍":
			host._play_game()
		"唱歌":
			host._open_music_panel()
		"亲香":
			host._kiss()
		"睡觉":
			host._toggle_sleep()
		"设置":
			host._toggle_set(true)


static func _open_work_skills(host)-> void:
	# 互动盘原来的“摸”改成“干活”：点本体仍然可以摸，工具带不再占一个格子
	host._open_chat("work")
	host._chat_status("桌面 / 浏览器 / 代码技能已接入")
	var state := str(host.mcp_last_status)
	var text := "我现在能直接干活了：\n" \
		+ "· 桌面：截图、看窗口、点击、输入、快捷键、开软件\n" \
		+ "· 浏览器：复用你登录的 Chrome/Edge 打开、读正文、点击、填表、截图\n" \
		+ "· 网页：读普通网页正文，长文自动截断\n" \
		+ "· 代码：现场写 Python 并运行，结果贴回来\n" \
		+ "· 文件：桌面便签、文件夹、桌面清单\n" \
		+ "现在的技能状态：" + state + "。\n" \
		+ "想让我做哪一件，直接说；点我身体还是可以摸我。"
	host._append_chat("牛牛", text, Color(0.86, 0.94, 0.9))
	host._show_bubble("我可以干活啦")
	host._play_once("Talk")
	host.talk_until = host.t + 4.0
	NiuAgentLog.proactive(host, "work_menu", {"status": state})


static func _play_game(host)-> void:
	var me: String = ["✊", "✌", "✋"].pick_random()
	var you: String = ["✊", "✌", "✋"].pick_random()
	var res = ""
	if me == you:
		res = "平手！再来"
	elif (me == "✊" and you == "✌") or (me == "✌" and you == "✋") or (me == "✋" and you == "✊"):
		res = "我赢啦～哞！"
		host.affinity = clampi(host.affinity + 1, 0, 100)
	else:
		res = "你赢了…哼"
	host._act_once("Happy", 1.0)
	host._show_bubble("我出" + me + " 你出" + you + "，" + res)
	host._emoji(me, 1, Color(1, 0.9, 0.55), 36)
	host._play_sfx("happy" if res.begins_with("我赢") else "nope")


static func _show_local_library(host)-> void:
	if host.music == null:
		return
	var dir: String = host.music.download_dir()
	host.music_raw = host.music.local_files(dir)
	host.music_shown = host.music_raw
	host._fill_music_list(host.music_raw, "")
	if host.music_raw.is_empty():
		host._music_note("本地还没有歌，下载目录是 %s" % dir)
		return
	# 老缓存的名字是 b_BVxxx，先把前几首的真名补回来，再刷一次列表
	host._music_note("正在认歌名…")
	await host.music.resolve_missing_names(host.music_raw, 8)
	host.music_raw = host.music.local_files(dir)
	host.music_shown = host.music_raw
	host._fill_music_list(host.music_raw, "")


static func _play_by_title(host, title: String, artist := "")-> void:
	if host.music == null:
		return
	title = title.strip_edges()
	if title == "":
		return
	# 记住这次真点了哪首："放错了"就重放它
	host.pending_song = title
	if artist != "":
		host.pending_artist = artist
	# 先看本地缓存里有没有（放过的歌都存着，命中就零延迟不耗流量）
	var loc = host._find_local_song(title, artist)
	if not loc.is_empty():
		host._show_bubble("♪ 本地《" + title + "》")
		print("[点歌] 本地命中 ", str(loc.get("path", "")))
		host.music.play_from([loc], 0)
		return
	var q = title if artist == "" else title + " " + artist
	var list: Array = await host.music.search(q)
	print("[点歌] ", q, " → ", list.size(), " 首")
	if list.is_empty():
		host._show_bubble("没搜到《" + title + "》")
		return
	var best = host._pick_song(list, title, artist)
	var best_list = list
	# 只给歌名时，酷我第一页常是伴奏/翻唱/别人的版本：
	# 不是曲库常驻歌手唱的，就带上他们再搜，找到原版为止
	if artist == "" and (best < 0 or not host._song_is_good(list[best] as Dictionary, title, "")
			or not host.music.SINGERS.has(str((list[best] as Dictionary).get("artist", "")).strip_edges())):
		for who in host.music.SINGERS:
			var l2: Array = await host.music.search(title + " " + who)
			var b2 = host._pick_song(l2, title, who)
			if b2 >= 0 and host._song_is_good(l2[b2] as Dictionary, title, who):
				best_list = l2
				best = b2
				break
	if best < 0:
		best = 0
	host._show_bubble("♪ 来《" + title + "》")
	print("[点歌] 选 ", str((best_list[best] as Dictionary).get("artist", "")), " - ", str((best_list[best] as Dictionary).get("name", "")))
	host.music.play_from(best_list, best)


static func _open_menu(host, pos: Vector2)-> void:
	host.menu_open = true
	host.menu.visible = true
	host._clear_passthrough_now()
	host.menu.reset_size()
	var vp = host.get_viewport().get_visible_rect().size
	host.menu.position = Vector2(
		clampf(pos.x, 6.0, maxf(6.0, vp.x - host.menu.size.x - 6.0)),
		clampf(pos.y, 6.0, maxf(6.0, vp.y - host.menu.size.y - 6.0))
	)
	host.menu.modulate.a = 0.0
	host.create_tween().tween_property(host.menu, "modulate:a", 1.0, 0.12)
	host.state = host.S.IDLE


static func _toggle_on_top(host)-> void:
	host.on_top = not host.on_top
	host.NiuWindowGuard.set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, host.on_top)
	if host.chat_win:
		host.chat_win.always_on_top = false
	host._refresh_menu_text()
	if host.set_panel:
		host._sync_settings()
	host._save_cfg()


static func _reset_pet_pos(host)-> void:
	var usable = DisplayServer.screen_get_usable_rect()
	var win = DisplayServer.window_get_size()
	host.NiuWindowGuard.set_position(Vector2i(
		usable.position.x + usable.size.x - win.x - 32,
		usable.position.y + usable.size.y - win.y - 32))
	host._save_cfg()


static func _toggle_follow(host)-> void:
	host.follow_mouse = not host.follow_mouse
	host._show_bubble("我跟着你走～" if host.follow_mouse else "我就在这儿待着")
	host._refresh_menu_text()
	host._save_cfg()


static func _toggle_sound(host)-> void:
	host.sound_on = not host.sound_on
	if host.sound_on:
		host._play_sfx("pop", 1.0)
	host._show_bubble("声音打开啦" if host.sound_on else "好的，我安静一点")
	host._refresh_menu_text()
	host._save_cfg()


static func _toggle_lock(host)-> void:
	host.locked = not host.locked
	if host.locked and host.state == host.S.WALK:
		host.state = host.S.IDLE
		host.turn_target = 0.0
		host.walk_left = 0.0
		host.step_acc = 0.0
	host._show_bubble("钉在这儿了，不乱跑" if host.locked else "我又能跑啦")
	host._refresh_menu_text()
	host._save_cfg()


static func _toggle_sleep(host)-> void:
	if host.state == host.S.SLEEP:
		host._wake_up()
	else:
		host._go_sleep()


static func _refresh_menu_text(host)-> void:
	if host.menu == null:
		return
	var b1 = host.menu.find_child("mi_ontop", true, false) as Button
	if b1:
		b1.text = host._t("置顶：开", "Always on top: on") if host.on_top else host._t("置顶：关", "Always on top: off")
	var b2 = host.menu.find_child("mi_pass", true, false) as Button
	if b2:
		b2.text = host._t("鼠标穿透：开", "Click-through: on") if host.passthrough else host._t("鼠标穿透：关", "Click-through: off")
	var b3 = host.menu.find_child("mi_chat", true, false) as Button
	if b3:
		var lvl = ""
		if host.affinity >= 80:
			lvl = host._t("（黏人）", " (clingy)")
		elif host.affinity >= 40:
			lvl = host._t("（熟络）", " (close)")
		b3.text = host._t("跟我聊天… ❤%d%s", "Chat with me… ❤%d%s") % [host.affinity, lvl]
	var b4 = host.menu.find_child("mi_follow", true, false) as Button
	if b4:
		b4.text = host._t("跟着鼠标走：开", "Follow mouse: on") if host.follow_mouse else host._t("跟着鼠标走：关", "Follow mouse: off")
	var b5 = host.menu.find_child("mi_say", true, false) as Button
	if b5:
		b5.text = (host._t("说句话 · 今天被摸 %d 次", "Say something · petted %d times today") % host.pet_today) if host.pet_today > 0 else host._t("说句话", "Say something")
	var b6 = host.menu.find_child("mi_sound", true, false) as Button
	if b6:
		b6.text = host._t("声音：开", "Sound: on") if host.sound_on else host._t("声音：关", "Sound: off")
	var b7 = host.menu.find_child("mi_lock", true, false) as Button
	if b7:
		b7.text = host._t("锁定位置：开", "Lock position: on") if host.locked else host._t("锁定位置：关", "Lock position: off")
	var bis = host.menu.find_child("mi_settings", true, false) as Button
	if bis:
		bis.text = host._t("⚙ 设置…  亮度%d%%", "⚙ Settings…  brightness %d%%") % int(round(host.user_bright * 100.0))
	host._apply_menu_language()


static func _apply_menu_language(host)-> void:
	if host.menu == null:
		return
	var labels = {
		"mi_music": ["♪ 音乐…", "♪ Music…"],
		"mi_sleep": ["睡一会儿 / 叫醒", "Sleep / Wake"],
		"mi_home": ["回到右下角", "Back to corner"],
		"mi_quit": ["退出", "Quit"],
	}
	for key in labels:
		var b = host.menu.find_child(str(key), true, false) as Button
		if b:
			var pair: Array = labels[key]
			b.text = host._t(str(pair[0]), str(pair[1]))


static func _toggle_set(host, force := false)-> void:
	if host.set_panel == null:
		return
	host.set_open = force if force else not host.set_open
	if host.set_open:
		host.setwin_drag = false
		host._place_set_win()
		if host.set_win:
			host.set_win.visible = true
			host.set_win.grab_focus()
			host._park_pet_for_panel(Rect2(Vector2(host.set_win.position), Vector2(host.set_win.size)))
		host.set_panel.visible = true
		if host.set_scroll:
			host.set_scroll.scroll_vertical = 0
		host._apply_settings_skin()
		host.set_panel.modulate.a = 0.0
		host.set_panel.scale = Vector2(0.96, 0.96)
		var tw = host.create_tween()
		tw.set_parallel(true)
		tw.tween_property(host.set_panel, "modulate:a", 1.0, 0.16)
		tw.tween_property(host.set_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		host._sync_settings()
	else:
		host.set_panel.visible = false
		if host.set_win:
			host.set_win.visible = false
	host._save_cfg()


static func _place_set_win(host)-> void:
	if host.set_win == null:
		return
	host.set_win.position = host._place_window_away_from_pet(host.set_win.size, 60)


static func _toggle_lang(host)-> void:
	host.lang = "en" if host.lang == "zh" else "zh"
	host._apply_language()
	host._sync_settings()
	host._save_cfg()


static func _apply_pet_theme(host)-> void:
	var sk = host._skin()
	var card: Color = sk["card"]
	var card_fill = card
	card_fill.a = 1.0
	var border: Color = sk["border"]
	var accent: Color = sk["accent"]
	if host.bubble:
		var bs = StyleBoxFlat.new()
		bs.bg_color = card_fill
		bs.set_corner_radius_all(20)
		bs.set_border_width_all(1)
		bs.border_color = border
		bs.shadow_color = sk["shadow"]
		bs.shadow_size = 12
		bs.shadow_offset = Vector2(0, 5)
		host.bubble.add_theme_stylebox_override("panel", bs)
		host.bubble_label.add_theme_color_override("font_color", sk["text"])
	if host.menu:
		host.NiuPetMenu.apply_skin(host.menu, sk)
	if host.music_panel:
		var mps = StyleBoxFlat.new()
		var msurf = host._music_surface(sk)
		mps.bg_color = msurf
		mps.bg_color.a = 1.0
		mps.set_corner_radius_all(28)
		mps.set_border_width_all(1)
		mps.border_color = border
		mps.shadow_color = sk["shadow"]
		mps.shadow_size = 28
		mps.shadow_offset = Vector2(0, 14)
		host.music_panel.add_theme_stylebox_override("panel", mps)
		for l in host.music_panel.find_children("*", "Label", true, false):
			(l as Label).add_theme_color_override("font_color", sk["text"])
		for b in host.music_panel.find_children("*", "Button", true, false):
			var mb = b as Button
			if mb.has_meta("music_action"):
				continue
			mb.add_theme_color_override("font_color", sk["text"])
			mb.add_theme_color_override("font_hover_color", sk["accent_ink"])
			var mbs2 = host._panel_style(msurf.lightened(0.05), 10, border)
			mbs2.bg_color.a = 0.92
			mb.add_theme_stylebox_override("normal", mbs2)
			var mbh = host._panel_style(accent, 10, accent)
			mbh.bg_color.a = 0.34
			mb.add_theme_stylebox_override("hover", mbh)
			mb.add_theme_stylebox_override("pressed", mbh)
		for ck in host.music_panel.find_children("*", "CheckBox", true, false):
			(ck as CheckBox).add_theme_color_override("font_color", sk["text"])
			(ck as CheckBox).add_theme_color_override("font_hover_color", sk["accent_ink"])
		host.music_status.add_theme_color_override("font_color", sk["sub"])
		if host.music_now:
			host.music_now.add_theme_color_override("font_color", sk["sub"])
		host.music_search.add_theme_color_override("font_color", sk["text"])
		host.music_search.add_theme_color_override("font_placeholder_color", sk["sub"])
		var search_bg = msurf.lightened(0.06)
		host.music_search.add_theme_stylebox_override("normal", host._panel_style(search_bg, 12, border))
		host.music_search.add_theme_stylebox_override("focus", host._panel_style(search_bg, 12, accent))
	if host.music_bar:
		var mbs = StyleBoxFlat.new()
		mbs.bg_color = card
		mbs.bg_color.a = 1.0
		mbs.set_corner_radius_all(16)
		mbs.set_border_width_all(1)
		mbs.border_color = border
		mbs.shadow_color = sk["shadow"]
		mbs.shadow_size = 10
		mbs.shadow_offset = Vector2(0, 4)
		host.music_bar.add_theme_stylebox_override("panel", mbs)
		if host.music_title:
			host.music_title.add_theme_color_override("font_color", sk["text"])
		if host.music_lyric:
			host.music_lyric.add_theme_color_override("font_color", sk["sub"])
		for mb in host.music_bar.find_children("*", "Button", true, false):
			(mb as Button).add_theme_color_override("font_color", sk["text"])
			# 播放条本体是浅色卡片，host.hover 不能再刷成白色，否则图标直接消失
			(mb as Button).add_theme_color_override("font_hover_color", sk["accent"])


static func _toggle_settings(host, force := false)-> void:
	var row = host.chat_panel.find_child("setrow", true, false) as Control
	if row:
		row.visible = force or not row.visible
		if row.visible:
			var ki = host.chat_panel.find_child("key_input", true, false) as LineEdit
			if ki:
				ki.text = host.api_key
				ki.grab_focus()


static func _place_window_away_from_pet(host, win_size: Vector2i, gap := 24)-> Vector2i:
	var usr = DisplayServer.screen_get_usable_rect()
	var pet = Rect2(Vector2(DisplayServer.window_get_position()), Vector2(DisplayServer.window_get_size()))
	return host.NiuWindowController.place_away(win_size, gap, pet, usr)


## 聊天/设置这类大窗口万一还是压到牛牛，就把牛牛挪到最近的空角落，
## 保证聊天开着也能点到它，而不是被窗口盖住。
static func _park_pet_for_panel(host, panel: Rect2)-> void:
	var pet = Rect2(Vector2(DisplayServer.window_get_position()), Vector2(DisplayServer.window_get_size()))
	if not pet.intersects(panel.grow(6.0)):
		return
	var usr = DisplayServer.screen_get_usable_rect()
	var sz = Vector2(pet.size)
	var spots: Array = [
		Vector2(usr.end.x - sz.x - 24.0, usr.end.y - sz.y - 64.0),
		Vector2(usr.end.x - sz.x - 24.0, usr.position.y + 24.0),
		Vector2(usr.position.x + 24.0, usr.end.y - sz.y - 64.0),
		Vector2(usr.position.x + 24.0, usr.position.y + 24.0),
	]
	for s in spots:
		var r := Rect2(s, sz)
		if not r.intersects(panel.grow(6.0)) and usr.grow(-4.0).encloses(r):
			var pos := Vector2i(roundi(r.position.x), roundi(r.position.y))
			host.win_pos = pos
			DisplayServer.window_set_position(pos)
			host.pt_dirty = true
			return


static func _debug_walk(host, d: int)-> void:
	host._start_walk()
	host.walk_dir = d
	host.turn_target = d * 62.0 * host.MODEL_FACING


static func _debug_biliplay(host)-> void:
	host._open_music_panel()
	host.music_search.text = "许嵩 如果当时"
	await host._do_music_search()
	await host.get_tree().create_timer(0.6).timeout
	var b0 = host._row_btn(0)
	if b0 != null:
		b0.pressed.emit()


static func _debug_kuwoplay(host)-> void:
	host._open_music_panel()
	host.music_search.text = "许嵩"
	await host._do_music_search()
	await host.get_tree().create_timer(0.6).timeout
	var bl = host._row_btn(host.music_list_box.get_child_count() - 1) if host.music_list_box != null else null
	if bl != null:
		bl.pressed.emit()


static func _debug_locplay(host)-> void:
	host._open_music_panel()
	await host.get_tree().create_timer(0.4).timeout
	host._show_local_library()
	var target = -1
	for i in host.music_shown.size():
		if str((host.music_shown[i] as Dictionary).get("name", "")).begins_with("B站 BV"):
			target = i
			break
	if target < 0 and host.music_shown.size() > 0:
		target = 0
	print("[自测] 本地 ", host.music_shown.size(), " 首，点第 ", target)
	if target >= 0:
		var b = host._row_btn(target)
		if b:
			b.pressed.emit()
		else:
			print("[自测] 拿不到行按钮")

static func _ground_y(host)-> int:
	var usable = DisplayServer.screen_get_usable_rect()
	return usable.end.y - int(round(host.feet_px)) - 2


static func _close_menu(host)-> void:
	host.menu_open = false
	host.menu.visible = false


static func _toggle_passthrough(host)-> void:
	host.passthrough = not host.passthrough
	host._refresh_menu_text()


static func _refront(host, id: int)-> void:
	if id != 0 and DisplayServer.window_is_focused(id) == false:
		DisplayServer.window_move_to_foreground(id)


static func _request_passthrough_update(host)-> void:
	host.pt_dirty = true
	host.pt_timer = 0.0


static func _set_zoom(host, z: float)-> void:
	host.zoom = z
	host._apply_zoom(true)

