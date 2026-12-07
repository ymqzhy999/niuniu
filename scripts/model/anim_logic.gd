extends RefCounted

# 从 main.gd 成组搬出（2026-12-06），逐函数包装回主脚本，行为不变。

static func _soft_fur_texture(host, tex: Texture2D, max_size := 512)-> Texture2D:
	if tex == null:
		return tex
	var img = tex.get_image()
	if img == null or img.is_empty():
		return tex
	if img.is_compressed():
		img.decompress()
	# 桌面小窗只需要 512；手机是整屏主角，保留 2048 的毛丝，
	# 用 LANCZOS + mipmap 压住高频噪点，而不是直接把原图磨成糊块。
	var cap: int = max_size
	if host.mobile_mode and max_size == 512:
		cap = 2048
	if img.get_width() > cap or img.get_height() > cap:
		img.resize(mini(cap, img.get_width()), mini(cap, img.get_height()), Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _setup_camera(host)-> void:
	host.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	host.cam.size = 2.45
	host.cam.position = Vector3(0, 0.02, 5)
	host.cam.rotation = Vector3.ZERO
	host.cam.current = true


static func _setup_lights(host)-> void:
	var mobile: bool = host.mobile_mode
	host.sun.rotation_degrees = Vector3(-42, 32, 0)
	host.sun.light_energy = 0.85 if mobile else 0.5
	host.sun.light_color = Color(1.0, 0.955, 0.90)
	host.sun.shadow_enabled = false

	host.fill_l.position = Vector3(-1.9, 1.35, 2.1)
	host.fill_l.light_energy = 0.46 if mobile else 0.25
	host.fill_l.omni_range = 7.0
	host.fill_l.light_color = Color(1.0, 0.93, 0.84)

	host.fill_r.position = Vector3(1.9, 0.45, 1.6)
	host.fill_r.light_energy = 0.33 if mobile else 0.15
	host.fill_r.omni_range = 7.0
	host.fill_r.light_color = Color(0.76, 0.84, 1.0)

	var env = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.985, 0.955)
	env.ambient_light_energy = 0.40 if mobile else 0.18
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12 if mobile else 1.0
	env.tonemap_white = 4.0
	if host.lit_override.x >= 0.0:
		host.sun.light_energy = host.lit_override.x
		host.fill_l.light_energy = host.lit_override.y
		host.fill_r.light_energy = host.lit_override.z
		env.ambient_light_energy = host.lit_override.w
	host.world.environment = env
	host.light_base = Vector4(host.sun.light_energy, host.fill_l.light_energy, host.fill_r.light_energy, env.ambient_light_energy)


static func _apply_light(host)-> void:
	var want = (host._day_factor() if host.auto_light else 1.0) * host.user_bright
	# 手机端是陪伴 App，不把夜间的牛牛压成一块灰；保留一点夜间氛围但不低于 0.88。
	if host.mobile_mode:
		want = maxf(want, 0.96)
	host.light_mul = host.NiuLighting.approach(host.light_mul, want)
	host.sun.light_energy = host.light_base.x * host.light_mul
	host.fill_l.light_energy = host.light_base.y * host.light_mul
	host.fill_r.light_energy = host.light_base.z * host.light_mul
	if host.world.environment:
		host.world.environment.ambient_light_energy = host.light_base.w * host.light_mul


static func _add_shadow(host)-> void:
	var s = 64
	var img = Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var dx = (x - (s - 1) * 0.5) / ((s - 1) * 0.5)
			var dy = (y - (s - 1) * 0.5) / ((s - 1) * 0.5)
			var d = sqrt(dx * dx + dy * dy)
			var a = pow(clampf(1.0 - d, 0.0, 1.0), 1.7)
			img.set_pixel(x, y, Color(0, 0, 0, a * 0.6))
	host.shadow = Sprite3D.new()
	host.shadow.texture = ImageTexture.create_from_image(img)
	host.shadow.pixel_size = 0.016
	host.shadow.position = Vector3(0, -0.905, -0.6)
	host.shadow.shaded = false
	host.shadow.transparent = true
	host.shadow.scale = Vector3(1.15, 0.42, 1.0)
	host.add_child(host.shadow)


static func _tick_blink(host, delta: float)-> void:
	if host.lid_rects.is_empty() or host.cam == null:
		return
	if host.dbg_blink_hold:
		host._apply_lids(1.0)
		return
	if host.state == host.S.SLEEP:
		host._apply_lids(1.0)
		return
	if host.blink_t >= 0.0:
		host.blink_t += delta
		host._apply_lids(host.NiuModelExpression.blink_lid_amount(host.blink_t))
		if host.blink_t >= 0.16:
			host.blink_t = -1.0
			host._apply_lids(0.0)
		return
	host._apply_lids(0.0)
	host.blink_next -= delta
	if host.blink_next <= 0.0 and not (host.lie > 0.2):
		host.blink_next = randf_range(2.6, 6.8)
		host.blink_t = 0.0


static func _tick_bob(host)-> void:
	if host.bob_mod == null:
		return
	# 睡觉、被拖起来的时候别摇，看着会怪
	var on = host.bob_on and host.state != host.S.SLEEP and host.state != host.S.DRAG
	host.bob_mod.strength = 1.0 if on else 0.0
	host.bob_mod.phase = host.t * 5.24                 # 1.2 秒一个来回


static func _apply_pose(host, delta: float)-> void:
	var lean_t = 0.0
	var sway_t = 0.0
	var want = "Idle"
	var blend = 0.28

	match host.state:
		host.S.WALK:
			want = "Walk"
			blend = 0.16
			lean_t = -1.4
			# 走路时身体左右摇 + 上下颠，幅度收小，耳朵和整体轮廓不要甩得太夸张
			sway_t = sin(host.t * 12.5) * 1.8
		host.S.SLEEP:
			want = "Idle"   # 不用 Sleep（那个姿态会把脸压塌），靠下面整体躺下 + 被子
			blend = 0.6
		host.S.DRAG:
			sway_t = clampf(-host.drag_vel * 1.4, -14.0, 14.0)
			lean_t = 3.0
		host.S.FALL:
			pass
		_:
			sway_t = sin(host.t * 0.8) * 1.2
			if host.t < host.talk_until:
				want = "Talk"
	if not host.frozen and host.t > host.oneshot_until:
		host._set_clip(want, blend)

	# 看向鼠标（鼠标在窗口附近就跟着看，不用等它进到窗口里）
	var look_turn = 0.0
	if host.look_mouse and host.state != host.S.SLEEP and not host.chat_open:
		var cx = float(host.win_pos.x) + float(host.win_size.x) * 0.5
		var cy = float(host.win_pos.y) + float(host.win_size.y) * 0.5
		var ddx = float(host.mouse_now.x) - cx
		var ddy = float(host.mouse_now.y) - cy
		var d = sqrt(ddx * ddx + ddy * ddy)
		var k = clampf(0.42 + 0.58 * (1.0 - d / 1500.0), 0.0, 1.0)
		look_turn = clampf(ddx / 360.0, -1.0, 1.0) * 3.5 * k * host.MODEL_FACING
		if host.state == host.S.WALK:
			look_turn *= 0.3
		if host.hover:
			lean_t += -3.0

	# 走路时整只上下颠，一颠一颠才像迈步
	if host.state == host.S.WALK:
		host.rig.position.y = absf(sin(host.t * 11.5)) * 0.018
	elif host.state != host.S.FALL:
		host.rig.position.y = lerpf(host.rig.position.y, 0.0, 9.0 * delta)
	host.turn = lerpf(host.turn, host.turn_target + look_turn, 6.0 * delta)
	lean_t += host.dbg_lean
	host.lean = lerpf(host.lean, lean_t, 6.0 * delta)
	host.sway = lerpf(host.sway, sway_t, 5.0 * delta)

	host.rig.rotation_degrees = Vector3(host.lean + host.act_rot.x, host.turn + host.act_rot.y, host.sway + host.act_rot.z)

	# 挤压/拉伸：锁住脚底，让身体"压下去"而不是缩到半空
	var sq: float = host.act_squash * host.act_scale
	var anchor: float = -host.body_aabb.position.y
	host.model.scale = Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq))
	host.model.position = Vector3(0, anchor * (sq - 1.0), 0) + host.act_pos

	# 动作可能比待机姿态高（拉伸 + 起跳 + 悬停放大叠加），
	# 相机只在需要时扩大取景，避免头顶被裁成一条平线；平时仍保持原来的大小。
	var lift = host.act_pos.y + host.rig.position.y
	# 手机端由 mobile_ui 统一取景（3.35 的全身构图），桌面窗口的自动扩景会把它顶回 2.45。
	if not host.mobile_mode:
		host.NiuCamera.apply(host.cam, host.body_aabb, lift, delta, sq)

	# 睡觉：半躺（靠枕头）+ 盖被子
	var lie_t = 1.0 if host.state == host.S.SLEEP else 0.0
	host.lie = lerpf(host.lie, lie_t, 2.6 * delta)
	var sleep_pose = host.NiuModelAnimation.sleep_body(host.lie)
	host.model.rotation_degrees.x = float(sleep_pose["rot_x"])
	host.model.position.y += float(sleep_pose["pos_y"])
	host.model.position.z += float(sleep_pose["pos_z"])
	if host.quilt:
		host.NiuModelController.apply_sleep(host.quilt, host.lie)

	# 投影随起跳变淡变小
	if host.shadow:
		var shadow_lift = clampf(host.act_pos.y * 2.2, 0.0, 1.0)
		host.shadow.scale = Vector3(1.15 - shadow_lift * 0.4, (1.15 - shadow_lift * 0.4) * 0.42, 1.0)
		host.shadow.modulate.a = 1.0 - shadow_lift * 0.6


static func _clear_passthrough_now(host)-> void:
	host.pt_timer = 0.0
	host.pt_last = Rect2()
	host.pt_dirty = false
	host.pt_last_win = DisplayServer.window_get_position()
	DisplayServer.window_set_mouse_passthrough(PackedVector2Array())


static func _probe_brightness(host)-> void:
	if host.little_win == null or host.lyr_glass == null or not host.little_win.visible:
		return
	var sc = host.little_win.current_screen
	var scr_pos = DisplayServer.screen_get_position(sc)
	var r = Rect2i(host.little_win.position + Vector2i(host.lyr_glass.position) + Vector2i(0, -16), Vector2i(host.lyr_glass.size.x, 12))
	r = r.intersection(Rect2i(scr_pos, DisplayServer.screen_get_size(sc)))
	if r.size.x < 8 or r.size.y < 4:
		return
	var img = DisplayServer.screen_get_image(sc)
	if img == null or img.is_empty():
		return
	var crop = img.get_region(Rect2i(r.position - scr_pos, r.size))
	var sum = 0.0
	var mx = 0.0
	var cnt = 0
	for yy in crop.get_height():
		for xx in crop.get_width():
			var cc = crop.get_pixel(xx, yy)
			sum += 0.299 * cc.r + 0.587 * cc.g + 0.114 * cc.b
			mx += maxf(cc.r, maxf(cc.g, cc.b))
			cnt += 1
	var n = maxf(1.0, float(cnt))
	var score = (sum / n) * 0.62 + (mx / n) * 0.38
	var mode = host.lyr_bright
	if host.lyr_bright == 1:
		mode = 0 if score < 0.40 else 1
	elif host.lyr_bright == 0:
		mode = 1 if score > 0.54 else 0
	else:
		mode = 1 if score > 0.47 else 0
	host._apply_lyric_theme(mode)


static func _pop_hearts(host, n: int)-> void:
	if host.ui == null:
		return
	var vp = host.get_viewport().get_visible_rect().size
	for i in n:
		var l = Label.new()
		l.text = "❤"
		l.add_theme_font_override("font", host.ui_font)
		l.add_theme_font_size_override("font_size", 20)
		l.add_theme_color_override("font_color", Color(1.0, 0.45, 0.55))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.position = Vector2(vp.x * 0.5 + randf_range(-72, 72), vp.y * 0.30 + randf_range(-10, 10))
		host.ui.add_child(l)
		var tw = host.create_tween()
		tw.set_parallel(true)
		tw.tween_property(l, "position:y", l.position.y - randf_range(60, 110), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "position:x", l.position.x + randf_range(-30, 30), 0.9)
		tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.25)
		tw.chain().tween_callback(l.queue_free)


static func _deepseek_model(host)-> String:
	var m = host.api_model.strip_edges()
	if m == "" or m.to_lower().begins_with("agnes-"):
		return "deepseek-flash"
	return m


static func _debug_bobbig(host)-> void:
	host._on_music_state(true)
	if host.bob_mod:
		host.bob_mod.amp_side = 15.0
		host.bob_mod.amp_nod = 8.0
		print("[bob] 幅度放大 side=", host.bob_mod.amp_side)


static func _debug_bob(host)-> void:
	host._open_music_panel()
	host._on_music_state(true)
	for k in 12:
		await host.get_tree().create_timer(0.12).timeout
		if host.skel != null and host.bone_neck >= 0:
			var e = host.skel.get_bone_global_pose(host.bone_neck).basis.get_euler()
			print("[bob] ", k, " x=", snappedf(rad_to_deg(e.x), 0.01), " y=", snappedf(rad_to_deg(e.y), 0.01), " z=", snappedf(rad_to_deg(e.z), 0.01))

