extends RefCounted

# 从 main.gd 整块搬出（2026-12-06），逻辑原样，不改行为。

static func run(host) -> void:
	var shot = host.dbg_shot
	var pose = ""
	var anim_clip = ""
	var at = 0.0
	var delay = 2.2
	var agent = ""
	var idle_wait := 0.0
	var turn_override := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--pose="):
			pose = a.substr(7)
		elif a == "--sleep":
			pose = "sleep"
		elif a == "--skin1":
			pose = "skin1"
		elif a == "--skin2":
			pose = "skin2"
		elif a == "--skin3":
			pose = "skin3"
		elif a == "--hist":
			pose = "hist"
		elif a == "--dusk":
			pose = "dusk"
		elif a == "--mix":
			pose = "mix"
		elif a.begins_with("--anim="):
			anim_clip = a.substr(7)
		elif a.begins_with("--at="):
			at = float(a.substr(5))
		elif a == "--noshadow":
			host.no_shadow = true
		elif a == "--nonormal":
			host.no_normal = true
		elif a == "--flat":
			host.flat_mat = true
		elif a == "--unlit":
			host.unlit = true
		elif a.begins_with("--key="):
			# 已废弃：命令行参数会被其它进程读到，API Key 只从设置面板或环境变量 NUUNIU_KEY 取
			push_warning("--key= 已不再支持，请用设置面板填 Key，或设环境变量 NUUNIU_KEY")
		elif a.begins_with("--send="):
			host.send_text = a.substr(7)
		elif a == "--nomip":
			host.no_mip = true
		elif a.begins_with("--lit="):
			var ps = a.substr(6).split(",")
			if ps.size() == 4:
				host.lit_override = Vector4(float(ps[0]), float(ps[1]), float(ps[2]), float(ps[3]))
		elif a.begins_with("--delay="):
			delay = float(a.substr(8))
		elif a.begins_with("--turn="):
			turn_override = float(a.substr(7))
		elif a.begins_with("--lean="):
			host.dbg_lean = float(a.substr(7))
		elif a == "--stickertest":
			host.dbg_sticker_test = true
		elif a.begins_with("--stickershot="):
			host.dbg_sticker_shot = a.substr(14)
		elif a.begins_with("--agent="):
			agent = a.substr(8)
		elif a.begins_with("--idle="):
			idle_wait = float(a.substr(7))
	if idle_wait > 0.0:
		await host.get_tree().create_timer(idle_wait).timeout
	if turn_override != 0.0:
		host.turn = turn_override
		host.turn_target = turn_override
	match pose:
		"walk":
			host._start_walk()
			host.walk_left = 999999.0
		"walkl": host._debug_walk(-1)
		"walkr": host._debug_walk(1)
		"sit": host._act_once("Sit", 8.0)
		"sleep": host.dbg_force_sleep = true; host._go_sleep()
		"click": host._on_click(Vector2(200, 160))
		"ring": host._open_ring(Vector2(200, 170))
		"bar": host._open_ring(Vector2(200, 150))
		"biliplay": host._debug_biliplay()
		"bilitest": host._debug_bilitest()
		"kuwoplay": host._debug_kuwoplay()
		"chatpic": host._debug_chatpic()
		"locallib": host._debug_locallib()
		"lyr": host._debug_lyr()
		"locplay": host._debug_locplay()
		"bob": host._debug_bob()
		"bobbig": host._debug_bobbig()
		"mflow": host._debug_mflow()
		"dl": host._debug_dl()
		"mpanel":
			host._open_music_panel()
		"diary":
			host._open_diary()
		"music": host._play_music()
		"spin": host._spin()
		"menu": host._open_menu(Vector2(80, 60))
		"hover": host.hover = true
		"chat":
			host._open_chat()
			host._append_chat("你", "今天好累啊，写代码写了一整天", Color(0.78, 0.84, 0.96))
			host._append_chat("牛牛", "哞…那就摸摸我，五分钟不说话也行", Color(0.86, 0.94, 0.9))
		"chatclose":
			# 自测：打开聊天 → 关闭 → 再点牛牛，互动盘必须重新出现。
			host._open_chat()
			await host.get_tree().create_timer(0.7).timeout
			host._close_chat()
			await host.get_tree().create_timer(0.5).timeout
			host._open_ring(Vector2(260, 230))
		"chatmin":
			# 自测：最小化聊天后再点牛牛，互动盘也必须出现。
			host._open_chat()
			await host.get_tree().create_timer(0.7).timeout
			host._minimize_chat()
			await host.get_tree().create_timer(0.5).timeout
			host._open_ring(Vector2(260, 230))
		"keyset":
			host._open_chat()
			host._toggle_settings(true)
		"setopen": host._toggle_set(true)
		"setend": host._debug_setend()
		"chatlyr": host._debug_chatlyr()
		"peek": host._debug_peek()
		"songtest": host._debug_songtest()
		"skin1": host._debug_skin("cream")
		"skin2": host._debug_skin("berry")
		"skin3": host._debug_skin("midnight")
		"hist": host._debug_hist()
		"dusk": host._debug_theme(0.78)
		"mix": host._debug_theme(0.60)
		"mem": host._debug_mem()
		"dots": host._debug_dots()
	if anim_clip != "" and host.anim:
		host.frozen = true
		host._set_clip(anim_clip, 0.0)
		await host.get_tree().process_frame
		host.anim.seek(at, true)
		host.anim.pause()
	if host.dbg_skin != "":
		host.chat_skin = host._normalize_skin(host.dbg_skin)
		host.chat_theme_t = host._skin_t_from_name(host.chat_skin)
		host._apply_chat_skin()
		host._apply_pet_theme()
	if host.dbg_lang != "":
		host.lang = "en" if host.dbg_lang == "en" else "zh"
		host._apply_language()
	if host.dbg_open == "settings":
		host._toggle_set(true)
	elif host.dbg_open == "music":
		host._open_music_panel()
	elif host.dbg_open == "chat":
		host._open_chat()
		if host.dbg_scrolltop and host.chat_scroll:
			await host.get_tree().create_timer(0.4).timeout
			host.chat_scroll.scroll_vertical = 0
			await host.get_tree().process_frame
	elif host.dbg_open == "meshy":
		host._open_meshy_tool()
	if host.meshy_test_path != "":
		host._open_meshy_tool(host.meshy_test_path)
		if host.meshy_test_out != "":
			host.meshy_out_edit.text = host.meshy_test_out
		if host.meshy_test_mode in ["glb", "blend", "both"]:
			host.meshy_mode = host.meshy_test_mode
			host.meshy_mode_opt.selected = host._meshy_mode_index()
			host._sync_meshy_render_enabled()
		await host.get_tree().create_timer(0.4).timeout
		host._start_meshy()
	if host.send_text != "":
		host._open_chat()
		await host.get_tree().create_timer(0.4).timeout
		host._send_chat(host.send_text)
	if agent != "":
		if not host.chat_open:
			host._open_chat()
		await host.get_tree().create_timer(0.3).timeout
		match agent:
			"music":
				host._on_ai_tool_call("play_music", {"song": "七里香"})
			"notepad":
				host._on_ai_tool_call("open_app", {"name": "notepad"})
			"python":
				host._on_ai_tool_call("run_python", {"script": "bridge.py"})
			"chat":
				host._on_ai_tool_call("chat", {"reply": "收到，测试一下工具分发器。"})
			"parse":
				var fake = {"choices": [{"message": {"content": "{\"action\":\"chat\",\"args\":{\"reply\":\"JSON 解析成功\"}}"}}]}
				host._on_chat_done(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify(fake).to_utf8_buffer())
			"plain":
				var fake2 = {"choices": [{"message": {"content": "普通文本兜底成功"}}]}
				host._on_chat_done(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify(fake2).to_utf8_buffer())
			"stickerchat":
				# 验证“表情包正在生成时，聊天不被堵住”
				host._open_chat()
				host._generate_image("测试用Q版小奶牛表情包", true, true)
				await host.get_tree().create_timer(0.5).timeout
				host._send_chat("表情包生成时也要能回我一句")
			"evil":
				host._on_ai_tool_call("open_app", {"name": "cmd /c shutdown -s -t 0"})
				host._on_ai_tool_call("run_python", {"script": "../bridge.py"})
			_:
				print("[agent-test] 未知用例 ", agent)
		await host.get_tree().create_timer(1.5).timeout
	if host.dbg_sticker_shot != "" and not host.dbg_sticker_test:
		if not host.chat_open:
			host._open_chat()
		await host.get_tree().create_timer(1.2).timeout
		if host.chat_win != null:
			await RenderingServer.frame_post_draw
			var ci2 = host.NiuScreenshot.save_viewport(host.chat_win, host.dbg_sticker_shot)
			if ci2 != null:
				print("[chat-shot] ", host.dbg_sticker_shot, " ", ci2.get_size())
		host.get_tree().quit()
		return
	if host.dbg_sticker_test:
		if not host.chat_open:
			host._open_chat()
		await host.get_tree().create_timer(0.8).timeout
		# 启动时的自动表情包可能已经在生成，等它跑完，避免自测请求被 busy 挡住。
		var wait_busy = 0.0
		while host.gen_busy and wait_busy < 65.0:
			await host.get_tree().create_timer(1.0).timeout
			wait_busy += 1.0
		if not host.gen_is_sticker or host.gen_path == "":
			host._request_sticker(false)
		await host.get_tree().create_timer(38.0).timeout
		print("[sticker-test] busy=", host.gen_busy, " path=", host.gen_path, " thumb=", host.gen_thumb_path)
		if host.dbg_sticker_shot != "" and host.chat_win != null:
			await RenderingServer.frame_post_draw
			var ci = host.NiuScreenshot.save_viewport(host.chat_win, host.dbg_sticker_shot)
			if ci != null:
				print("[sticker-test] shot=", host.dbg_sticker_shot, " ", ci.get_size())
		host.get_tree().quit()
		return
	if shot == "":
		return
	# 设置窗口是独立 Window，主视口截图里看不到；顺手把它的内容也存一张。
	if host.dbg_open == "settings" and host.set_win != null:
		await host.get_tree().create_timer(delay).timeout
		await RenderingServer.frame_post_draw
		var wpath = shot.get_basename() + "_win.png"
		var wi = host.NiuScreenshot.save_viewport(host.set_win, wpath)
		if wi != null:
			print("[set-shot] ", wpath, " ", wi.get_size())
	# 截图自测时把窗口几乎推出屏幕（留十几像素在外），不打扰用户操作
	host.NiuWindowGuard.set_position(Vector2i(-380, 260))
	await host.get_tree().process_frame
	await host.get_tree().create_timer(delay).timeout
	# 等一帧画完再读 framebuffer；窗口在屏幕外时 post_draw 不一定会来，最多等 0.5 秒
	var frame_done = [false]
	RenderingServer.frame_post_draw.connect(func(): frame_done[0] = true, CONNECT_ONE_SHOT)
	var waited = 0.0
	while not frame_done[0] and waited < 0.5:
		await host.get_tree().process_frame
		waited += 0.016
	var img = host.NiuScreenshot.save_viewport(host.get_viewport(), shot)
	if img != null:
		print("[shot] ", shot, " ", img.get_size(), " alpha=", img.detect_alpha())
	host.get_tree().quit()
