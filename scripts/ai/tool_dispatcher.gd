extends RefCounted
## Agent 工具分发器：把模型输出的 JSON 动作变成桌宠真正干的事。
## 只处理白名单动作；任何危险命令一律拒绝，不交给系统执行。

const NiuMcpLogic = preload("res://scripts/ai/mcp_logic.gd")
const NiuAgentLog = preload("res://scripts/core/agent_log.gd")

const ALLOWED := ["chat", "advise", "play_music", "music_control", "open_app", "open_url",
	"write_desktop_note", "create_desktop_folder", "list_desktop", "open_desktop_item",
	"execute_code", "run_python", "desktop", "browser", "web_read", "mcp_call", "sleep"]

const ACTION_ALIASES := {
	"打开网页": "open_url", "open_web": "web_read", "read_web": "web_read",
	"读网页": "web_read", "网页": "web_read", "浏览": "browser", "browse": "browser",
	"浏览器": "browser", "桌面": "desktop", "computer": "desktop", "screen": "desktop",
	"command": "execute_code", "python": "execute_code", "code": "execute_code",
}

const APP_MAP := {
	"notepad": "notepad.exe", "记事本": "notepad.exe", "记事": "notepad.exe",
	"calc": "calc.exe", "计算器": "calc.exe",
	"mspaint": "mspaint.exe", "画图": "mspaint.exe", "paint": "mspaint.exe",
	"explorer": "explorer.exe", "资源管理器": "explorer.exe", "文件管理器": "explorer.exe",
	"word": "winword.exe", "excel": "excel.exe", "powerpoint": "powerpnt.exe",
	"wps": "wps.exe", "code": "code.exe", "vscode": "code.exe",
	"edge": "msedge.exe", "chrome": "chrome.exe", "firefox": "firefox.exe",
}

## 这些程序通常不在 PATH 里；只写 chrome.exe 会启动失败。
const APP_PATHS := {
	"notepad.exe": ["C:/Windows/System32/notepad.exe"],
	"calc.exe": ["C:/Windows/System32/calc.exe"],
	"mspaint.exe": ["C:/Windows/System32/mspaint.exe"],
	"chrome.exe": [
		"C:/Program Files/Google/Chrome/Application/chrome.exe",
		"C:/Program Files (x86)/Google/Chrome/Application/chrome.exe",
	],
	"msedge.exe": [
		"C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
		"C:/Program Files/Microsoft/Edge/Application/msedge.exe",
	],
	"code.exe": [
		"C:/Users/ymq/AppData/Local/Programs/Microsoft VS Code/Code.exe",
	],
}

const DANGER := ["cmd", "powershell", "pwsh", "wscript", "cscript", "mshta", "regedit",
	"format", "shutdown", "taskkill", "del", "erase", "rd", "rmdir", "diskpart", "bcdedit"]


## 从模型回复里抽出动作 JSON；抽不出来返回空字典，交回普通聊天兜底
static func parse_action(raw: String) -> Dictionary:
	var t = raw.strip_edges()
	# 有些模型会在 JSON 后面带 DSML / 工具调用收尾标记，先清掉，避免污染解析。
	for junk in ["</｜｜ parameter>", "<｜tool▁calls▁end｜>", "<｜tool▁calls▁begin｜>", "<｜end▁of▁sentence｜>"]:
		t = t.replace(junk, "")
	t = t.replace("```json", "").replace("```JSON", "").replace("```", "").strip_edges()
	var i = t.find("{")
	var j = t.rfind("}")
	if i >= 0 and j > i:
		t = t.substr(i, j - i + 1)
	var parsed = JSON.parse_string(t)
	if parsed is Dictionary:
		var action = str(parsed.get("action", parsed.get("tool", ""))).strip_edges()
		action = str(ACTION_ALIASES.get(action, action))
		# 模型经常直接给 {"op":"close","name":"窗口"}，没有 action 外壳；
		# 这时按 op/字段推断成 desktop 或 browser，而不是把 name 当动作名。
		if action == "" or not ALLOWED.has(action):
			var inferred := _infer_action(parsed)
			if inferred != "":
				action = inferred
		if ALLOWED.has(action):
			if not parsed.has("args") and parsed.has("arguments"):
				parsed["args"] = parsed["arguments"]
			if typeof(parsed.get("args", null)) != TYPE_DICTIONARY:
				# 裸动作：把除 action/tool 外的字段都当参数。
				var bare_args: Dictionary = parsed.duplicate()
				bare_args.erase("action")
				bare_args.erase("tool")
				parsed["args"] = bare_args
			elif not parsed.has("args"):
				var inner_args: Dictionary = parsed.duplicate()
				inner_args.erase("action")
				inner_args.erase("tool")
				parsed["args"] = inner_args
			parsed["action"] = action
			return parsed
	return {}


static func _infer_action(parsed: Dictionary) -> String:
	var op := str(parsed.get("op", "")).strip_edges().to_lower()
	var has_url := parsed.has("url") or parsed.has("href")
	if has_url and op in ["open", "navigate", "read", "tabs", "snapshot", "click", "fill", "press", "scroll", "screenshot", "handoff", "act", "status"]:
		return "browser" if op in ["open", "navigate"] else "web_read"
	if op in ["close", "close_window", "close_windows", "click", "type", "key", "scroll", "move",
			"wait", "app", "switch", "focus", "snapshot", "screenshot", "scrape", "files"]:
		return "desktop"
	if parsed.has("query") and not has_url:
		return "browser"
	if parsed.has("code"):
		return "execute_code"
	if parsed.has("song"):
		return "play_music"
	return ""


static func _guess_save_path(text: String) -> String:
	for ext in [".png", ".jpg", ".jpeg", ".webp"]:
		var i = text.find(ext)
		if i > 2:
			var j = i
			while j > 0:
				var ch = text.substr(j - 1, 1)
				if ch == " " or ch == "，" or ch == "。" or ch == "\n" or ch == "\t" or ch == "（" or ch == "）":
					break
				j -= 1
			var cand = text.substr(j, i - j + ext.length()).strip_edges()
			if cand.length() > 3 and (cand.contains(":/") or cand.contains(":\\")):
				return cand.replace("\\", "/")
	return ""


static func _on_ai_tool_call(host, action: String, args: Dictionary) -> void:
	dispatch(host, {"action": action, "args": args})


static func dispatch(host, act: Dictionary) -> void:
	var action = str(act.get("action", "")).strip_edges()
	var args = act.get("args", {})
	if not (args is Dictionary):
		args = {}
	print("[Agent] 接收指令: ", action, " 参数: ", args)
	NiuAgentLog.tool(host, action, args)
	match action:
		"chat":
			_chat(host, str(args.get("reply", "哞？")))
		"advise":
			var advice = str(args.get("reply", args.get("advice", args.get("text", "")))).strip_edges()
			if advice == "":
				advice = "看到你复制了一段内容，需要我帮忙就叫我。"
			_chat(host, advice)
		"play_music":
			var song = str(args.get("song", "")).strip_edges()
			if song == "":
				host._show_bubble("想听哪首？说个歌名。")
				return
			host._show_bubble("好嘞，这就放《" + song + "》")
			host._append_chat("牛牛", "♪ 好嘞，这就放《" + song + "》", Color(0.86, 0.94, 0.9))
			host._open_music_panel()
			if host.music_search:
				host.music_search.text = song
			host._play_by_title(song)
		"music_control":
			_music_control(host, str(args.get("op", "")).strip_edges())
		"open_app":
			var name = str(args.get("name", "")).strip_edges()
			if _open_app(host, name):
				host._show_bubble("帮你打开了 " + name)
				host._append_chat("牛牛", "帮你打开了 " + name, Color(0.86, 0.94, 0.9))
			else:
				host._show_bubble("这个程序不在白名单里，我不能乱开。")
		"open_url":
			_open_url(host, str(args.get("url", "")).strip_edges())
		"write_desktop_note":
			var note_name = str(args.get("filename", "牛牛想对你说.txt")).strip_edges()
			var note_content = str(args.get("content", args.get("text", ""))).strip_edges()
			if _write_desktop_note(host, note_name, note_content):
				pass
		"create_desktop_folder":
			_create_desktop_folder(host, str(args.get("name", "")).strip_edges())
		"list_desktop":
			_list_desktop(host)
		"open_desktop_item":
			_open_desktop_item(host, str(args.get("name", "")).strip_edges())
		"execute_code":
			_execute_code(host, str(args.get("code", "")).strip_edges())
		"run_python":
			var script_name = str(args.get("script", "")).strip_edges()
			if _run_python_script(host, script_name):
				host._show_bubble("正在执行系统级操作...")
			pass
		"desktop":
			if str(args.get("op", "")) == "screenshot" and not args.has("path") and not args.has("save") and not args.has("save_path"):
				var guessed = _guess_save_path(str(host.last_user_say))
				if guessed != "":
					args["path"] = guessed
			NiuMcpLogic.desktop(host, args)
		"browser":
			NiuMcpLogic.browser(host, args)
		"web_read":
			NiuMcpLogic.web_read(host, args)
		"mcp_call":
			NiuMcpLogic.mcp_call(host, args)
		"sleep":
			host._show_bubble("Zzz...")
			host._go_sleep()
		_:
			host._show_bubble("指令 [" + action + "] 我还没学会呢。")


static func _chat(host, text: String) -> void:
	var t = text.strip_edges()
	var aff_node = host.get_node_or_null("Affection")
	if aff_node != null and aff_node.has_method("apply_ai_state"):
		t = str(aff_node.apply_ai_state(t))
	if t == "":
		t = "哞？"
	host.msgs.append({"role": "assistant", "content": t})
	host.last_niuniu_say = t
	host._append_chat("牛牛", t, Color(0.86, 0.94, 0.9))
	var said_song = host._extract_song(t)
	if said_song != "":
		host.pending_song = said_song
		host.pending_artist = ""
		for who in host.music.SINGERS:
			if t.contains(who):
				host.pending_artist = who
				break
	host._save_chat_log()
	host._show_bubble(t.substr(0, 24))
	host._play_once("Happy")
	host._maybe_chat_sticker()


static func _execute_code(host, code: String) -> bool:
	if code.strip_edges() == "":
		host._show_bubble("给我一段代码，我才能跑")
		return false
	if host.agent_steps >= 10:
		host._show_bubble("这次连续操作有点多，先让我喘口气哞")
		return false
	host.agent_steps += 1
	var dir = ProjectSettings.globalize_path("user://agent_tmp")
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp = Time.get_datetime_string_from_system().replace(":", "-")
	var py_path = dir.path_join("code_" + stamp + ".py")
	var wrap_path = dir.path_join("runner_" + stamp + ".py")
	var out_path = dir.path_join("out_" + stamp + ".txt")
	var f = FileAccess.open(py_path, FileAccess.WRITE)
	if f == null:
		host._show_bubble("临时脚本写不进去")
		return false
	f.store_string(code)
	f.close()
	# 子进程输出写 UTF-8 文件再回读，绕开 Windows 控制台 GBK 把爱心显示成乱码
	var runner = "import subprocess, sys, os\n" \
		+ "env = os.environ.copy()\n" \
		+ "env['PYTHONIOENCODING'] = 'utf-8'\n" \
		+ "env['PYTHONUTF8'] = '1'\n" \
		+ "out_path = sys.argv[2]\n" \
		+ "def write_out(t):\n" \
		+ "    with open(out_path, 'w', encoding='utf-8') as fp:\n" \
		+ "        fp.write(t)\n" \
		+ "try:\n" \
		+ "    p = subprocess.run([sys.executable, sys.argv[1]], capture_output=True, text=True, timeout=8, encoding='utf-8', errors='replace', env=env)\n" \
		+ "    text = ''\n" \
		+ "    if p.stdout.strip(): text += p.stdout.strip()\n" \
		+ "    if p.stderr.strip(): text += ('\\nSTDERR:\\n' if text else 'STDERR:\\n') + p.stderr.strip()\n" \
		+ "    write_out(text)\n" \
		+ "    sys.exit(p.returncode)\n" \
		+ "except subprocess.TimeoutExpired:\n" \
		+ "    write_out('TIMEOUT: 代码超过 8 秒，已终止')\n" \
		+ "    sys.exit(124)\n" \
		+ "except Exception as e:\n" \
		+ "    write_out('RUNNER ERROR: ' + repr(e))\n" \
		+ "    sys.exit(1)\n"
	var w = FileAccess.open(wrap_path, FileAccess.WRITE)
	if w == null:
		host._show_bubble("临时运行器写不进去")
		return false
	w.store_string(runner)
	w.close()
	host._show_bubble("代码写好了，跑一下…")
	var output: Array = []
	var exit_code = OS.execute("python", [wrap_path, py_path, out_path], output, true)
	var result = ""
	if FileAccess.file_exists(out_path):
		result = FileAccess.get_file_as_string(out_path).strip_edges()
	if result == "":
		for line in output:
			result += str(line) + "\n"
		result = result.strip_edges()
	if result == "":
		result = "（没有 stdout/stderr 输出）"
	if result.length() > 2000:
		result = result.substr(0, 2000) + "\n…（输出太长已截断）"
	print("[Agent] 现场代码执行 exit=", exit_code, " 输出=", result.substr(0, 300))
	host._show_bubble("跑完了，exit=" + str(exit_code))
	if result != "（没有 stdout/stderr 输出）":
		var shown = result.substr(0, 600)
		if result.length() > 600:
			shown += "\n…（只显示前 600 字）"
		host._append_chat("牛牛", "【代码输出】\n" + shown, Color(0.86, 0.94, 0.9))
	DirAccess.remove_absolute(py_path)
	DirAccess.remove_absolute(wrap_path)
	DirAccess.remove_absolute(out_path)
	var feedback = "[系统观察] 你上一步现场写的 Python 已结束，exit_code=" + str(exit_code) + "，输出如下：\n" + result \
		+ "\n请根据结果继续：成功就用 chat 回复主人并给出结论；失败就修正代码再执行，不要重复无关动作。"
	EventBus.trigger_ai_request.emit(feedback)
	return true


static func _music_control(host, op: String) -> void:
	if host.music == null:
		host._show_bubble("播放器还没准备好")
		return
	match op:
		"next":
			host.music.next()
			host._show_bubble("换下一首")
		"prev":
			host.music.prev()
			host._show_bubble("回上一首")
		"pause":
			if not host.music.player.stream_paused:
				host.music.toggle_pause()
			host._show_bubble("先暂停一下")
		"resume":
			if host.music.player.stream_paused:
				host.music.toggle_pause()
			host._show_bubble("继续放")
		"stop":
			host.music.stop()
			host._show_bubble("安静了")
		_:
			host._show_bubble("音乐要 next / prev / pause / resume / stop 哪一种？")


static func _open_url(host, url: String) -> void:
	var u = url.strip_edges()
	if u == "":
		host._show_bubble("要打开哪个网址？")
		return
	if not (u.begins_with("http://") or u.begins_with("https://")):
		u = "https://" + u
	if u.contains(" ") or u.contains("\n") or u.contains("\r"):
		host._show_bubble("网址里有空格，我不乱开")
		return
	var err = OS.shell_open(u)
	if err == OK:
		host._show_bubble("浏览器打开啦")
		host._append_chat("牛牛", "帮你打开了：" + u, Color(0.86, 0.94, 0.9))
	else:
		host._show_bubble("网址打不开，错误码 " + str(err))


static func _desktop_dir() -> String:
	var dir = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	if dir == "" or not DirAccess.dir_exists_absolute(dir):
		return ""
	return dir


static func _safe_desktop_name(raw: String, fallback: String) -> String:
	var base = raw.get_file().strip_edges()
	for ch in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|", "\n", "\r", "\t"]:
		base = base.replace(ch, "_")
	base = base.replace("..", "_").strip_edges().trim_prefix(".")
	if base == "":
		base = fallback
	if base.length() > 70:
		base = base.substr(0, 70)
	return base


static func _create_desktop_folder(host, raw_name: String) -> bool:
	var dir = _desktop_dir()
	if dir == "":
		host._show_bubble("找不到桌面目录")
		return false
	var base = _safe_desktop_name(raw_name, "新建文件夹")
	var path = dir.path_join(base)
	var n := 2
	while DirAccess.dir_exists_absolute(path) and n < 100:
		path = dir.path_join(base + " (" + str(n) + ")")
		n += 1
	var err = DirAccess.make_dir_absolute(path)
	if err != OK:
		host._show_bubble("文件夹建不了，错误码 " + str(err))
		return false
	print("[Agent] 桌面文件夹已创建 ", path)
	host._show_bubble("文件夹建好了")
	host._append_chat("牛牛", "桌面新建了文件夹：" + path.get_file(), Color(0.86, 0.94, 0.9))
	return true


static func _list_desktop(host) -> void:
	var dir = _desktop_dir()
	if dir == "":
		host._show_bubble("找不到桌面目录")
		return
	var d = DirAccess.open(dir)
	if d == null:
		host._show_bubble("桌面目录读不了")
		return
	var names: Array = []
	d.list_dir_begin()
	var f = d.get_next()
	while f != "":
		if f != "." and f != "..":
			names.append(f)
		f = d.get_next()
	d.list_dir_end()
	names.sort()
	var msg = "桌面有 " + str(names.size()) + " 项"
	if names.size() > 0:
		var shown = names.slice(0, mini(12, names.size()))
		msg += "：" + "、".join(shown)
		if names.size() > shown.size():
			msg += " 等"
	host._show_bubble("桌面有 " + str(names.size()) + " 项")
	host._append_chat("牛牛", msg, Color(0.86, 0.94, 0.9))


static func _open_desktop_item(host, raw_name: String) -> bool:
	var dir = _desktop_dir()
	if dir == "":
		host._show_bubble("找不到桌面目录")
		return false
	var base = raw_name.get_file().strip_edges()
	if base == "" or base.contains(".."):
		host._show_bubble("要打开桌面上的哪个文件或文件夹？")
		return false
	var path = dir.path_join(base)
	if not FileAccess.file_exists(path) and not DirAccess.dir_exists_absolute(path):
		host._show_bubble("桌面上没有：" + base)
		return false
	var err = OS.shell_open(path)
	if err != OK:
		host._show_bubble("打开失败，错误码 " + str(err))
		return false
	print("[Agent] 打开桌面项 ", path)
	host._show_bubble("打开啦")
	host._append_chat("牛牛", "帮你打开了：" + base, Color(0.86, 0.94, 0.9))
	return true


static func _write_desktop_note(host, filename: String, content: String) -> bool:
	var dir = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	if dir == "" or not DirAccess.dir_exists_absolute(dir):
		host._show_bubble("找不到桌面目录，写不了文件")
		return false
	var base = filename.get_file().strip_edges()
	for ch in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|", "\n", "\r", "\t"]:
		base = base.replace(ch, "_")
	base = base.replace("..", "_").strip_edges()
	if base == "":
		base = "牛牛想对你说.txt"
	base = base.trim_prefix(".")
	if base.length() > 70:
		base = base.substr(0, 70)
	var ext = base.get_extension().to_lower()
	if ext == "":
		base += ".txt"
	elif ext != "txt" and ext != "md":
		base = base.substr(0, base.length() - ext.length() - 1) + ".txt"
	var body = content.strip_edges()
	if body == "":
		body = "哞，今天也要好好休息。"
	if body.length() > 4000:
		body = body.substr(0, 4000)
	var stem = base.get_basename()
	var suffix = base.get_extension()
	var path = dir.path_join(base)
	var n := 2
	while FileAccess.file_exists(path) and n < 100:
		path = dir.path_join(stem + " (" + str(n) + ")." + suffix)
		n += 1
	var f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		host._show_bubble("桌面文件写不进去：错误码 " + str(FileAccess.get_open_error()))
		return false
	f.store_string(body)
	f.close()
	print("[Agent] 桌面文档已写入 ", path, " 字数=", body.length())
	host._show_bubble("写好了，放桌面了")
	# 多步任务里写文件只是其中一步，必须把结果回喂给模型继续；
	# 单步“写个便签”则直接给主人结果，不触发多余的循环。
	if host.agent_steps > 0:
		host._append_chat("牛牛", "写好了，文件在桌面：" + path.get_file(), Color(0.86, 0.94, 0.9))
		EventBus.trigger_ai_request.emit("[系统观察] 本地工具 write_desktop_note 已执行：文件已写入 " + path + "。如果任务还有截图、关闭浏览器或检查文件等步骤，继续选下一个动作；全部做完再用 chat 逐项汇报，不要现在就说全部完成。")
	else:
		host._append_chat("牛牛", "写好了，文件在桌面：" + path.get_file(), Color(0.86, 0.94, 0.9))
	return true


static func _open_app(host, name: String) -> bool:
	var key = name.strip_edges().to_lower()
	if key == "":
		return false
	for bad in DANGER:
		if key.contains(bad):
			return false
	if key.ends_with(".exe"):
		key = key.substr(0, key.length() - 4)
	if not APP_MAP.has(key):
		return false
	var exe: String = APP_MAP[key]
	var launch := exe
	var known: Array = APP_PATHS.get(exe, [])
	for candidate in known:
		if FileAccess.file_exists(str(candidate)):
			launch = str(candidate)
			break
	var pid = OS.create_process(launch, [])
	if pid <= 0:
		# PATH 里没有 chrome.exe 时，交给 ShellExecute 按 App Paths 注册表解析。
		var shell_err = OS.shell_open(exe)
		if shell_err == OK:
			print("[Agent] 打开 ", exe, "（shell_open）")
			host._show_bubble("打开了 " + name)
			return true
		host._show_bubble("启动失败：" + exe)
		return false
	print("[Agent] 打开 ", launch, " pid=", pid)
	host._show_bubble("打开了 " + name)
	# “打开记事本写一段代码”不是只打开就结束：必须把下一步输入交回模型，
	# 否则模型会只回一句“帮你打开了 notepad”然后停住。
	var say := str(host.last_user_say)
	var wants_write := false
	for k in ["写", "输入", "填", "代码", "文字", "打一段", "敲"]:
		if say.contains(k):
			wants_write = true
			break
	if wants_write or host.agent_steps > 0:
		host._append_chat("牛牛", "打开了，我接着把内容输进去。", Color(0.86, 0.94, 0.9))
		EventBus.trigger_ai_request.emit("[系统观察] 已执行 open_app，应用 " + name + " 已启动。主人原话是：" + say + "。如果还要输入/写代码/填内容，继续选 Input/Type/desktop 动作完成，别只打开就汇报。")
	return true


static func _run_python_script(host, script_name: String) -> bool:
	# 只允许 res://tools/ 下的单个 .py 文件，禁止路径穿越和绝对路径
	if script_name == "" or not script_name.ends_with(".py"):
		host._show_bubble("脚本名必须是一个 .py 文件")
		return false
	if script_name.contains("/") or script_name.contains("\\") or script_name.contains(".."):
		host._show_bubble("只允许 tools 目录里的脚本名，不能带路径")
		return false
	if not script_name.is_valid_filename():
		host._show_bubble("脚本名里有非法字符")
		return false
	var py_path = ProjectSettings.globalize_path("res://tools/" + script_name)
	if not FileAccess.file_exists(py_path):
		host._show_bubble("找不到 Python 脚本：" + script_name)
		return false
	var pid = OS.create_process("python", [py_path])
	if pid <= 0:
		host._show_bubble("Python 启动失败，检查 PATH")
		return false
	print("[Agent] 运行 Python ", py_path, " pid=", pid)
	return true
