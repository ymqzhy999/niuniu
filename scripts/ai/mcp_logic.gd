extends RefCounted
## MCP 技能入口：桌面（Windows-MCP）、浏览器（Pond）、原生网页读取。
## 所有调用都走本机 127.0.0.1:19817 的 Python 桥，异步返回给 Agent，不卡 Godot 主线程。

const NiuAgentLog = preload("res://scripts/core/agent_log.gd")
const MCP_MAX_STEPS := 10


static func _log(host, event: String, data: Dictionary = {}) -> void:
	NiuAgentLog.event(host, event, data)


static func _start_bridge(host) -> void:
	if not host.mcp_on:
		host.mcp_ready = false
		host.mcp_win_ready = false
		host.mcp_pond_ready = false
		host.mcp_last_status = "MCP 已关闭（设置里可开）"
		return
	if host.mcp_http == null:
		host.mcp_http = HTTPRequest.new()
		host.mcp_http.timeout = 90.0
		host.add_child(host.mcp_http)
		host.mcp_http.request_completed.connect(host._on_mcp_done)
	if host.mcp_probe_http == null:
		host.mcp_probe_http = HTTPRequest.new()
		host.mcp_probe_http.timeout = 2.0
		host.add_child(host.mcp_probe_http)
		host.mcp_probe_http.request_completed.connect(host._on_mcp_probe)
	if host.mcp_tools_http == null:
		host.mcp_tools_http = HTTPRequest.new()
		host.mcp_tools_http.timeout = 25.0
		host.add_child(host.mcp_tools_http)
		host.mcp_tools_http.request_completed.connect(host._on_mcp_tools)
	if host.mcp_bridge_launched:
		return
	host.mcp_bridge_launched = true
	var script := ProjectSettings.globalize_path("res://tools/niuniu_mcp.py")
	if not FileAccess.file_exists(script):
		host.mcp_last_status = "缺少 tools/niuniu_mcp.py"
		_log(host, "mcp_bridge_error", {"error": host.mcp_last_status})
		return
	var log_path := ProjectSettings.globalize_path("user://logs/agent.log")
	var auto_consent := "1" if host.mcp_auto_consent else "0"
	var pid := OS.create_process("python", [script, "--port", str(host.mcp_port), "--log", log_path,
		"--auto-consent", auto_consent, "--action-interval", str(host.mcp_action_interval)])
	host.mcp_bridge_pid = pid
	host.mcp_last_status = "桥接启动中…"
	_log(host, "mcp_bridge_spawn", {"pid": pid, "port": host.mcp_port, "script": script})
	# 桥接本身很轻；给它 1.2 秒起来再探健康，避免和启动抢 CPU
	host.get_tree().create_timer(1.2).timeout.connect(func(): host._mcp_probe())


static func _mcp_probe(host) -> void:
	if not host.mcp_on:
		host.mcp_ready = false
		host.mcp_win_ready = false
		host.mcp_pond_ready = false
		host.mcp_last_status = "MCP 已关闭（设置里可开）"
		return
	if host.mcp_probe_http == null:
		_start_bridge(host)
		return
	if host.mcp_probe_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	host.mcp_probe_tries += 1
	var err = host.mcp_probe_http.request(host._mcp_url() + "/health", [], HTTPClient.METHOD_GET)
	if err != OK:
		_on_probe_failed(host)
		return


static func _on_probe_failed(host) -> void:
	host.mcp_ready = false
	host.mcp_win_ready = false
	host.mcp_pond_ready = false
	host.mcp_bridge_seen = false
	if host.mcp_probe_tries < 30:
		host.mcp_last_status = "桥接/技能启动中…（%d/30）" % (host.mcp_probe_tries + 1)
		if host.set_panel:
			host._sync_settings()
		host.get_tree().create_timer(1.2).timeout.connect(func(): host._mcp_probe())
	else:
		# 桥可能真的没起来。保留 pending，下一次用户下指令时会重新探测。
		host.mcp_last_status = "桥接没起来（再发一次指令会重试）"
		if host.set_panel:
			host._sync_settings()
		_log(host, "mcp_bridge_unreachable", {"tries": host.mcp_probe_tries})


static func _server_ready(host, server: String) -> bool:
	match server:
		"windows":
			return host.mcp_win_ready
		"pond":
			return host.mcp_pond_ready
		_:
			# native / browser 兜底工具只要桥能访问就能跑，不依赖 Pond 扩展
			return host.mcp_ready


static func _pending_ready(host) -> bool:
	if host.mcp_pending.is_empty():
		return false
	return host.mcp_ready and _server_ready(host, str(host.mcp_pending.get("server", "windows")))


static func _fetch_mcp_tools(host) -> void:
	if host.mcp_tools_fetched or host.mcp_tools_http == null:
		return
	if host.mcp_tools_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var err = host.mcp_tools_http.request(host._mcp_url() + "/tools?server=all", [], HTTPClient.METHOD_GET)
	if err != OK:
		_log(host, "mcp_tools_error", {"error": "request %d" % err})


static func _on_mcp_tools(host, result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_log(host, "mcp_tools_error", {"error": "result %d / HTTP %d" % [result, code]})
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY or not bool(data.get("ok", false)):
		_log(host, "mcp_tools_error", {"error": "bad json"})
		return
	var servers = data.get("servers", {})
	if typeof(servers) != TYPE_DICTIONARY:
		return
	var lines: Array = []
	var win_count := 0
	var pond_count := 0
	for server_name in ["windows", "pond"]:
		var arr = servers.get(server_name, [])
		if typeof(arr) != TYPE_ARRAY:
			continue
		if server_name == "windows":
			win_count = arr.size()
		else:
			pond_count = arr.size()
		for t in arr:
			if typeof(t) != TYPE_DICTIONARY:
				continue
			var tool_name = str(t.get("name", "")).strip_edges()
			if tool_name == "":
				continue
			var desc = str(t.get("description", "")).replace("\n", " ").replace("\r", " ").strip_edges()
			if desc.length() > 90:
				desc = desc.substr(0, 90) + "…"
			var schema = t.get("inputSchema", {})
			var prop_names := ""
			if typeof(schema) == TYPE_DICTIONARY and typeof(schema.get("properties", {})) == TYPE_DICTIONARY:
				prop_names = ",".join((schema.get("properties", {}) as Dictionary).keys())
			lines.append("- [%s] %s(%s)：%s" % [server_name, tool_name, prop_names, desc])
	if not lines.is_empty():
		host.mcp_tools_prompt = "\n".join(lines)
		var complete := (not bool(host.mcp_windows_on) or win_count > 0) \
			and (not bool(host.mcp_pond_on) or pond_count > 0)
		host.mcp_tools_fetched = complete
		_log(host, "mcp_tools_loaded", {"count": lines.size(), "windows": win_count,
			"pond": pond_count, "complete": complete})
	else:
		_log(host, "mcp_tools_error", {"error": "empty tools"})


static func _on_mcp_probe(host, result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		var bridge_ok := typeof(data) == TYPE_DICTIONARY and bool(data.get("ok", false))
		var servers: Dictionary = {}
		if typeof(data) == TYPE_DICTIONARY:
			servers = data.get("servers", {}) as Dictionary
		var win_ready := bool((servers.get("windows", {}) as Dictionary).get("ready", false))
		var pond_ready := bool((servers.get("pond", {}) as Dictionary).get("ready", false))
		host.mcp_win_ready = win_ready
		host.mcp_pond_ready = pond_ready
		if bridge_ok:
			# 桥可用就算 ready：原生网页读取 / Chrome 兜底不依赖两个子服务。
			host.mcp_ready = true
			host.mcp_probe_tries = 0
			if win_ready and pond_ready:
				host.mcp_last_status = "桌面/浏览器技能已就绪"
			elif win_ready:
				host.mcp_last_status = "桌面技能已就绪，浏览器连接中…"
			elif pond_ready:
				host.mcp_last_status = "浏览器技能已就绪，桌面启动中…"
			else:
				host.mcp_last_status = "桥已连接，技能启动中…"
			if host.set_panel:
				host._sync_settings()
			if not host.mcp_bridge_seen:
				host.mcp_bridge_seen = true
				_log(host, "mcp_bridge_ready", {"pid": host.mcp_bridge_pid, "port": host.mcp_port,
					"windows": win_ready, "pond": pond_ready})
			if not host.mcp_tools_fetched:
				_fetch_mcp_tools(host)
			if _pending_ready(host):
				var p = host.mcp_pending
				host.mcp_pending = {}
				_mcp_do(host, str(p.get("server", "windows")), str(p.get("tool", "")),
					p.get("args", {}), str(p.get("image", "")), float(p.get("timeout", 70.0)))
				return
			# 目标子服务还没就绪，或还没全部就绪：继续探测，不要把 pending 丢掉。
			if not host.mcp_pending.is_empty() or not win_ready or not pond_ready:
				host.get_tree().create_timer(1.2).timeout.connect(func(): host._mcp_probe())
			return
	# 桥能访问但子服务仍未 ready，继续等；保留 pending。
	if host.mcp_probe_tries < 30:
		host.mcp_last_status = "技能启动中…（%d/30）" % (host.mcp_probe_tries + 1)
		if host.set_panel:
			host._sync_settings()
		host.get_tree().create_timer(1.2).timeout.connect(func(): host._mcp_probe())
		return
	_on_probe_failed(host)


static func _mcp_call(host, server: String, tool: String, args: Dictionary, timeout := 70.0, image_path := "") -> bool:
	print("[MCP] 调用 ", server, "/", tool, " on=", host.mcp_on, " pond=", host.mcp_pond_on, " ready=", host.mcp_ready, " busy=", host.mcp_busy, " steps=", host.agent_steps)
	if not host.mcp_on:
		host._show_bubble("MCP 在设置里关掉了")
		return false
	if host.mcp_busy:
		host._show_bubble("我手上还有活，等这一下做完…")
		return false
	if host.agent_steps >= MCP_MAX_STEPS:
		host._show_bubble("这次连续操作有点多，我先停一下喘口气哞")
		return false
	if server.strip_edges() == "" or tool.strip_edges() == "":
		host._show_bubble("这次没拿到要调用的工具名")
		return false
	if not host.mcp_ready or not _server_ready(host, server):
		if host.mcp_probe_tries >= 30:
			host.mcp_probe_tries = 0
		host.mcp_pending = {"server": server, "tool": tool, "args": args, "timeout": timeout, "image": image_path}
		if server == "pond":
			host._show_bubble("浏览器技能还在连接，这一下马上做…")
		else:
			host._show_bubble("我先接上桌面技能，这一下马上做…")
		_start_bridge(host)
		host._mcp_probe()
		return true
	var sig := server + "/" + tool + "/" + JSON.stringify(args)
	if host.last_tool_sig == sig and host.last_tool_ok:
		# 模型在长任务里很容易把同一个动作再发一遍。已经成功过的动作不再打桥，
		# 直接把“这一步已完成”回喂给它，逼它继续下一步，而不是原地打转。
		host._show_bubble("这步刚成功，不重复")
		_log(host, "tool_repeat_blocked", {"sig": sig})
		EventBus.trigger_ai_request.emit("[系统观察] 你刚刚已经成功执行过这个动作（%s / %s），不要重复。继续任务的下一个步骤；如果所有步骤都做完了，就用 chat 逐项汇报。" % [server, tool])
		return false
	return _mcp_do(host, server, tool, args, image_path, timeout)


static func _mcp_do(host, server: String, tool: String, args: Dictionary, image_path: String, timeout: float) -> bool:
	host.mcp_busy = true
	host.agent_steps += 1
	host.mcp_req_server = server
	host.mcp_req_tool = tool
	host.mcp_req_image = image_path
	host.mcp_req_sig = server + "/" + tool + "/" + JSON.stringify(args)
	host.talk_until = host.t + 45.0
	host._chat_status("牛牛正在操作电脑…")
	host._show_bubble("我去试一下…")
	# 干活姿态：用说话的动画，不再用摸自己的 Rub
	if host.anim and host.anim.has_animation("Talk"):
		host._act_once("Talk", 2.4)
	_log(host, "mcp_call_start", {"server": server, "tool": tool, "args": args, "timeout": timeout})
	var payload := {"server": server, "tool": tool, "args": args, "timeout": timeout}
	var err = host.mcp_http.request(
		host._mcp_url() + "/call",
		["Content-Type: application/json"],
		HTTPClient.METHOD_POST,
		JSON.stringify(payload)
	)
	if err != OK:
		host.mcp_busy = false
		host.mcp_ready = false
		host._chat_status("")
		_log(host, "mcp_call_error", {"server": server, "tool": tool, "error": "request %d" % err})
		host._show_bubble("桌面桥没连上，我先歇一下…")
		EventBus.trigger_ai_request.emit("[系统观察] MCP 请求发不出去（%d）。请检查 MCP 桥或换用普通工具，不要重复这个动作。" % err)
		return false
	return true


static func _on_mcp_done(host, result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	host.mcp_busy = false
	host._chat_status("")
	var raw := body.get_string_from_utf8()
	var data = JSON.parse_string(raw)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or typeof(data) != TYPE_DICTIONARY:
		var why := "桥没回（%d / HTTP %d）" % [result, code]
		_log(host, "mcp_call_error", {"server": host.mcp_req_server, "tool": host.mcp_req_tool, "error": why, "raw": raw.substr(0, 400)})
		host._show_bubble("技能没跑通…")
		EventBus.trigger_ai_request.emit("[系统观察] MCP 调用失败：%s。先别重复，换一种方式或让主人检查连接。" % why)
		return
	var ok := bool(data.get("ok", false))
	var text := str(data.get("text", "")).strip_edges()
	var server := str(data.get("server", host.mcp_req_server))
	var tool := str(data.get("tool", host.mcp_req_tool))
	host.last_tool_sig = host.mcp_req_sig
	host.last_tool_ok = ok
	var rdata = data.get("data", {})
	if typeof(rdata) == TYPE_DICTIONARY:
		if tool in ["browser_open", "browser_search"]:
			var hwnd := int(rdata.get("hwnd", 0))
			if hwnd > 0:
				host.last_browser_hwnd = hwnd
			elif bool(rdata.get("closed", false)):
				host.last_browser_hwnd = 0
		elif tool in ["browser_close", "close_browser"]:
			host.last_browser_hwnd = 0
	if text == "":
		text = "（工具没有返回文字）"
	# 工具原文只进日志，不再贴成聊天气泡；主人要的是结果，不是一屏 raw JSON。
	if host.mcp_req_image != "" and FileAccess.file_exists(host.mcp_req_image):
		host._append_chat("牛牛", "", Color(0.86, 0.94, 0.9), host.mcp_req_image, host.mcp_req_image, "image")
	_log(host, "mcp_call_result", {
		"server": server, "tool": tool, "ok": ok, "ms": int(data.get("ms", 0)),
		"text": text.substr(0, 1200), "error": data.get("error", ""),
	})
	# 关浏览器是确定性动作：桥已经验证窗口是否消失，直接如实回主人，
	# 不让模型再“编一句关掉了”，避免页面还开着却嘴硬说关了。
	if tool in ["browser_close", "close_browser"]:
		host._append_chat("牛牛", text if ok else ("没关掉：" + text), Color(0.86, 0.94, 0.9))
		host.chat_busy = false
		if host.chat_send:
			host.chat_send.disabled = false
		host._save_chat_log()
		return
	var feedback := "[系统观察] 你刚调用了 MCP（%s / %s），结果如下：\n%s\n" % [server, tool, text]
	if ok:
		feedback += "如果已经完成，就用 chat 简短告诉主人结果；如果还需要下一步，再选下一个动作。不要重复同一个已经成功的动作。"
	else:
		feedback += "这次失败或需要接管。先根据错误判断：Pond 需要配对/加载扩展、Windows 需要主人接管、参数不对或超时。不要原样重试，换工具或先让主人处理。"
	EventBus.trigger_ai_request.emit(feedback)


static func _need(host, n: int) -> bool:
	if host.agent_steps >= mini(n, MCP_MAX_STEPS):
		host._show_bubble("这次连续操作有点多，先让我喘口气哞")
		return false
	return true


static func _shot_path(host, prefix: String) -> String:
	var dir := ProjectSettings.globalize_path("user://shots")
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace(" ", "_")
	return dir.path_join(prefix + "_" + stamp + ".png")


## 高层动作：让模型不用记 Windows-MCP 的每个参数
static func desktop(host, args: Dictionary) -> bool:
	if not host.mcp_on or not host.mcp_windows_on:
		host._show_bubble("桌面技能在设置里关掉了")
		return false
	var op := str(args.get("op", "")).strip_edges().to_lower()
	var inner: Dictionary = args.get("args", {}) if args.get("args") is Dictionary else {}
	if op == "":
		op = "snapshot"
	match op:
		"status":
			return _mcp_call(host, "windows", "ControlStatus", inner)
		"snapshot":
			inner["use_vision"] = inner.get("use_vision", false)
			inner["use_ui_tree"] = inner.get("use_ui_tree", true)
			inner["use_annotation"] = inner.get("use_annotation", false)
			return _mcp_call(host, "windows", "Snapshot", inner)
		"screenshot":
			var path := str(args.get("save", args.get("path", args.get("save_path", "")))).strip_edges()
			if path == "":
				path = _shot_path(host, "desktop")
			# Windows-MCP 的 Screenshot 遇到同名文件会直接报错；同一路径再拍一次时先清掉旧图，
			# 否则模型会反复重试同一个截图动作。
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
			inner["save_path"] = path
			if not inner.has("display"):
				inner["display"] = [0]
			return _mcp_call(host, "windows", "Screenshot", inner, 60.0, path)
		"click":
			# 有文字/名称时先让桥在 Snapshot 里找元素；找不到再退回坐标/label。
			# 这样模型不用硬猜 label，也不会因为 UI 树为空就乱点屏幕。
			var find_text := str(args.get("text", inner.get("text", ""))).strip_edges()
			var find_name := str(args.get("name", inner.get("name", ""))).strip_edges()
			if find_text != "" or find_name != "":
				var find_args := {"text": find_text if find_text != "" else find_name}
				if args.has("window"):
					find_args["window"] = str(args.get("window"))
				elif inner.has("window"):
					find_args["window"] = str(inner.get("window"))
				if args.has("role"):
					find_args["role"] = str(args.get("role"))
				return _mcp_call(host, "windows", "FindClick", find_args, 45.0)
			if not inner.has("loc") and not inner.has("label"):
				var x: Variant = args.get("x", null)
				var y: Variant = args.get("y", null)
				if x != null and y != null:
					inner["loc"] = [int(x), int(y)]
				elif args.has("label"):
					inner["label"] = int(args.get("label"))
				else:
					host._show_bubble("要先 snapshot 或给我坐标/元素编号，我才知道点哪")
					return false
			return _mcp_call(host, "windows", "Click", inner)
		"close", "close_window", "close_windows":
			var names: Array = []
			if args.get("names") is Array:
				names = args.get("names")
			elif args.get("name") != null and str(args.get("name")).strip_edges() != "":
				names = [str(args.get("name")).strip_edges()]
			if names.is_empty():
				host._show_bubble("要关哪个窗口？告诉我窗口标题就行")
				return false
			return _mcp_call(host, "windows", "CloseWindow", {"names": names}, 75.0)
		"type":
			var text := str(args.get("text", inner.get("text", "")))
			if text == "":
				host._show_bubble("要输入什么？")
				return false
			inner["text"] = text
			if args.has("x") and args.has("y"):
				inner["loc"] = [int(args.get("x")), int(args.get("y"))]
			elif args.has("label"):
				inner["label"] = int(args.get("label"))
			if args.has("enter"):
				inner["press_enter"] = bool(args.get("enter"))
			return _mcp_call(host, "windows", "Type", inner)
		"key":
			var keys := str(args.get("keys", inner.get("shortcut", ""))).strip_edges()
			if keys == "":
				host._show_bubble("要按哪个快捷键？比如 ctrl+c")
				return false
			return _mcp_call(host, "windows", "Shortcut", {"shortcut": keys})
		"scroll":
			if args.has("x") and args.has("y"):
				inner["loc"] = [int(args.get("x")), int(args.get("y"))]
			inner["type"] = str(args.get("axis", "vertical"))
			inner["direction"] = str(args.get("direction", "down"))
			inner["wheel_times"] = int(args.get("amount", 3))
			return _mcp_call(host, "windows", "Scroll", inner)
		"move":
			if args.has("x") and args.has("y"):
				inner["loc"] = [int(args.get("x")), int(args.get("y"))]
			return _mcp_call(host, "windows", "Move", inner)
		"wait":
			return _mcp_call(host, "windows", "Wait", {"duration": float(args.get("seconds", 1.0))}, 30.0)
		"app":
			var name := str(args.get("name", inner.get("name", ""))).strip_edges()
			if name == "":
				host._show_bubble("要打开哪个软件？")
				return false
			var mode := str(args.get("mode", inner.get("mode", "launch"))).strip_edges().to_lower()
			if mode == "":
				mode = "launch"
			return _mcp_call(host, "windows", "App", {"mode": mode, "name": name}, 45.0)
		"switch", "focus":
			var name2 := str(args.get("name", inner.get("name", ""))).strip_edges()
			if name2 == "":
				host._show_bubble("要切到哪个窗口？")
				return false
			return _mcp_call(host, "windows", "App", {"mode": "switch", "name": name2}, 30.0)
		"scrape":
			var url := str(args.get("url", inner.get("url", ""))).strip_edges()
			if url == "":
				host._show_bubble("要读哪个网址？")
				return false
			inner["url"] = url
			inner["use_sampling"] = false
			return _mcp_call(host, "windows", "Scrape", inner, 60.0)
		"files":
			return _mcp_call(host, "windows", "FileSystem", inner)
		_:
			# 允许直接写 Windows-MCP 工具名，给高级场景
			return _mcp_call(host, "windows", str(args.get("tool", op)), inner)


static func browser(host, args: Dictionary) -> bool:
	if not host.mcp_on:
		host._show_bubble("浏览器技能在设置里关掉了")
		return false
	var op := str(args.get("op", "")).strip_edges().to_lower()
	var inner: Dictionary = args.get("args", {}) if args.get("args") is Dictionary else {}
	if op == "":
		op = "status"
	if not host.mcp_pond_on and op not in ["open", "navigate", "close", "close_page", "close_tab", "close_active"]:
		host._show_bubble("Pond 浏览器技能在设置里关掉了；打开网页仍可用 Chrome 兜底")
		return false
	var session := str(args.get("session", "niuniu"))
	match op:
		"status":
			return _mcp_call(host, "pond", "pond_status", {})
		"tabs":
			inner["action"] = str(args.get("action", "list"))
			return _mcp_call(host, "pond", "pond_tabs", inner)
		"open", "navigate":
			var url := str(args.get("url", inner.get("url", ""))).strip_edges()
			if url == "":
				host._show_bubble("要打开哪个网址？")
				return false
			# 用桥里的原生 Chrome 兜底，不依赖 Pond 扩展是否配对；
			# Pond 已配对时它也能直接操作，失败后同样自动回退。
			var open_args := {"url": url}
			open_args["max_chars"] = int(args.get("max_chars", inner.get("max_chars", 4000)))
			if bool(args.get("close_after", inner.get("close_after", false))):
				open_args["close_after"] = true
			return _mcp_call(host, "native", "browser_open", open_args, 95.0)
		"close", "close_page", "close_tab", "close_active":
			var close_args: Dictionary = inner.duplicate(true)
			for key in ["hwnd", "title_contains", "url_contains"]:
				if args.has(key):
					close_args[key] = args[key]
			if close_args.get("hwnd", 0) == 0 and host.last_browser_hwnd > 0:
				close_args["hwnd"] = host.last_browser_hwnd
			return _mcp_call(host, "native", "browser_close", close_args, 45.0)
		"read":
			inner["action"] = "read"
			inner["format"] = str(args.get("format", "markdown"))
			inner["max_chars"] = int(args.get("max_chars", 4000))
			inner["session"] = session
			return _mcp_call(host, "pond", "pond_act", inner, 45.0)
		"snapshot":
			inner["session"] = session
			inner["viewport_only"] = bool(args.get("viewport_only", false))
			inner["max_elements"] = int(args.get("max_elements", 200))
			return _mcp_call(host, "pond", "pond_snapshot", inner, 45.0)
		"click":
			inner["action"] = "click"
			inner["target"] = str(args.get("target", inner.get("target", "")))
			inner["session"] = session
			if str(inner["target"]) == "":
				host._show_bubble("要点击哪个元素？先 snapshot 拿 @eN 或给选择器")
				return false
			return _mcp_call(host, "pond", "pond_act", inner, 45.0)
		"fill":
			inner["action"] = "fill"
			inner["target"] = str(args.get("target", inner.get("target", "")))
			inner["value"] = str(args.get("value", inner.get("value", "")))
			inner["session"] = session
			if str(inner["target"]) == "":
				host._show_bubble("要先告诉我是哪个输入框")
				return false
			return _mcp_call(host, "pond", "pond_act", inner, 45.0)
		"press":
			inner["action"] = "press"
			inner["key"] = str(args.get("key", inner.get("key", "Enter")))
			inner["session"] = session
			return _mcp_call(host, "pond", "pond_act", inner, 45.0)
		"select":
			inner["action"] = "select"
			inner["target"] = str(args.get("target", inner.get("target", "")))
			inner["value"] = str(args.get("value", inner.get("value", "")))
			inner["session"] = session
			return _mcp_call(host, "pond", "pond_act", inner, 45.0)
		"scroll":
			inner["action"] = "scroll"
			inner["direction"] = str(args.get("direction", "down"))
			inner["session"] = session
			return _mcp_call(host, "pond", "pond_act", inner, 45.0)
		"screenshot":
			var path := str(args.get("save", args.get("save_path", args.get("out_path", "")))).strip_edges()
			if path == "":
				path = _shot_path(host, "browser")
			inner["out_path"] = path
			inner["session"] = session
			inner["full_page"] = bool(args.get("full_page", false))
			return _mcp_call(host, "pond", "pond_screenshot", inner, 60.0, path)
		"handoff":
			return _mcp_call(host, "pond", "pond_handoff", {"message": str(args.get("message", "请完成登录/验证码后点继续")), "session": session}, 180.0)
		"act":
			inner["session"] = session
			return _mcp_call(host, "pond", "pond_act", inner, 60.0)
		_:
			return _mcp_call(host, "pond", str(args.get("tool", op)), inner)


static func web_read(host, args: Dictionary) -> bool:
	if not host.mcp_on or not host.mcp_web_read_on:
		host._show_bubble("网页读取在设置里关掉了")
		return false
	var url := str(args.get("url", "")).strip_edges()
	if url == "":
		host._show_bubble("要读哪个网址？")
		return false
	var max_chars := int(args.get("max_chars", 4000))
	return _mcp_call(host, "native", "web_read", {"url": url, "max_chars": max_chars}, 60.0)


static func mcp_call(host, args: Dictionary) -> bool:
	if not host.mcp_on:
		host._show_bubble("MCP 已关闭")
		return false
	var server := str(args.get("server", "windows")).strip_edges().to_lower()
	if server == "windows" and not host.mcp_windows_on:
		host._show_bubble("Windows-MCP 在设置里关掉了")
		return false
	if server == "pond" and not host.mcp_pond_on:
		host._show_bubble("Pond 在设置里关掉了")
		return false
	if server == "native" and not host.mcp_web_read_on:
		host._show_bubble("网页读取在设置里关掉了")
		return false
	var tool := str(args.get("tool", "")).strip_edges()
	var inner: Dictionary = args.get("args", {}) if args.get("args") is Dictionary else {}
	if tool == "":
		host._show_bubble("要调用哪个 MCP 工具？")
		return false
	return _mcp_call(host, server, tool, inner, float(args.get("timeout", 70.0)))
