extends RefCounted

# 从 main.gd 成组搬出（2026-12-06），逐函数包装回主脚本，行为不变。

static func _ready(host)-> void:
	host._parse_flags()
	if not host.mobile_mode and not EventBus.show_bubble.is_connected(host._draw_bubble):
		EventBus.show_bubble.connect(host._draw_bubble)
	if not EventBus.passthrough_dirty.is_connected(host._request_passthrough_update):
		EventBus.passthrough_dirty.connect(host._request_passthrough_update)
	if not EventBus.ai_response_received.is_connected(host._on_ai_tool_call):
		EventBus.ai_response_received.connect(host._on_ai_tool_call)
	if not EventBus.trigger_ai_request.is_connected(host._on_trigger_ai_request):
		EventBus.trigger_ai_request.connect(host._on_trigger_ai_request)
	# 手机端只设置画布缩放与全屏，不碰 Windows 的置顶/透明/无边框。
	if host.mobile_mode:
		host._setup_mobile_window()
	else:
		host._setup_window()
	await host.get_tree().process_frame
	if not host.mobile_mode:
		host.NiuWindowGuard.settle()
	# 截图自测时不受单例限制（否则桌面上开着牛牛就没法截图验证）
	if not host.mobile_mode and host.dbg_shot == "" and host._other_alive():
		print("[单例] 桌面上已经有一只牛牛了，这个进程退出")
		host.get_tree().quit()
		return
	if not host.mobile_mode:
		host._write_alive()
	host._setup_camera()
	host._setup_lights()
	if host.mobile_mode:
		# 竖屏：正交相机以“宽度”为准，保证牛牛不会被左右裁掉。
		host.cam.keep_aspect = Camera3D.KEEP_WIDTH
		host.cam.size = 2.05
		host.cam.position = Vector3(0, 0.14, 5)
	await host.get_tree().process_frame
	host.body_aabb = host._compute_aabb()
	host.feet_px = host._calc_feet_px()
	host.anim = host.model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if host.anim:
		# 只播一次的动画设 LOOP_NONE；坐着/嚼草/说话这些要保持循环
		for one in ["Happy", "Wave", "Stretch"]:
			var an = host.anim.get_animation(one)
			if an:
				an.loop_mode = Animation.LOOP_NONE
		# 循环动画必须显式设成 LOOP_LINEAR：glTF 导入默认不循环，
		# 播完 0.8 秒就定格在最后一帧，看着像"站着被平移"
		for looped in ["Idle", "Walk", "Talk", "Eat", "Sit", "Rub"]:
			var an2 = host.anim.get_animation(looped)
			if an2:
				an2.loop_mode = Animation.LOOP_LINEAR
		host.clip = "Idle"
		host.anim.play("Idle", 0.0)
	else:
		push_warning("没有找到 AnimationPlayer，动画不会播放")
	if not host.no_shadow:
		host._add_shadow()
	host._add_quilt()
	host._add_lids()
	if host.flat_mat:
		for mi2 in host.model.find_children("*", "MeshInstance3D", true, false):
			var fm = StandardMaterial3D.new()
			fm.albedo_color = Color(0.85, 0.84, 0.82)
			fm.roughness = 0.85
			if host.unlit:
				fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi2.material_override = fm
	if host.no_normal:
		for mi in host.model.find_children("*", "MeshInstance3D", true, false):
			var mm: Material = mi.get_active_material(0)
			if mm is StandardMaterial3D:
				var dup: StandardMaterial3D = mm.duplicate()
				dup.normal_enabled = false
				mi.material_override = dup
	host._fix_texture_filter()
	# 11 段音效是当场算波形的，同步跑会在开场卡几十毫秒，丢到下一帧算
	host.call_deferred("_build_sfx")
	# 内置音乐播放器（自己搜歌、取直链、下载、播放）
	host.music = load("res://scripts/audio/music.gd").new()
	host.music.name = "Music"
	host.add_child(host.music)
	host.music.track_changed.connect(host._on_track_changed)
	host.music.failed.connect(func(msg: String): host._show_bubble(msg))
	host.music.state_changed.connect(host._on_music_state)
	if host.mobile_mode:
		host.ui_font = SystemFont.new()
		host.ui_font.font_names = PackedStringArray(["Noto Sans CJK SC", "Noto Sans", "Droid Sans Fallback", "Microsoft YaHei UI"])
	else:
		host._build_ui()
	if not host.mobile_mode and not host.get_window().files_dropped.is_connected(host._on_files_dropped):
		host.get_window().files_dropped.connect(host._on_files_dropped)
	host._ensure_data_dir()
	host._load_cfg()
	if host.mobile_mode:
		host.mobile_ui = load("res://scripts/mobile/mobile_ui.gd").new()
		host.mobile_ui.name = "MobileUI"
		host.add_child(host.mobile_ui)
		host.mobile_ui.setup(host)
		host.mobile_ui.sync_from_cfg()
	# 本地 MCP 桥：先启动/探活，不等它；第一次用桌面技能时如果还没好会排队
	if not host.mobile_mode:
		host._mcp_start()
	# 先把磁盘里的聊天记录读进内存，避免第一次自动保存时把旧记录整份覆盖掉。
	host.chat_hist_all = host._chat_read_all()
	host.music.set_volume(host.sfx_vol)
	if not host.mobile_mode:
		host._apply_zoom(false)
	await host.get_tree().process_frame
	if host.mobile_mode:
		# 手机版不做“从屏幕上方掉落”的桌面窗口动画，直接站到画面中央。
		host.state = host.S.IDLE
		host.next_action = randf_range(host.idle_wait.x, host.idle_wait.y)
	else:
		# 开场：从上方掉下来，落地，打招呼
		host.state = host.S.FALL
		host.fall_v = 300.0
		var p = DisplayServer.window_get_position()
		host.NiuWindowGuard.set_position(Vector2i(p.x, host._ground_y() - host.BOTTOM_GAP - 260))
		host.next_action = randf_range(host.idle_wait.x, host.idle_wait.y)
	host._bump_buddy_day()
	host._setup_weather()
	var mem = host._remember_line()
	if mem != "":
		host._show_bubble_later(mem, 10.0)
	host._show_bubble(host._greet_line())
	host._play_once("Wave")
	host.booted = true
	print("[桌宠] 就绪 · 包围盒=", host.body_aabb, " 脚底像素=", host.feet_px)
	host.skel = host.model.find_child("Skeleton3D", true, false) as Skeleton3D
	if host.skel:
		host.bone_leg_l = host.skel.find_bone("leg.L")
		if host.bone_leg_l < 0: host.bone_leg_l = host.skel.find_bone("leg_L")
		host.bone_leg_r = host.skel.find_bone("leg.R")
		if host.bone_leg_r < 0: host.bone_leg_r = host.skel.find_bone("leg_R")
		host.bone_neck = host.skel.find_bone("neck")
		if host.bone_neck < 0: host.bone_neck = host.skel.find_bone("Neck")
		host.bone_ear_l = host.skel.find_bone("ear.L")
		if host.bone_ear_l < 0: host.bone_ear_l = host.skel.find_bone("ear_L")
		host.bone_ear_r = host.skel.find_bone("ear.R")
		if host.bone_ear_r < 0: host.bone_ear_r = host.skel.find_bone("ear_R")
		host.bone_head = host.skel.find_bone("head")
		if host.bone_head < 0: host.bone_head = host.skel.find_bone("Head")
		if host.bone_head >= 0:
			host.skel.force_update_all_bone_transforms()
			host.head_rest = host.skel.get_bone_global_pose(host.bone_head)
			host.eye_head_local.clear()
			for ep in host.EYE_POS:
				var eye_skel: Vector3 = host.skel.global_transform.affine_inverse() * host.model.to_global(ep)
				host.eye_head_local.append(host.head_rest.affine_inverse() * eye_skel)
			host.head_rest_ok = true
		if host.bone_neck >= 0:
			host.bob_mod = load("res://scripts/model/bob_mod.gd").new()
			host.bob_mod.name = "BobMod"
			host.bob_mod.bone = host.bone_neck
			host.skel.add_child(host.bob_mod)
		if host.bone_ear_l >= 0 or host.bone_ear_r >= 0:
			host.ear_mod = load("res://scripts/model/ear_lock_mod.gd").new()
			host.ear_mod.name = "EarLockMod"
			host.ear_mod.bone_l = host.bone_ear_l
			host.ear_mod.bone_r = host.bone_ear_r
			host.skel.add_child(host.ear_mod)
			host.ear_mod.lock_to_animation(host.anim)
		print("[骨骼] legL=", host.bone_leg_l, " legR=", host.bone_leg_r, " earL=", host.bone_ear_l, " earR=", host.bone_ear_r, " neck=", host.bone_neck, " head=", host.bone_head, " mod=", host.bob_mod != null, " earMod=", host.ear_mod != null, " 总数=", host.skel.get_bone_count())
	if host.anim:
		# 耳朵不要跟着任何动画甩：所有耳朵旋转轨道直接停用，
		# 让耳朵稳定停在模型静止姿态，避免走路/卖萌时穿进头里。
		var ear_tracks := 0
		for an4 in host.anim.get_animation_list():
			var aa4 = host.anim.get_animation(an4)
			for ti in aa4.get_track_count():
				if str(aa4.track_get_path(ti)).to_lower().contains("ear"):
					aa4.track_set_enabled(ti, false)
					ear_tracks += 1
		print("[耳朵] 已停用耳朵动画轨道 ", ear_tracks, " 条")
		for an3 in host.anim.get_animation_list():
			var aa = host.anim.get_animation(an3)
			print("[动画] ", an3, " tracks=", aa.get_track_count(), " len=", aa.length)
	print("[环境] usable=", DisplayServer.screen_get_usable_rect(), " screen=", DisplayServer.screen_get_size(), " ground=", host._ground_y())
	var pe = load("res://scripts/core/proactive_engine.gd").new()
	pe.name = "ProactiveEngine"
	host.add_child(pe)
	if not host.mobile_mode:
		host._debug_run()


static func _tick_mobile(host, delta: float)-> void:
	if not host.app_active:
		return
	host.t += delta
	host.idle_clock += delta
	host.feed_cd = maxf(0.0, host.feed_cd - delta)
	host.near_cd = maxf(0.0, host.near_cd - delta)
	host.walk_cd = maxf(0.0, host.walk_cd - delta)
	if host.cfg_dirty:
		host.cfg_timer -= delta
		if host.cfg_timer <= 0.0:
			host._save_cfg_now()
	# 页面会完整盖住 3D 牛牛：非首页时把模型整个停掉，不只降频。
	# 这样聊天/图库/设置页不再白白跑骨骼、眨眼、bob 和灯光。
	var home_visible := true
	if host.mobile_ui != null:
		home_visible = host.mobile_ui.current_page == "" and not host.mobile_ui.page_open
	if host.rig != null:
		host.rig.visible = home_visible
	if home_visible:
		host.light_timer += delta
		if host.light_timer > 0.5:
			host.light_timer = 0.0
			host._apply_light()
		if host.state == host.S.SLEEP:
			host.zzz_timer -= delta
			if host.zzz_timer <= 0.0:
				host.zzz_timer = 2.2
				host._float_zzz()
		if host.state == host.S.IDLE:
			host._tick_idle(delta)
		host._tick_blink(delta)
		host._apply_pose(delta)
		host._tick_bob()
	# 表情计时和聊天 UI 不依赖 3D 可见性，继续走。
	host._tick_stickers(delta)
	if host.mobile_ui != null:
		host.mobile_ui.tick(delta)


static func _process(host, delta: float)-> void:
	# host._ready 里有 await（单实例检查、等模型就绪），这期间 host._process 已经会被调用，
	# 那时 UI / 字体 / 动画都还没建好，直接跳过，避免空引用报错
	if not host.booted:
		return
	if host.mobile_mode:
		_tick_mobile(host, delta)
		return
	host.t += delta
	# 一帧只问一次系统，后面全用缓存
	host.mouse_now = DisplayServer.mouse_get_position()
	host.win_pos = DisplayServer.window_get_position()
	host.win_size = DisplayServer.window_get_size()
	host._tick_chat_drag()
	host._tick_chat_resize()
	host.idle_clock += delta
	host.feed_cd = maxf(0.0, host.feed_cd - delta)
	host.near_cd = maxf(0.0, host.near_cd - delta)
	host.walk_cd = maxf(0.0, host.walk_cd - delta)
	host.chatter_cd = maxf(0.0, host.chatter_cd - delta)

	# 鼠标有没有在动：静止久了就"关心一下"
	var mp = host.mouse_now
	if mp != Vector2i(host.mouse_prev):
		host.mouse_prev = Vector2(mp)
		host.mouse_idle = 0.0
		host.lonely_told = false
	else:
		host.mouse_idle += delta

	# 隔一会儿重申一次置顶，防止被别的置顶窗口压下去
	host.top_timer += delta
	if host.top_timer > 3.0:
		host.top_timer = 0.0
		# 只有牛牛自己已经在前台时才重申置顶：否则会把正在打字的窗口抢掉前台
		if DisplayServer.window_is_focused():
			host.NiuWindowGuard.set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, host.on_top)
		# 主窗每隔几秒重申置顶时，顺手把 Meshy 面板也顶回来，
		# 不然浏览器最大化后会把工具窗压到后面。
		if host.meshy_win != null and host.meshy_win.visible:
			host.meshy_win.always_on_top = true
	# 心跳不用那么勤：存活窗口是 30 秒，8 秒写一次足够
	host.alive_timer += delta
	if host.alive_timer > 8.0:
		host.alive_timer = 0.0
		host._write_alive()
	# 配置防抖落盘
	if host.cfg_dirty:
		host.cfg_timer -= delta
		if host.cfg_timer <= 0.0:
			host._save_cfg_now()

	host.light_timer += delta
	if host.light_timer > 0.5:
		host.light_timer = 0.0
		host._apply_light()

	if host.dbg_force_sleep:
		host.state = host.S.SLEEP
	if host.state == host.S.SLEEP:
		host.zzz_timer -= delta
		if host.zzz_timer <= 0.0:
			host.zzz_timer = 2.2
			host._float_zzz()

	if host.state == host.S.IDLE and not host.chat_open:
		host.sit_timer += delta
		if host.sit_timer > 2700.0:
			host.sit_timer = 0.0
			host._show_bubble("坐太久啦，站起来晃两下～")
			host._play_once("Happy")
			host._pop_hearts(2)

	match host.state:
		host.S.DRAG:
			host._update_drag()
		host.S.FALL:
			host._update_fall(delta)
		host.S.WALK:
			host._update_walk(delta)
		_:
			host._tick_idle(delta)

	host._update_hover()
	host._tick_blink(delta)
	host._tick_peek(delta)
	# 临时排查：聊天输入框到底什么时候丢焦点
	# （排查结束，日志已关，需要时把下面几行的注释打开）
	#if host.chat_open and host.chat_win != null and host.chat_win.visible:
	#	var fo = host.chat_win.gui_get_focus_owner()
	#	var nm = "null" if fo == null else str(fo.name)
	#	var act = DisplayServer.window_is_focused(host.chat_win.get_window_id())
	#	if nm != host.dbg_focus or act != host.dbg_act:
	#		host.dbg_focus = nm
	#		host.dbg_act = act
	#		print("[焦点] ", nm, " 窗口激活=", act)
	# 兜底：万一松开事件丢了（无边框 + 穿透窗口偶尔会），这里补一次
	if host.press_pending and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		host.press_pending = false
		if host.state != host.S.DRAG:
			host._open_ring(host.press_pos)
		else:
			host._release()
	host._apply_pose(delta)
	host._tick_bob()
	host._tick_stickers(delta)
	host._update_passthrough(delta)
	host._tick_music_bar(delta)
	host._tick_lyric()
	host._tick_lyric_idle(delta)
	host._tick_walk_legs()


static func _input(host, event: InputEvent)-> void:
	if host.mobile_mode:
		return
	if event is InputEventMouseButton:
		var mb = event as InputEventMouseButton
		# 小屋收起后，点牛牛本体任意位置都应该恢复聊天/干活页；
		# 不依赖那个很小的胶囊窗口是否被其他置顶软件盖住。
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed \
				and host.chat_restore_btn != null and host.chat_restore_btn.visible:
			host._restore_chat_from_mini()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if host.ring_open:
					if host.ring_rect.has_point(mb.position):
						return
					host._close_ring()
					return
				if host.menu_open:
					if not Rect2(host.menu.position, host.menu.size).has_point(mb.position):
						host._close_menu()
					return
				# 睡着时模型是躺倒的，按直立姿态的 AABB 打射线经常打空，
				# 表现就是"睡着了怎么点都没反应"。睡着期间整个窗口都可点，直接放行叫醒。
				if host._hit(mb.position) or host.state == host.S.SLEEP:
					host.press_time = Time.get_ticks_msec() / 1000.0
					host.press_pos = mb.position
					host.press_double = mb.double_click
					host.press_pending = true
					host.idle_clock = 0.0
			else:
				if host.press_pending:
					host.press_pending = false
					if host.state == host.S.DRAG:
						host._release()
					elif Time.get_ticks_msec() / 1000.0 - host.press_time < 0.4:
						if host.state == host.S.SLEEP:
							host._wake_up()
						if host.press_double:
							host._spin()
						else:
							host._open_ring(host.press_pos)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if host._hit(mb.position) or host.state == host.S.SLEEP:
				host._open_menu(mb.position)
				host._show_bubble("想聊点什么？")
		# 滚轮只管滚动列表，不再改大小；大小去「设置」里调
	elif event is InputEventMouseMotion:
		var mm = event as InputEventMouseMotion
		if host.press_pending and mm.position.distance_to(host.press_pos) > 8.0:
			host.press_pending = false
			host._start_drag()
	elif event is InputEventKey:
		var k = event as InputEventKey
		if k.pressed and k.keycode == KEY_ESCAPE:
			if host.chat_open:
				host._close_chat()
			elif host.ring_open:
				host._close_ring()
			elif host.menu_open:
				host._close_menu()
