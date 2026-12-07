extends RefCounted

const NiuAgentLog = preload("res://scripts/core/agent_log.gd")

# 从 main.gd 成组搬出（2026-12-06），逐函数包装回主脚本，行为不变。

static func _set_clip(host, name: String, blend := 0.25)-> void:
	if host.anim == null or host.clip == name or not host.anim.has_animation(name):
		return
	host.clip = name
	host.anim.play(name, blend)


static func _snap_on_screen(host)-> void:
	if host.dbg_shot != "":
		return
	var usable = DisplayServer.screen_get_usable_rect()
	var p = DisplayServer.window_get_position()
	var s = DisplayServer.window_get_size()
	var nx = clampi(p.x, usable.position.x, maxi(usable.position.x, usable.end.x - s.x - 8))
	# 牛牛下方有透明留白，按下限算会让它贴住屏幕最底部、挡住任务栏文字。
	# 这里统一往上提 host.BOTTOM_GAP 像素，让脚和屏幕底之间始终留一段空。
	var ymax = clampi(host._ground_y() - host.BOTTOM_GAP, usable.position.y, maxi(usable.position.y, usable.end.y - s.y - 8))
	var ny = clampi(p.y, usable.position.y, ymax)
	if nx != p.x or ny != p.y:
		host.NiuWindowGuard.set_position(Vector2i(nx, ny))


static func _download_one(host, song: Dictionary, btn: Button)-> void:
	if host.music == null:
		return
	var dir: String = host.music.download_dir()
	btn.disabled = true
	btn.text = "…"
	host._music_note("下载中… %s" % str(song.get("name", "")))
	var p: String = await host.music.download_song(song, dir)
	if p == "":
		btn.text = "✕"
		btn.disabled = false
		host._music_note("下载失败：%s" % str(song.get("name", "")))
		return
	btn.text = "✓"
	host._music_note("已存到 %s" % dir)


static func _grab_backdrop(host)-> void:
	if host.lyr_glass == null or host.little_win == null or host.lyr_root == null or not host.little_win.visible or host.lyr_grab_busy:
		return
	host.lyr_grab_busy = true
	var keep = host._front_chat_id()
	host.lyr_root.visible = false
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	await host.get_tree().create_timer(0.04).timeout
	if host.lyr_glass == null or host.little_win == null or host.lyr_root == null:
		host.lyr_grab_busy = false
		return
	var sc = host.little_win.current_screen
	var scr_pos = DisplayServer.screen_get_position(sc)
	var scr_size = DisplayServer.screen_get_size(sc)
	var img: Image = null
	img = DisplayServer.screen_get_image(sc)
	var mode = host.lyr_bright
	if img != null and not img.is_empty():
		var r = Rect2i(host.little_win.position + Vector2i(host.lyr_glass.position), Vector2i(host.lyr_glass.size))
		r = r.intersection(Rect2i(scr_pos, scr_size))
		if r.size.x >= 16 and r.size.y >= 16:
			var crop = img.get_region(Rect2i(r.position - scr_pos, r.size))
			# 原图直接贴，不再缩到 1/12：玻璃底保留桌面细节，不再是一团糊。
			# 亮度采样单独用一张小缩略图，避免大窗口下逐像素扫描卡顿。
			var bright_img: Image = crop.duplicate()
			bright_img.resize(maxi(4, int(r.size.x / 16)), maxi(4, int(r.size.y / 16)), Image.INTERPOLATE_BILINEAR)
			host.lyr_glass_tex = ImageTexture.create_from_image(crop)
			host.lyr_glass.texture = host.lyr_glass_tex
			# 算这块背景有多亮，决定文字配白还是配黑
			# 只看平均亮度会被饱和色骗（品红、亮粉的 luma 很低但肉眼很亮），所以掺一部分最大通道
			var sum = 0.0
			var mx = 0.0
			var cnt = 0
			for yy in bright_img.get_height():
				for xx in bright_img.get_width():
					var cc: Color = bright_img.get_pixel(xx, yy)
					sum += 0.299 * cc.r + 0.587 * cc.g + 0.114 * cc.b
					mx += maxf(cc.r, maxf(cc.g, cc.b))
					cnt += 1
			var n = maxf(1.0, float(cnt))
			var score = (sum / n) * 0.62 + (mx / n) * 0.38
			# 迟滞：已经白的就别因为一点变化跳回黑，免得闪
			if host.lyr_bright == 1:
				mode = 0 if score < 0.40 else 1
			elif host.lyr_bright == 0:
				mode = 1 if score > 0.54 else 0
			else:
				mode = 1 if score > 0.47 else 0
	if host.lyr_root:
		host.lyr_root.visible = true
	host.lyr_grab_busy = false
	host._apply_lyric_theme(mode)
	host._refront(keep)


static func _is_peek_cmd(host, txt: String)-> bool:
	for k in ["看看我在干嘛", "看我在干嘛", "看看我在干啥", "看我在干啥", "看看我的屏幕", "看看我屏幕", "偷看我", "偷看一眼", "瞅瞅我在干嘛"]:
		if txt.contains(k):
			return true
	return false


static func _is_screenshot_cmd(host, txt: String)-> bool:
	var s = txt.strip_edges()
	if s == "":
		return false
	for no in ["不要截屏", "别截屏", "不要截图", "别截图", "怎么截屏", "如何截屏", "截屏键", "截图键"]:
		if s.contains(no):
			return false
	for k in [
		"截屏", "截图", "截个屏", "截个图", "截一下", "截一张", "截张图", "屏幕截", "帮我截",
		"看看我的屏幕", "看看我屏幕", "看看屏幕", "看下屏幕", "看一下屏幕", "看一下我的屏幕",
		"瞄一眼屏幕", "看一眼屏幕", "看我屏幕",
		"屏幕上有", "屏幕里有", "屏幕上有什么", "屏幕里有什么", "屏幕上是什么",
	]:
		if s.contains(k):
			return true
	return false


static func _setup_weather(host)-> void:
	if host.weather_tried:
		return
	host.weather_tried = true
	var h = host._hour()
	if h < 5 or h > 11:
		return
	host.weather_http = HTTPRequest.new()
	host.weather_http.timeout = 8.0
	host.add_child(host.weather_http)
	host.weather_http.request_completed.connect(host._on_weather)
	host.weather_http.request("https://wttr.in/Chuzhou?format=%C+%t&lang=zh")


static func _load_memory(host)-> void:
	host.mem_tags = []
	if not FileAccess.file_exists(host.MEM_PATH):
		return
	var f = FileAccess.open(host.MEM_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if d is Array:
		for t in d:
			var s = str(t).strip_edges()
			if s != "" and not host.mem_tags.has(s):
				host.mem_tags.append(s)


static func _save_memory(host)-> void:
	var f = FileAccess.open(host.MEM_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(host.mem_tags))
	f.close()


static func _generate_image(host, prompt: String, sticker_mode := false, auto_mode := false)-> void:
	if host.gen_busy:
		return
	var key = host.agnes_key.strip_edges()
	if key == "":
		if auto_mode:
			return
		host._chat_status("先填 Agnes 网关 Key，才能画图")
		host._toggle_set(true)
		return
	var clean = prompt.strip_edges()
	if clean.length() < 2:
		if auto_mode:
			return
		host._chat_status("描述再具体一点，比如「一只戴草莓帽的小牛」")
		host._append_chat("牛牛", "再多说两句想画什么吧～", Color(0.86, 0.94, 0.9))
		return
	host.gen_busy = true
	host.gen_prompt = clean
	host.gen_path = ""
	host.gen_thumb_path = ""
	host.gen_is_sticker = sticker_mode
	host.gen_auto_sticker = auto_mode
	host.talk_until = host.t + 120.0
	if sticker_mode:
		host._chat_status("牛牛在挑表情…")
		host._show_bubble("给你做个表情包…")
	else:
		host._chat_status("牛牛在铺画纸…")
		host._show_bubble("画什么好呢…")
	host._set_clip("Talk", 0.2)
	if host.gen_http == null:
		host.gen_http = HTTPRequest.new()
		host.gen_http.timeout = 180.0
		host.add_child(host.gen_http)
		host.gen_http.request_completed.connect(host._on_gen_done)
	var m = host.agnes_image_model.strip_edges()
	if m == "":
		m = "agnes-image-2.5-flash"
	var api_prompt = clean
	if sticker_mode:
		# 表情包也必须画出完整主体；不要因为“表情包”就只画服装或局部。
		var figure := "画半身像（头顶到腰或膝盖）"
		var low := clean.to_lower()
		if low.contains("全身") or low.contains("full body"):
			figure = "画完整全身（头顶到脚）"
		api_prompt = "画面只画一个完整主体，主体居中并尽量占满画面；如果是人物，" + figure + "，不要只画服装、裙子、帽子或任何局部；干净纯色背景，不要文字、不要边框、描边、白边或外框。" + clean
	else:
		# 用户明确要求：只要画面里出现人物，优先按中国人的面孔和日常审美来画。
		api_prompt += "。如果画面中出现人物，人物必须是中国人（东亚面孔、黑发、自然肤色），不要欧美面孔；整体保持中国日常审美和自然光。"
	var body = {
		"model": m,
		"prompt": api_prompt,
		"size": "1K",
		"ratio": "1:1",
		"extra_body": {"response_format": "url"},
	}
	NiuAgentLog.event(host, "image_request", {"model": m, "prompt": api_prompt.substr(0, 900),
		"sticker": sticker_mode, "auto": auto_mode, "endpoint": host._join_api(host.agnes_base, "/images/generations")})
	var err = host.gen_http.request(
		host._join_api(host.agnes_base, "/images/generations"),
		["Content-Type: application/json", "Authorization: Bearer " + key],
		HTTPClient.METHOD_POST,
		JSON.stringify(body)
	)
	if err != OK:
		host._finish_image_error("请求发不出去（%d）" % err)


static func _api_error_text(host, txt: String)-> String:
	var d = JSON.parse_string(txt)
	if typeof(d) == TYPE_DICTIONARY:
		var e = d.get("error", null)
		if typeof(e) == TYPE_DICTIONARY:
			var m = str(e.get("message", "")).strip_edges()
			if m != "":
				return m
		var m2 = str(d.get("message", "")).strip_edges()
		if m2 != "":
			return m2
	return txt.strip_edges().substr(0, 120)


static func _download_generated_image(host, url: String)-> void:
	if host.gen_dl == null:
		host.gen_dl = HTTPRequest.new()
		host.gen_dl.timeout = 90.0
		host.add_child(host.gen_dl)
		host.gen_dl.request_completed.connect(host._on_gen_downloaded)
	var err = host.gen_dl.request(url, PackedStringArray(), HTTPClient.METHOD_GET)
	if err != OK:
		host._finish_image_error("图片下载失败（%d）" % err)


static func _finish_image_b64(host, b64: String)-> void:
	var s = b64.strip_edges()
	if s.begins_with("data:"):
		var comma = s.find(",")
		if comma < 0:
			host._finish_image_error("图片数据不对")
			return
		s = s.substr(comma + 1)
	var raw = Marshalls.base64_to_raw(s)
	host._finish_image_buffer(raw)


static func _finish_image_buffer(host, buf: PackedByteArray)-> void:
	if buf.is_empty():
		host._finish_image_error("图片数据是空的")
		return
	var img = Image.new()
	var ok = false
	if buf.size() >= 8 and buf[0] == 0x89 and buf[1] == 0x50:
		ok = img.load_png_from_buffer(buf) == OK
	if not ok:
		ok = img.load_jpg_from_buffer(buf) == OK
	if not ok:
		ok = img.load_webp_from_buffer(buf) == OK
	if not ok or img.is_empty():
		host._finish_image_error("图片解码失败")
		return
	host._finish_image_ok(img)


static func _finish_image_ok(host, img: Image)-> void:
	var sticker = host.gen_is_sticker
	var prompt = host.gen_prompt
	var dir = host.STICKER_DIR if sticker else host.DATA_DIR + "/generated"
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp = Time.get_datetime_string_from_system().replace(":", "-").replace(" ", "_")
	var base = ("niuniu_sticker_" if sticker else "niuniu_") + stamp
	var path = dir + "/" + base + ".png"
	NiuAgentLog.event(host, "image_response", {"path": path, "sticker": sticker, "prompt": prompt.substr(0, 600)})
	host.gen_path = ""
	host.gen_thumb_path = ""
	if sticker:
		# 表情包只留 240px 缩略图本身，不再存 1024 原图；聊天记录、点开都指向这一张。
		# 同时从边缘做一次很轻的底色抠除：贴纸直接落在聊天气泡上，不再带一圈白方框。
		var small = host._make_sticker_thumb(img)
		if small != null:
			if small.save_png(path) == OK:
				host.gen_path = path
				host.gen_thumb_path = path
		if host.gen_path == "":
			host._finish_image_error("表情包缩略图保存失败")
			return
		# 记下这张表情的情绪标签，聊天里随机配图时按话题优先挑。
		if host.has_method("_sticker_write_tags"):
			host._sticker_write_tags(path, host._sticker_tags_from_text(prompt))
	else:
		if img.save_png(path) == OK:
			host.gen_path = path
			host.gen_thumb_path = host._make_thumb_path(img, path, 360)
	host.gen_busy = false
	if host.chat_send and not host.chat_busy:
		host.chat_send.disabled = false
	host.talk_until = 0.0
	if sticker:
		var capo: String = str(host.STICKER_CAPTIONS[randi() % host.STICKER_CAPTIONS.size()])
		host._append_chat("牛牛", capo, Color(0.86, 0.94, 0.9), host.gen_path, host.gen_thumb_path, "sticker")
		host._chat_status("表情包做好啦，点图可看")
		host._show_bubble(capo)
	else:
		host._append_chat("牛牛", "画好啦：" + prompt, Color(0.86, 0.94, 0.9), host.gen_path, host.gen_thumb_path, "image")
		host._chat_status("画好啦，点图可看大图")
		host._show_bubble("画好啦！")
	host._play_once("Happy")
	host.gen_is_sticker = false
	host.gen_auto_sticker = false


static func _finish_image_error(host, msg: String)-> void:
	NiuAgentLog.event(host, "image_error", {"message": msg, "sticker": host.gen_is_sticker, "auto": host.gen_auto_sticker})
	var sticker = host.gen_is_sticker
	var auto = host.gen_auto_sticker
	host.gen_busy = false
	if host.chat_send and not host.chat_busy:
		host.chat_send.disabled = false
	host.talk_until = 0.0
	host.gen_is_sticker = false
	host.gen_auto_sticker = false
	if sticker:
		host._chat_status("表情包没做成：" + msg)
		if not auto:
			host._append_chat("牛牛", "这次表情包没做成…… " + msg, Color(0.86, 0.94, 0.9))
		host._show_bubble("表情包卡住了…")
	else:
		host._chat_status("画图失败：" + msg)
		host._append_chat("牛牛", "这次没画成…… " + msg, Color(0.86, 0.94, 0.9))
		host._show_bubble("画纸卡住了…")


static func _peek_dir(host)-> String:
	if DirAccess.dir_exists_absolute("F:/桌宠"):
		return "F:/桌宠"
	DirAccess.make_dir_recursive_absolute(host.DATA_DIR + "/peek")
	return host.DATA_DIR + "/peek"


static func _tick_peek(host, delta: float)-> void:
	if host.peek_busy:
		host.peek_watch += delta
		if host.peek_watch > 40.0:        # 硬超时：网络卡死也得能回来
			host.peek_busy = false
			host._peek_backoff()
		return
	if not host.peek_on or not host._has_text_key():
		return
	if host.chat_open or host.set_open or host.ring_open or host.state != host.S.IDLE or host.chat_busy or host.gen_busy:
		return
	host.peek_cd -= delta
	if host.peek_cd > 0.0:
		return
	host._peek_start()


static func _peek_now(host)-> void:
	host.peek_cd = 0.0
	if not host.peek_busy:
		host._peek_start()


static func _peek_backoff(host)-> void:
	host.peek_fail += 1
	if host.peek_fail >= 2:
		host.peek_cd = randf_range(1500.0, 2100.0)   # 连续失败歇半小时
	else:
		host.peek_cd = randf_range(240.0, 420.0)


static func _peek_start(host)-> void:
	if host.peek_busy:
		return
	host.peek_busy = true
	host.peek_watch = 0.0
	host.peek_at = host.t
	var sc = DisplayServer.window_get_current_screen()
	var img = DisplayServer.screen_get_image(sc)
	if img == null or img.is_empty() or img.get_width() < 8:
		host.peek_busy = false
		host._peek_backoff()
		return
	# 缩到 1280 宽再压 jpeg：界面文字还看得清，又不至于把带宽吃满
	if img.get_width() > 1280:
		img.resize(1280, maxi(2, int(img.get_height() * 1280.0 / img.get_width())), Image.INTERPOLATE_BILINEAR)
	var fp = host._peek_fp(img)
	# 画面跟上次一模一样（挂机、发呆），就别硬找话说了
	if fp == host.peek_fp and host.peek_fail == 0:
		host.peek_busy = false
		host.peek_cd = maxf(300.0, float(host.social_interval_min) * 60.0)
		return
	host.peek_fp = fp
	var jpg = img.save_jpg_to_buffer(0.72)
	if jpg.is_empty():
		host.peek_busy = false
		host._peek_backoff()
		return
	# 留一张，方便事后看牛牛到底看见了啥
	img.save_png(host._peek_dir() + "/peek.png")
	var b64 = Marshalls.raw_to_base64(jpg)
	if host.peek_http == null:
		host.peek_http = HTTPRequest.new()
		host.peek_http.timeout = 30.0
		host.add_child(host.peek_http)
		host.peek_http.request_completed.connect(host._on_peek_done)
	var hh = host._hour()
	var when = "深夜" if (hh < 5 or hh >= 23) else ("清早" if hh < 9 else ("上午" if hh < 12 else ("中午" if hh < 14 else ("下午" if hh < 18 else "晚上"))))
	var sys = host.SYS_PROMPT + " 你刚偷偷瞄了一眼主人电脑屏幕，下面这张就是他此刻的全屏画面（可能有点糊，画面里也可能有你自己那只小牛窗口）。结合%s这个时间点，用一句话小声说点什么（关心、吐槽、好奇都行，20 个字以内），像真的凑在旁边看一样。绝对不要提到“截图”“图片”“分辨率”“窗口标题”这些词。" % when
	var pc = host._primary_text_config()
	var body = {
		"model": pc["model"],
		"messages": [
			{"role": "system", "content": sys},
			{"role": "user", "content": [
				{"type": "text", "text": "（悄悄凑过来看了一眼）"},
				{"type": "image_url", "image_url": {"url": "data:image/jpeg;base64," + b64}},
			]},
		],
		"temperature": 1.15,
		"max_tokens": 120,
		"stream": false,
		# 视觉模型默认先"想"一大段，会把 token 吃光、正文变空
		"thinking": {"type": "disabled"},
	}
	host.peek_req_body = body.duplicate(true)
	host.peek_using_fallback = not bool(pc["is_agnes"])
	NiuAgentLog.proactive(host, "peek_start", {"model": str(pc["model"]), "provider": "agnes" if bool(pc["is_agnes"]) else "deepseek"})
	NiuAgentLog.model_request(host, "peek", str(pc["model"]), host._join_api(pc["base"], "/chat/completions"), body,
		{"provider": "agnes" if bool(pc["is_agnes"]) else "deepseek"})
	var err = host.peek_http.request(
		host._join_api(pc["base"], "/chat/completions"),
		["Content-Type: application/json", "Authorization: Bearer " + str(pc["key"])],
		HTTPClient.METHOD_POST,
		JSON.stringify(body)
	)
	if err != OK:
		if host._try_peek_fallback("请求发不出去"):
			return
		host.peek_busy = false
		host._peek_backoff()


static func _try_peek_fallback(host, reason: String)-> bool:
	if host.peek_using_fallback or host.api_key.strip_edges() == "" or host.peek_req_body.is_empty():
		return false
	host.peek_using_fallback = true
	var body = host.peek_req_body.duplicate(true)
	body["model"] = host._deepseek_model()
	body["thinking"] = {"type": "disabled"}
	print("[偷看] Agnes 没回（", reason, "），换 DeepSeek 备用")
	NiuAgentLog.event(host, "model_fallback", {"from": "agnes", "to": "deepseek", "kind": "peek", "reason": reason})
	host.peek_busy = true
	var err = host.peek_http.request(
		"https://api.deepseek.com/chat/completions",
		["Content-Type: application/json", "Authorization: Bearer " + host.api_key],
		HTTPClient.METHOD_POST,
		JSON.stringify(body)
	)
	if err != OK:
		host.peek_using_fallback = false
		host.peek_busy = false
		return false
	return true


static func _peek_fp(host, img: Image)-> String:
	var s: Image = img.duplicate()
	s.resize(16, 9, Image.INTERPOLATE_BILINEAR)
	s.convert(Image.FORMAT_L8)
	var acc = 0
	for b in s.get_data():
		acc = (acc * 31 + int(b)) & 0x7fffffff
	return str(acc)


static func _meshy_home(host)-> String:
	# 优先用随项目带走的后端；找不到再退回原来的独立工具目录
	var local = ProjectSettings.globalize_path("res://").path_join("tools/meshy")
	if FileAccess.file_exists(local + "/bin/node.exe"):
		return local
	return host.MESHY_FALLBACK


static func _meshy_blender_path(host)-> String:
	# tool_config.ini 里是 blender=D:\blender\blender.exe，直接读，避免写死
	var p = "D:/blender/blender.exe"
	var f = FileAccess.open(host._meshy_home() + "/tool_config.ini", FileAccess.READ)
	if f != null:
		while not f.eof_reached():
			var line = f.get_line().strip_edges()
			if line.begins_with("blender="):
				var cand = line.substr(8).strip_edges()
				if cand.begins_with("\"") and cand.ends_with("\""):
					cand = cand.substr(1, cand.length() - 2)
				if cand != "":
					p = cand.replace("\\", "/")
					break
		f.close()
	return p


static func _meshy_size_text(host, path: String)-> String:
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return "大小未知"
	var n = f.get_length()
	f.close()
	return "%.1f MB" % (float(n) / 1048576.0)


static func _meshy_tail(host, lines: Array, max_lines := 24)-> String:
	var s = ""
	var start = maxi(0, lines.size() - max_lines)
	for i in range(start, lines.size()):
		var ln = str(lines[i]).strip_edges()
		if ln != "":
			s += "  " + ln + "\n"
	return s


static func _meshy_mode_index(host)-> int:
	match host.meshy_mode:
		"glb":
			return 0
		"blend":
			return 1
		_:
			return 2


static func _center_meshy_win(host)-> void:
	var r = DisplayServer.screen_get_usable_rect()
	var p = r.position + (r.size - host.meshy_win.size) / 2
	host.meshy_win.position = p


static func _open_meshy_tool(host, path := "")-> void:
	if host.meshy_win == null:
		host._build_meshy_ui()
	if host.meshy_out_edit.text.strip_edges() == "" and host.meshy_outdir != "":
		host.meshy_out_edit.text = host.meshy_outdir
	if path.strip_edges() != "":
		host._set_meshy_file(path)
	elif host.meshy_file_edit.text.strip_edges() == "" and host.meshy_last_file != "" and FileAccess.file_exists(host.meshy_last_file):
		host._set_meshy_file(host.meshy_last_file)
	if not host.meshy_placed:
		host._center_meshy_win()
		host.meshy_placed = true
	var out_now = host.meshy_out_edit.text.strip_edges()
	if out_now != "" and DirAccess.dir_exists_absolute(out_now):
		host.meshy_open_dir_btn.disabled = false
	if FileAccess.file_exists(host.meshy_last_blend):
		host.meshy_open_blend_btn.disabled = false
	host.meshy_win.always_on_top = true
	host.meshy_win.visible = true
	host.meshy_win.grab_focus()


static func _set_meshy_file(host, path: String)-> void:
	path = path.strip_edges()
	if path == "":
		return
	host.meshy_file_edit.text = path
	host.meshy_last_file = path
	if host.meshy_out_edit.text.strip_edges() == "":
		host.meshy_out_edit.text = path.get_base_dir()


static func _pick_meshy_file(host)-> void:
	if host.meshy_file_edit.text.strip_edges() != "":
		host.meshy_file_dlg.current_dir = host.meshy_file_edit.text.strip_edges().get_base_dir()
	host.meshy_file_dlg.popup_centered_ratio(0.72)


static func _pick_meshy_outdir(host)-> void:
	if host.meshy_out_edit.text.strip_edges() != "":
		host.meshy_dir_dlg.current_dir = host.meshy_out_edit.text.strip_edges()
	host.meshy_dir_dlg.popup_centered_ratio(0.55)


static func _meshy_set_status(host, text: String, color: Color)-> void:
	if host.meshy_status == null:
		return
	host.meshy_status.text = text
	host.meshy_status.add_theme_color_override("font_color", color)


static func _meshy_log_line(host, text: String)-> void:
	if host.meshy_log == null:
		return
	host.meshy_log.append_text(text)
	if not text.ends_with("\n"):
		host.meshy_log.append_text("\n")


static func _start_meshy(host)-> void:
	if host.meshy_busy:
		return
	var file_path = host.meshy_file_edit.text.strip_edges()
	if file_path == "" or not file_path.to_lower().ends_with(".meshy"):
		host._meshy_set_status("先选一个 .meshy 文件", Color(1.0, 0.62, 0.42))
		return
	if not FileAccess.file_exists(file_path):
		host._meshy_set_status("找不到这个文件", Color(1.0, 0.42, 0.42))
		host._meshy_log_line("✗ 文件不存在：" + file_path)
		return
	var outdir = host.meshy_out_edit.text.strip_edges()
	if outdir == "":
		outdir = file_path.get_base_dir()
	if not DirAccess.dir_exists_absolute(outdir):
		var mk = DirAccess.make_dir_recursive_absolute(outdir)
		if mk != OK:
			host._meshy_set_status("输出目录打不开", Color(1.0, 0.42, 0.42))
			host._meshy_log_line("✗ 无法创建输出目录：" + outdir)
			return
	var node_exe = host._meshy_node_path()
	var decrypt_script = host._meshy_decrypt_script()
	var blend_script = host._meshy_blend_script()
	var blender = host._meshy_blender_path()
	if not FileAccess.file_exists(node_exe) or not FileAccess.file_exists(decrypt_script):
		host._meshy_set_status("解密后端缺失", Color(1.0, 0.42, 0.42))
		host._meshy_log_line("✗ 找不到 Meshy 解密后端：\n  " + node_exe + "\n  " + decrypt_script)
		return
	host.meshy_mode = ["glb", "blend", "both"][clampi(host.meshy_mode_opt.selected, 0, 2)]
	host.meshy_render = host.meshy_render_check.button_pressed
	host.meshy_outdir = outdir
	host.meshy_last_file = file_path
	host._save_cfg()

	host.meshy_busy = true
	host.meshy_start_btn.disabled = true
	host.meshy_open_dir_btn.disabled = true
	host.meshy_open_blend_btn.disabled = true
	host.meshy_log.clear()
	host._meshy_log_line("▶ 开始处理：" + file_path)
	host._meshy_log_line("  输出目录：" + outdir)
	host._meshy_log_line("  格式：" + {"glb": "只要 GLB", "blend": "只要 BLEND", "both": "GLB + BLEND"}.get(host.meshy_mode, host.meshy_mode))
	if host.meshy_mode != "glb" and not FileAccess.file_exists(blender):
		host._meshy_log_line("  警告：找不到 Blender（" + blender + "），BLEND 这一步会失败")
	host._meshy_set_status("正在解密…", Color(0.62, 0.78, 1.0))

	host.meshy_thread = Thread.new()
	var err = host.meshy_thread.start(host._meshy_worker.bind(file_path, outdir, host.meshy_mode, host.meshy_render, node_exe, decrypt_script, blend_script, blender))
	if err != OK:
		host.meshy_thread = null
		host.meshy_busy = false
		host.meshy_start_btn.disabled = false
		host._meshy_set_status("线程启动失败", Color(1.0, 0.42, 0.42))
		host._meshy_log_line("✗ 无法启动后台线程（%d）" % err)


static func _meshy_worker(host, file_path: String, outdir: String, mode: String, render_preview: bool, node_exe: String, decrypt_script: String, blend_script: String, blender: String)-> void:
	var log_text = ""
	var base = file_path.get_file().get_basename()
	var glb_path = outdir.path_join(base + ".glb")
	var blend_path = outdir.path_join(base + ".blend")
	var preview_path = outdir.path_join(base + "_preview.png")
	# 只要 BLEND 时用临时 GLB，成功后再清掉，别在输出目录多留一个文件
	if mode == "blend":
		glb_path = outdir.path_join(base + "_niuniu_tmp.glb")
	var started = Time.get_unix_time_from_system()

	log_text += "▸ 解密 .meshy → GLB\n"
	var out: Array = []
	var code = OS.execute(node_exe, ["--no-warnings", decrypt_script, file_path, glb_path], out, true)
	log_text += host._meshy_tail(out)
	if code != 0 or not FileAccess.file_exists(glb_path) or FileAccess.get_modified_time(glb_path) < started - 1:
		log_text += "✗ 解密失败（exit %d）\n" % code
		var keep_glb = glb_path if FileAccess.file_exists(glb_path) else ""
		host.call_deferred("_on_meshy_job_done", false, log_text, keep_glb, "", "", outdir)
		return
	log_text += "✓ GLB 已生成：%s（%s）\n" % [glb_path, host._meshy_size_text(glb_path)]

	if mode == "glb":
		host.call_deferred("_on_meshy_job_done", true, log_text, glb_path, "", "", outdir)
		return

	if not FileAccess.file_exists(blender):
		log_text += "✗ 找不到 Blender：%s\n" % blender
		host.call_deferred("_on_meshy_job_done", false, log_text, glb_path, "", "", outdir)
		return

	log_text += "▸ Blender 正在转 .blend（可能要几十秒）…\n"
	var args: Array = ["-b", "--factory-startup", "--python", blend_script, "--", glb_path, blend_path]
	if render_preview:
		args.append("--render")
		args.append(preview_path)
	var bout: Array = []
	var bcode = OS.execute(blender, args, bout, true)
	log_text += host._meshy_tail(bout)
	if bcode != 0 or not FileAccess.file_exists(blend_path) or FileAccess.get_modified_time(blend_path) < started - 1:
		log_text += "✗ BLEND 转换失败（exit %d）\n" % bcode
		host.call_deferred("_on_meshy_job_done", false, log_text, glb_path, "", "", outdir)
		return
	log_text += "✓ BLEND 已生成：%s（%s）\n" % [blend_path, host._meshy_size_text(blend_path)]
	if render_preview:
		if FileAccess.file_exists(preview_path):
			log_text += "✓ 预览图：%s\n" % preview_path
		else:
			log_text += "· 预览图没有生成，但 .blend 已经好了\n"
	if mode == "blend":
		var rm = DirAccess.remove_absolute(glb_path)
		if rm == OK:
			log_text += "· 已清理中间 GLB，只留下 .blend\n"
			glb_path = ""
		else:
			log_text += "· 中间 GLB 没清掉，留在输出目录里\n"
	host.call_deferred("_on_meshy_job_done", true, log_text, glb_path, blend_path, preview_path if render_preview else "", outdir)


static func _open_meshy_outdir(host)-> void:
	var p = host.meshy_last_outdir
	if p == "":
		p = host.meshy_out_edit.text.strip_edges()
	if p != "" and DirAccess.dir_exists_absolute(p):
		OS.shell_open(p)


static func _open_meshy_blend(host)-> void:
	if not FileAccess.file_exists(host.meshy_last_blend):
		return
	var blender = host._meshy_blender_path()
	if FileAccess.file_exists(blender):
		OS.create_process(blender, [host.meshy_last_blend])
	else:
		OS.shell_open(host.meshy_last_blend)


static func _debug_peek(host)-> void:
	print("[自测] 偷看开始 key=", host.api_key != "", " peek_on=", host.peek_on)
	await host.get_tree().create_timer(2.0).timeout
	host._peek_now()


static func _has_text_key(host) -> bool:
	return host.agnes_key.strip_edges() != "" or host.api_key.strip_edges() != ""


static func _join_api(host, base: String, path: String) -> String:
	return base.strip_edges().trim_suffix("/") + path


static func _meshy_node_path(host) -> String:
	return host._meshy_home() + "/bin/node.exe"


static func _meshy_decrypt_script(host) -> String:
	return host._meshy_home() + "/code/decrypt.mjs"


static func _meshy_blend_script(host) -> String:
	return host._meshy_home() + "/code/glb_to_blend.py"
