extends RefCounted

const NiuToolDispatcher = preload("res://scripts/ai/tool_dispatcher.gd")
const NiuAgentLog = preload("res://scripts/core/agent_log.gd")
const NiuChatLogic = preload("res://scripts/ui/chat_logic.gd")
const NiuMcpLogic = preload("res://scripts/ai/mcp_logic.gd")

# 从 main.gd 成组搬出（2026-12-06），逐函数包装回主脚本，行为不变。

static func _on_music_state(host, playing: bool)-> void:
	if playing == host.bob_on:
		return
	host.bob_on = playing
	print("[唱歌] 摇头晃脑 ", "开" if playing else "停")
	if playing:
		host._show_music_bar()


static func _on_click(host, pos: Vector2)-> void:
	host.idle_clock = 0.0
	host.sit_timer = 0.0
	if host.state == host.S.SLEEP:
		host._wake_up()
		return
	if host.chat_open:
		# 聊天开着也让人能摸牛牛；不抢聊天窗的输入，只做本体反馈。
		host._pet_part(host._part_at(pos))
		return
	host._pet_part(host._part_at(pos))


static func _on_lyric_input(host, ev: InputEvent)-> void:
	if host.little_win == null or host.lyric_through:
		return
	if ev is InputEventMouseButton:
		var mb = ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				# 锁按钮必须优先，否则会被根节点的拖拽吃掉。
				if host._lyr_win_hit_lock(mb.position):
					return
				if host._lyr_grip_hit(mb.position):
					host.lyr_drag = false
					host.lyr_resize = true
					host.lyr_resize_start_mouse = DisplayServer.mouse_get_position()
					host.lyr_resize_start_size = host.little_win.size
				elif not host.lyr_locked:
					host.lyr_drag = true
					host.lyr_drag_off = Vector2(DisplayServer.mouse_get_position()) - Vector2(host.little_win.position)
			else:
				if host.lyr_resize:
					host._end_lyric_resize()
				else:
					host._end_lyric_drag()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			host._toggle_lyrics(false)


static func _on_track_changed(host, title: String, artist: String)-> void:
	host.cur_song = artist + " - " + title
	if host.music_now:
		host.music_now.text = host._t("现在播放：", "Now playing: ") + title + " · " + artist
	host._show_bubble("♪ " + title)
	host._act_once("Talk", 3.0)
	host._show_music_bar()
	host._refetch_lyrics()


static func _on_weather(host, result: int, code: int, _h: PackedStringArray, body: PackedByteArray)-> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var txt = body.get_string_from_utf8().strip_edges()
	if txt == "" or txt.length() > 48:
		return
	host.weather_text = txt
	if host.t < 40.0 and host.state != host.S.SLEEP and not host.chat_open:
		host._show_bubble("外面" + txt)


static func _on_setwin_head_input(host, ev: InputEvent)-> void:
	if host.set_win == null:
		return
	if ev is InputEventMouseButton:
		var mb = ev as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		host.setwin_drag = mb.pressed
		if host.setwin_drag:
			host.setwin_drag_mouse = DisplayServer.mouse_get_position()
			host.setwin_drag_pos = host.set_win.position
	elif ev is InputEventMouseMotion:
		var mm = ev as InputEventMouseMotion
		if host.setwin_drag and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT):
			var now = DisplayServer.mouse_get_position()
			host.set_win.position = host.setwin_drag_pos + (now - host.setwin_drag_mouse)
		elif host.setwin_drag:
			host.setwin_drag = false


static func _on_setwin_window_input(host, ev: InputEvent)-> void:
	if ev is InputEventMouseButton:
		var mb = ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			host.setwin_drag = false


static func _on_clear_chat_pressed(host)-> void:
	if not host.chat_clear_arm:
		host.chat_clear_arm = true
		if host.chat_clear_btn:
			host.chat_clear_btn.text = "再点一次"
		host.get_tree().create_timer(3.0).timeout.connect(func():
			host.chat_clear_arm = false
			if is_instance_valid(host.chat_clear_btn):
				host.chat_clear_btn.text = "清空")
		return
	host.chat_clear_arm = false
	if host.chat_clear_btn:
		host.chat_clear_btn.text = "清空"
	host.chat_hist_all.clear()
	host.chat_items.clear()
	host.chat_dirty = true
	host.chat_rewrite_needed = true
	host._rebuild_chat_from_history()
	host._render_history()
	host._refresh_chat_save_ui()
	host._chat_status("记录已清空，点「保存记录」才会真正写入")


static func _on_quick_chip(host, btn: Button)-> void:
	if btn == null:
		return
	host._fill_chat_input(str(btn.get_meta("en_fill" if host.lang == "en" else "zh_fill")))


static func _on_chat_input_event(host, ev: InputEvent)-> void:
	if ev is InputEventKey:
		var k = ev as InputEventKey
		if k.pressed and k.keycode == KEY_V and (k.ctrl_pressed or k.meta_pressed) and DisplayServer.clipboard_has_image():
			host._paste_chat_image()
			if host.chat_input:
				host.chat_input.accept_event()


static func _on_chat_image_picked(host, path: String)-> void:
	var img = Image.load_from_file(path)
	host._set_chat_pic(img)


static func _on_chat_done(host, result: int, code: int, _headers: PackedStringArray, body: PackedByteArray)-> void:
	host.chat_busy = false
	var shot = host.chat_shot_pending
	if host.chat_send:
		host.chat_send.disabled = false
	host.talk_until = 0.0
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		var hint = "网络没通（%d）" % result
		if result == HTTPRequest.RESULT_SUCCESS:
			hint = "HTTP %d" % code
			if code == 401:
				hint = "API Key 不对，或没填对"
			elif code == 402:
				hint = "账户余额不足"
			elif code == 429:
				hint = "请求太频繁，慢一点"
		NiuAgentLog.model_error(host, "chat", hint, {"http": code, "result": result})
		if host._try_chat_fallback(hint):
			return
		host.chat_shot_pending = false
		host._chat_status(hint)
		if shot:
			host._append_chat("牛牛", "屏幕拍下来了，但接口没让看（%s），我不敢瞎说。你检查下 Key 或模型。" % hint, Color(0.86, 0.94, 0.9))
		return
	var txt = body.get_string_from_utf8()
	var data = JSON.parse_string(txt)
	NiuAgentLog.model_response(host, "chat", code, txt, {"shot": shot})
	if typeof(data) != TYPE_DICTIONARY or not data.has("choices") or not (data["choices"] is Array) or data["choices"].size() == 0:
		if host._try_chat_fallback("返回内容看不懂"):
			return
		host.chat_shot_pending = false
		host._chat_status("返回内容看不懂：" + txt.substr(0, 60))
		if shot:
			host._append_chat("牛牛", "屏幕拍下来了，但模型返回的格式不对，我没看到内容，不敢编。", Color(0.86, 0.94, 0.9))
		return
	var first = data["choices"][0]
	if typeof(first) != TYPE_DICTIONARY or not first.has("message"):
		if host._try_chat_fallback("返回格式不对"):
			return
		host.chat_shot_pending = false
		host._chat_status("返回格式不对，再试一次？")
		if shot:
			host._append_chat("牛牛", "屏幕拍下来了，但模型没正常回话，我不敢编。", Color(0.86, 0.94, 0.9))
		return
	var reply: String = str(first["message"].get("content", "")).strip_edges()
	# 牛牛会在回复末尾带一行隐藏状态，交给亲密值模块自己判断加减；从这里开始正文不再带标记。
	var aff_node = host.get_node_or_null("Affection")
	if aff_node != null and aff_node.has_method("apply_ai_state"):
		reply = str(aff_node.apply_ai_state(reply))
	if reply == "":
		print("[聊天] 空回复 code=", code, " body=", txt.substr(0, 300))
		# 第一次：保留 JSON 模式降温度；第二次：去掉 response_format 兜底，避免一直吐空白
		if not shot and host.chat_retry_stage < 2 and not host.chat_req_body.is_empty():
			host.chat_retry_stage += 1
			var retry_body = host.chat_req_body.duplicate(true)
			retry_body["temperature"] = 0.25 if host.chat_retry_stage == 1 else 0.4
			retry_body["max_tokens"] = 800 if host.chat_retry_stage == 1 else 1000
			if host.chat_retry_stage == 2:
				retry_body.erase("response_format")
			print("[聊天] 空回复，第 ", host.chat_retry_stage, " 次兜底重试")
			host._request_chat(retry_body, false, false)
			return
		if host._try_chat_fallback("返回是空的"):
			return
		host.chat_shot_pending = false
		host._chat_status("它没说话，再问一次？")
		if shot:
			host._append_chat("牛牛", "屏幕拍下来了，但模型没说话，我不敢编。", Color(0.86, 0.94, 0.9))
		return
	host.chat_shot_pending = false
	host.chat_using_fallback = false
	print("[聊天] 回复：", reply)
	# 模型按工具协议回了 JSON：交给分发器真正干活，不再当普通聊天贴出来。
	# 纯聊天模式不执行工具；只有干活模式才允许 action。
	var act := {}
	if host.chat_mode == "work":
		act = NiuToolDispatcher.parse_action(reply)
	if not act.is_empty():
		host.chat_shot_pending = false
		host.chat_using_fallback = false
		host._chat_status("")
		NiuAgentLog.event(host, "agent_action", {"action": str(act.get("action", "")), "args": act.get("args", {})})
		EventBus.ai_response_received.emit(str(act.get("action", "")), act.get("args", {}))
		host._save_cfg()
		return
	var rs := reply.strip_edges()
	var protocol_like := rs.begins_with("{") and (rs.contains("\"action\"") or rs.contains("\"args\""))
	if host.chat_mode == "chat" and protocol_like:
		host._append_chat("牛牛", "现在是纯聊天模式，我不动工具；要干活就点上面的「干」切过去。", Color(0.86, 0.94, 0.9))
		host.chat_busy = false
		if host.chat_send:
			host.chat_send.disabled = false
		return
	# 模型有时会把自己脑补的“工具返回”当回答（有 ok/tabId 或【代码输出】却没有 action），纠正一次让它按协议重来
	var need_fix := false
	if protocol_like:
		need_fix = true
	elif reply.begins_with("{") and not host.chat_req_body.is_empty():
		var probe = JSON.parse_string(reply)
		if typeof(probe) == TYPE_DICTIONARY and not probe.has("action") and not probe.has("error"):
			need_fix = true
	elif reply.begins_with("【") and not reply.begins_with("【聊天"):
		need_fix = true
	elif reply.contains("【windows") or reply.contains("【pond") or reply.contains("Screenshot Saved To") or reply.contains("【代码输出】") \
			or reply.begins_with("<System") or reply.begins_with("<system") or reply.contains("工具调用无返回内容") \
			or reply.begins_with("<｜｜") or reply.contains("<｜｜DSML") or reply.contains(" invoke name="):
		need_fix = true
	if need_fix and host.chat_format_retry < 2 and not host.chat_req_body.is_empty():
		host.chat_format_retry += 1
		var fix_body = host.chat_req_body.duplicate(true)
		if fix_body["messages"] is Array:
			var fix_text = "[系统纠正] 你刚才只复述了一个工具结果，没有给出 action。必须只输出一个 JSON：{\"action\":\"...\",\"args\":{...}}；事情做完就用 {\"action\":\"chat\",\"args\":{\"reply\":\"...\"}}。不要输出【windows·…】【pond·…】【代码输出】、tabId、ok、Saved To 或任何工具返回。"
			(fix_body["messages"] as Array).append({"role": "user", "content": fix_text})
		fix_body["temperature"] = 0.3
		host.chat_busy = true
		if host.chat_send:
			host.chat_send.disabled = true
		host._chat_status("格式不对，纠正一下…")
		NiuAgentLog.event(host, "format_retry", {"reply": reply.substr(0, 400)})
		host._request_chat(fix_body, false, false)
		return
	# 模型连着两次只吐工具结果：如果是明确的“截图保存到某个路径”，
	# 直接用桌面技能补一张，至少不把时间浪费在格式循环上。
	if NiuChatLogic._is_fake_tool_text(reply) and str(host.last_user_say).contains("截图"):
		var shot_path = NiuToolDispatcher._guess_save_path(str(host.last_user_say))
		if shot_path != "":
			NiuAgentLog.event(host, "format_failed", {"reply": reply.substr(0, 400), "fallback": "desktop_screenshot"})
			host._append_chat("牛牛", "模型格式卡了一下，我直接用桌面技能补一张。", Color(0.86, 0.94, 0.9))
			NiuMcpLogic.desktop(host, {"op": "screenshot", "path": shot_path})
			host.chat_busy = false
			if host.chat_send:
				host.chat_send.disabled = false
			return
	# 图只用这一次：把上下文里那条数组内容压成文字，下一轮不再重传图片
	if NiuChatLogic._is_fake_tool_text(reply):
		NiuAgentLog.event(host, "format_failed", {"reply": reply.substr(0, 400)})
		host._chat_status("")
		host._append_chat("牛牛", "我这边格式卡住了，你再发一次刚才那句…", Color(0.86, 0.94, 0.9))
		host.chat_busy = false
		if host.chat_send:
			host.chat_send.disabled = false
		return
	if host.msgs.size() > 0 and host.msgs[host.msgs.size() - 1] is Dictionary:
		var last_d: Dictionary = host.msgs[host.msgs.size() - 1]
		if last_d.get("content") is Array:
			var t2 = ""
			for part in (last_d["content"] as Array):
				if part is Dictionary and str(part.get("type", "")) == "text":
					t2 += str(part.get("text", ""))
			last_d["content"] = t2 + "（图）"
	host.msgs.append({"role": "assistant", "content": reply})
	host.last_niuniu_say = reply
	host._append_chat("牛牛", reply, Color(0.86, 0.94, 0.9))
	# 它刚提过的歌名记下来，接着主人说"唱两句/来这首"就点这首
	var said_song = host._extract_song(reply)
	if said_song != "":
		host.pending_song = said_song
		host.pending_artist = ""
		for who in host.music.SINGERS:
			if reply.contains(who):
				host.pending_artist = who
				break
	host._save_chat_log()
	host._chat_status("")
	host.affinity = clampi(host.affinity + 2, 0, 100)
	host._refresh_menu_text()
	host._save_cfg()
	host._show_bubble(reply.substr(0, 24))
	host._play_once("Happy")
	host._maybe_chat_sticker()


static func _on_gen_done(host, result: int, code: int, _headers: PackedStringArray, body: PackedByteArray)-> void:
	NiuAgentLog.model_response(host, "image", code, body.get_string_from_utf8().substr(0, 1600), {"result": result})
	if result != HTTPRequest.RESULT_SUCCESS:
		host._finish_image_error("网络没通（%d）" % result)
		return
	var txt = body.get_string_from_utf8()
	if code != 200:
		host._finish_image_error("HTTP %d · %s" % [code, host._api_error_text(txt)])
		return
	var data = JSON.parse_string(txt)
	if typeof(data) != TYPE_DICTIONARY or not data.has("data") or not (data["data"] is Array) or data["data"].size() == 0:
		host._finish_image_error("接口没返回图片")
		return
	var item = data["data"][0]
	if typeof(item) != TYPE_DICTIONARY:
		host._finish_image_error("返回的图片格式不对")
		return
	var remote = str(item.get("url", "")).strip_edges()
	var b64 = str(item.get("b64_json", "")).strip_edges()
	if remote.begins_with("data:"):
		host._finish_image_b64(remote)
	elif remote != "":
		host._download_generated_image(remote)
	elif b64 != "":
		host._finish_image_b64(b64)
	else:
		host._finish_image_error("接口没给图片地址")


static func _on_gen_downloaded(host, result: int, code: int, _headers: PackedStringArray, body: PackedByteArray)-> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		host._finish_image_error("图片下载没通（%d）" % result)
		return
	if code != 200:
		host._finish_image_error("图片下载 HTTP %d" % code)
		return
	host._finish_image_buffer(body)


static func _on_peek_done(host, result: int, code: int, _h: PackedStringArray, body: PackedByteArray)-> void:
	host.peek_busy = false
	NiuAgentLog.model_response(host, "peek", code, body.get_string_from_utf8().substr(0, 1600), {"result": result})
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		var why = "网络没通（%d）" % result if result != HTTPRequest.RESULT_SUCCESS else "HTTP %d" % code
		if host._try_peek_fallback(why):
			return
		print("[偷看] 没看成 result=", result, " code=", code)
		host.peek_using_fallback = false
		host._peek_backoff()
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY or not data.has("choices") or not (data["choices"] is Array) or data["choices"].size() == 0:
		if host._try_peek_fallback("返回格式不对"):
			return
		host.peek_using_fallback = false
		host._peek_backoff()
		return
	var first = data["choices"][0]
	if typeof(first) != TYPE_DICTIONARY or not first.has("message"):
		if host._try_peek_fallback("返回格式不对"):
			return
		host.peek_using_fallback = false
		host._peek_backoff()
		return
	var reply: String = str(first["message"].get("content", "")).strip_edges()
	if reply == "":
		if host._try_peek_fallback("返回是空的"):
			return
		host.peek_using_fallback = false
		host._peek_backoff()
		return
	host.peek_using_fallback = false
	reply = reply.replace("\"", "").replace("“", "").replace("”", "").replace("\n", " ")
	print("[偷看] ", reply)
	NiuAgentLog.proactive(host, "peek_reply", {"text": reply.substr(0, 600)})
	host.peek_fail = 0
	var social_gap = maxf(300.0, float(host.social_interval_min) * 60.0)
	host.peek_cd = randf_range(social_gap * 0.95, social_gap * 1.05)
	host.chatter_cd = maxf(host.chatter_cd, social_gap * 0.95)
	host._show_bubble(reply.substr(0, 30))
	host._play_once("Talk")
	host.talk_until = host.t + 2.8
	host.affinity = clampi(host.affinity + 1, 0, 100)
	# 也记进聊天：之后打开聊天，他知道自己刚才瞄到过什么
	if host.chat_box != null:
		host._append_chat("牛牛", reply, Color(0.86, 0.94, 0.9))
	host.msgs.append({"role": "assistant", "content": "（我刚偷瞄了一眼主人的屏幕，小声说：" + reply + "）"})
	if host.msgs.size() > 14:
		host.msgs = host.msgs.slice(host.msgs.size() - 14)
	host._save_chat_log()
	host._refresh_menu_text()
	host._save_cfg()


static func _on_files_dropped(host, files: PackedStringArray)-> void:
	for f in files:
		if str(f).to_lower().ends_with(".meshy"):
			host._open_meshy_tool(str(f))
			return


static func _on_meshy_file_text_changed(host, text: String)-> void:
	if text.strip_edges().to_lower().ends_with(".meshy") and host.meshy_out_edit.text.strip_edges() == "":
		host.meshy_out_edit.text = text.strip_edges().get_base_dir()


static func _on_meshy_file_selected(host, path: String)-> void:
	host._set_meshy_file(path)


static func _on_meshy_dir_selected(host, path: String)-> void:
	host.meshy_out_edit.text = path


static func _on_meshy_mode_changed(host, index: int)-> void:
	host.meshy_mode = ["glb", "blend", "both"][clampi(index, 0, 2)]
	host._sync_meshy_render_enabled()
	host._save_cfg()


static func _on_meshy_job_done(host, ok: bool, log_text: String, glb_path: String, blend_path: String, preview_path: String, outdir: String)-> void:
	if host.meshy_thread != null:
		host.meshy_thread.wait_to_finish()
		host.meshy_thread = null
	host.meshy_busy = false
	host.meshy_start_btn.disabled = false
	host.meshy_last_glb = glb_path
	host.meshy_last_blend = blend_path
	host.meshy_last_preview = preview_path
	host.meshy_last_outdir = outdir
	host.meshy_outdir = outdir
	if log_text != "":
		host._meshy_log_line(log_text)
	host.meshy_open_dir_btn.disabled = not DirAccess.dir_exists_absolute(outdir)
	host.meshy_open_blend_btn.disabled = not FileAccess.file_exists(blend_path)
	if ok:
		host._meshy_set_status("转换完成", Color(0.56, 0.80, 0.62))
		host._play_sfx("pop", 1.05)
		if not host.meshy_win.visible:
			host._show_bubble("Meshy 模型解好啦～")
	else:
		host._meshy_set_status("转换失败，看日志", Color(1.0, 0.48, 0.42))
	host._save_cfg()

