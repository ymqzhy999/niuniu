extends Node
## 环境监控：每隔几秒看一眼剪贴板，发现主人复制了长文本就让 AI 主动给建议。
## 只在文本变化、长度 30~2000、且冷却结束时触发，避免刷爆 API 额度。

const NiuAgentLog = preload("res://scripts/core/agent_log.gd")

const SCAN_INTERVAL := 3.0
const COOLDOWN := 30.0
const MIN_LEN := 30
const MAX_LEN := 2000

var timer: Timer
var last_clip := ""
var api_cooldown := 0.0
var enabled := true

# ── 日记：手机端只手动触发，不再空闲自动补一篇 ──
var diary_timer: Timer
var diary_http: HTTPRequest
var diary_busy := false
var diary_retry_cd := 0.0


func _ready() -> void:
	timer = Timer.new()
	timer.name = "ClipTimer"
	timer.wait_time = SCAN_INTERVAL
	timer.autostart = true
	timer.timeout.connect(_on_tick)
	add_child(timer)
	# 启动时先把当前剪贴板记下来，别一开机就把旧内容发出去
	last_clip = DisplayServer.clipboard_get()

	diary_timer = Timer.new()
	diary_timer.name = "DiaryTimer"
	diary_timer.wait_time = 300.0
	# 手机版日记改为「手动写一篇」；自动计时器启动会在 5 分钟后生成流水账。
	diary_timer.autostart = false
	diary_timer.timeout.connect(_on_diary_tick)
	add_child(diary_timer)
	diary_http = HTTPRequest.new()
	diary_http.name = "DiaryHTTP"
	diary_http.timeout = 90.0
	diary_http.request_completed.connect(_on_diary_done)
	add_child(diary_http)


func _process(delta: float) -> void:
	if api_cooldown > 0.0:
		api_cooldown = maxf(0.0, api_cooldown - delta)
	if diary_retry_cd > 0.0:
		diary_retry_cd = maxf(0.0, diary_retry_cd - delta)


func _on_tick() -> void:
	if not enabled or api_cooldown > 0.0:
		return
	var clip := DisplayServer.clipboard_get()
	if clip == last_clip:
		return
	last_clip = clip
	var text := clip.strip_edges()
	if text.length() < MIN_LEN or text.length() > MAX_LEN:
		return
	# 我们自己弹出去的气泡/提示也复制过的话，不重复分析
	if text.begins_with("[系统干预]") or text.begins_with("【系统干预】"):
		return
	# 含密钥/密码/令牌的文本绝不外发
	var low := text.to_lower()
	for bad in ["password", "密码", "secret", "api_key", "apikey", "sk-", "token", "private key", "access_key"]:
		if low.contains(bad):
			return
	api_cooldown = COOLDOWN
	print("[主动] 剪贴板变化 ", text.length(), " 字，请求 AI 建议")
	NiuAgentLog.proactive(null, "clipboard_change", {"chars": text.length(), "preview": text.substr(0, 80)})
	EventBus.trigger_ai_request.emit(
		"[系统干预] 主人刚刚复制了这段文本，请判断他在做什么；如果需要帮忙，用 advise 动作给一条很短、具体的建议，不要复述原文：\n" + text
	)


# ── 日记 ───────────────────────────────────────────────
## 手机端「让牛牛写一篇」会直接调这个入口；force 绕过 4 小时冷却。
func request_diary_now() -> void:
	diary_retry_cd = 0.0
	_on_diary_tick(true)


func _on_diary_tick(force := false) -> void:
	if diary_busy or diary_retry_cd > 0.0:
		return
	var now := Time.get_unix_time_from_system()
	var last := _last_diary_ts()
	if not force and last > 0.0 and now - last < 4.0 * 3600.0:
		return
	var host = get_parent()
	var key := str(host.api_key).strip_edges()
	if key == "":
		NiuAgentLog.proactive(host, "diary_no_deepseek_key", {})
		return
	diary_busy = true
	var dt := Time.get_datetime_dict_from_system()
	var date_s := "%04d-%02d-%02d %02d:%02d" % [dt.year, dt.month, dt.day, dt.hour, dt.minute]
	var recent := _recent_chat_text(host)
	var prev := _last_diary_text()
	var sys: String = host.SYS_PROMPT + "\n\n【写日记的硬规则】\n现在不是聊天，也不是调用工具，而是在写牛牛自己的日记。\n1. 先核对事实：只写你真正知道的——当前时间、最近对话、你在屏幕里被打开/待机/写日记。没发生的事不要编。\n2. 不要写“今天吃了什么、今天很安静”这种流水账。只挑今天真正让你在意的一个瞬间，或一句没说出口的心里话；没有值得写的就写短一点，不要硬凑。\n3. 按因果写：发生了什么 → 你怎么想 → 你打算怎么做。不要只堆情绪，不要东扯西扯。\n4. 你没有真实身体：禁止写尾巴、鼠标垫、窗外、风、气味、喝水、摸到主人、爪子、鼻子这类现实动作；你的动作只能发生在屏幕里。\n5. 跟上一篇保持连贯，但不要重复句子。\n6. 120~260 字，第一人称，不要标题、不要列表、不要写“作为AI”。\n写之前先想清楚“这篇要说明什么”，再落笔。"
	var user := "现在时间：%s。\n最近和主人的对话：\n%s\n\n上一篇日记（保持连贯，不要复述）：\n%s\n\n请只写今天最想留下的一件小事或一句心里话，不要面面俱到。" % [date_s, recent if recent != "" else "（今天还没怎么聊，主人可能在忙。）", prev if prev != "" else "（这是第一篇，没有上一篇。）"]
	var body := {
		"model": "deepseek-flash",
		"messages": [{"role": "system", "content": sys}, {"role": "user", "content": user}],
		"thinking": {"type": "enabled"},
		"reasoning_effort": "high",
		"max_tokens": 2500,
	}
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + key])
	var err := diary_http.request("https://api.deepseek.com/chat/completions", headers, HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		diary_busy = false
		diary_retry_cd = 600.0
		NiuAgentLog.proactive(host, "diary_request_fail", {"err": err})
		return
	NiuAgentLog.proactive(host, "diary_request", {"provider": "deepseek", "model": "deepseek-flash", "thinking": true, "date": date_s, "chars": recent.length()})


func _on_diary_done(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	diary_busy = false
	if code != 200:
		diary_retry_cd = 600.0
		NiuAgentLog.proactive(null, "diary_fail", {"code": code, "body": body.get_string_from_utf8().substr(0, 160)})
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if not (data is Dictionary):
		diary_retry_cd = 600.0
		return
	var choices = data.get("choices", [])
	if not (choices is Array) or choices.is_empty():
		diary_retry_cd = 600.0
		return
	var msg = choices[0].get("message", {})
	var text := str(msg.get("content", "")).strip_edges()
	var reason := str(msg.get("reasoning_content", ""))
	if text.length() < 20:
		diary_retry_cd = 600.0
		NiuAgentLog.proactive(null, "diary_empty", {"reasoning_chars": reason.length()})
		return
	if _diary_has_fake_body(text):
		diary_retry_cd = 600.0
		NiuAgentLog.proactive(null, "diary_reject_fake_body", {"text": text.substr(0, 120)})
		return
	_write_diary(get_parent(), text)


func _diary_has_fake_body(text: String) -> bool:
	for w in ["尾巴", "鼠标垫", "窗外", "风吹", "风从", "气味", "喝口水", "喝水", "摸到", "爪子", "鼻子", "跳下桌", "跑到桌"]:
		if text.contains(w):
			return true
	return false


func _write_diary(host, text: String) -> void:
	var dt := Time.get_datetime_dict_from_system()
	var day := "%04d-%02d-%02d" % [dt.year, dt.month, dt.day]
	var clock := "%02d:%02d" % [dt.hour, dt.minute]
	var root := ProjectSettings.globalize_path("user://data/diary")
	DirAccess.make_dir_recursive_absolute(root)
	var rec := {"ts": Time.get_unix_time_from_system(), "date": day, "time": clock, "text": text}
	var jf := FileAccess.open(root + "/diary.jsonl", FileAccess.READ_WRITE)
	if jf == null:
		jf = FileAccess.open(root + "/diary.jsonl", FileAccess.WRITE)
	if jf != null:
		jf.seek_end()
		jf.store_line(JSON.stringify(rec))
		jf.close()
	var mf := FileAccess.open(root + "/" + day + ".md", FileAccess.READ_WRITE)
	if mf == null:
		mf = FileAccess.open(root + "/" + day + ".md", FileAccess.WRITE)
	if mf != null:
		mf.seek_end()
		if mf.get_length() == 0:
			mf.store_line("# 牛牛的日记 · " + day)
			mf.store_line("")
		mf.store_line("## " + clock)
		mf.store_line("")
		mf.store_line(text)
		mf.store_line("")
		mf.close()
	if host.mobile_mode:
		host._append_chat("牛牛", "📔 日记写好啦，去「日记」页看全文。", Color(0.88, 0.92, 0.97), "", "", "diary")
	else:
		host._append_chat("牛牛", "📔 牛牛的日记 · %s %s\n%s" % [day, clock, text], Color(0.88, 0.92, 0.97), "", "", "diary")
	host._show_bubble("日记写好啦，去聊天里翻翻～")
	NiuAgentLog.proactive(host, "diary_written", {"date": day, "clock": clock, "chars": text.length()})


func _last_diary_ts() -> float:
	var path := ProjectSettings.globalize_path("user://data/diary/diary.jsonl")
	if not FileAccess.file_exists(path):
		return 0.0
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0.0
	var last := 0.0
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "":
			continue
		var d = JSON.parse_string(line)
		if d is Dictionary:
			last = maxf(last, float(d.get("ts", 0.0)))
	f.close()
	return last


func _last_diary_text() -> String:
	var path := ProjectSettings.globalize_path("user://data/diary/diary.jsonl")
	if not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var last := ""
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "":
			continue
		var d = JSON.parse_string(line)
		if d is Dictionary:
			var t := str(d.get("text", "")).strip_edges()
			if t != "":
				last = t
	f.close()
	return last


func _recent_chat_text(host) -> String:
	var out := PackedStringArray()
	var arr: Array = host.msgs if host.msgs is Array else []
	if arr.is_empty():
		return _disk_recent_chat(host)
	var start := maxi(0, arr.size() - 14)
	for i in range(start, arr.size()):
		var m = arr[i]
		if not (m is Dictionary):
			continue
		var role := str(m.get("role", "assistant"))
		var who := "主人" if role == "user" else "牛牛"
		# API 上下文里的消息用 content；历史记录里的消息用 text。两边都要读，
		# 否则手机端日记会把“刚聊过天”误判成聊天框是空的。
		var t := str(m.get("text", "")).strip_edges()
		if t == "":
			var c = m.get("content", "")
			if c is String:
				t = str(c).strip_edges()
			elif c is Array:
				for part in c:
					if part is Dictionary and str(part.get("type", "")) == "text":
						t += str(part.get("text", ""))
		if t.length() > 90:
			t = t.substr(0, 90) + "…"
		if t != "":
			out.append(who + "：" + t)
	if out.is_empty():
		return _disk_recent_chat(host)
	return "\n".join(out)


func _disk_recent_chat(host) -> String:
	var items: Array = []
	# 优先读统一的 work_log；旧 chat_log 里有一些早期模式留下的长推理，容易把日记带歪。
	var paths := [str(host.WORK_JSONL)] if FileAccess.file_exists(str(host.WORK_JSONL)) else [str(host.CHAT_JSONL)]
	for p in paths:
		if not FileAccess.file_exists(p):
			continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		while not f.eof_reached():
			var line := f.get_line().strip_edges()
			if line == "":
				continue
			var d = JSON.parse_string(line)
			if not (d is Dictionary):
				continue
			if str(d.get("kind", "")) == "diary":
				continue
			var t := str(d.get("text", "")).strip_edges()
			if t == "":
				continue
			# 过滤旧模式泄漏出来的整段内心推理，只保留像正常对话的内容。
			if str(d.get("role", "assistant")) == "assistant" and t.length() > 180:
				continue
			items.append({"ts": float(d.get("ts", 0.0)), "role": str(d.get("role", "assistant")), "text": t})
		f.close()
	items.sort_custom(func(a, b): return float(a["ts"]) < float(b["ts"]))
	var tail: Array = items.slice(maxi(0, items.size() - 14))
	var out := PackedStringArray()
	for m in tail:
		var who := "主人" if str(m["role"]) == "user" else "牛牛"
		var t: String = str(m["text"])
		if t.length() > 90:
			t = t.substr(0, 90) + "…"
		out.append(who + "：" + t)
	return "\n".join(out)

