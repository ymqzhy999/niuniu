extends RefCounted
## 牛牛 Agent 日志：所有模型调用、工具调用、主动行为统一写 JSONL。
## 文件：user://logs/agent.log（Windows 下在 app_userdata/新建游戏项目/logs/agent.log）
## 只记录本地，不上传；Key/token 等字段写入前会打码。

const LOG_PATH := "user://logs/agent.log"
const LOG_DIR := "user://logs"
const MAX_BYTES := 5 * 1024 * 1024
const MAX_STRING := 2400
const SENSITIVE := ["key", "token", "password", "authorization", "secret", "cookie"]

# 响应日志里补上同 kind 最近一次请求的模型名，避免出现「响应 HTTP 200 · ?」。
static var _last_request_model: Dictionary = {}


static func _redact(v, depth := 0):
	if depth > 4:
		return "…"
	if v is Dictionary:
		var out := {}
		for k in v.keys():
			var key := str(k).to_lower()
			var hide := false
			for s in SENSITIVE:
				if key.contains(s):
					hide = true
					break
			if hide:
				out[str(k)] = "***"
			else:
				out[str(k)] = _redact(v[k], depth + 1)
		return out
	if v is Array:
		var arr := []
		for i in mini(v.size(), 40):
			arr.append(_redact(v[i], depth + 1))
		return arr
	if v is String:
		var s: String = v
		if s.length() > MAX_STRING:
			return s.substr(0, MAX_STRING) + "…（截断）"
		return s
	return v


static func _message_preview(msgs: Array) -> Array:
	var out := []
	for i in mini(msgs.size(), 18):
		var m = msgs[i]
		if not (m is Dictionary):
			continue
		var role := str(m.get("role", ""))
		var content = m.get("content", "")
		var text := ""
		var images := 0
		if content is String:
			text = content
		elif content is Array:
			for part in content:
				if part is Dictionary:
					if str(part.get("type", "")) == "text":
						text += str(part.get("text", ""))
					elif str(part.get("type", "")) == "image_url":
						images += 1
		if text.length() > 260:
			text = text.substr(0, 260) + "…"
		out.append({"role": role, "text": text, "images": images})
	return out


static func _write(host, event: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOG_DIR))
	var path := ProjectSettings.globalize_path(LOG_PATH)
	if FileAccess.file_exists(path):
		var check = FileAccess.open(path, FileAccess.READ)
		if check != null:
			var size := check.get_length()
			check.close()
			if size > MAX_BYTES:
				DirAccess.remove_absolute(path + ".1")
				DirAccess.rename_absolute(path, path + ".1")
	var payload := {
		"ts": Time.get_datetime_string_from_system(),
		"unix": Time.get_unix_time_from_system(),
		"event": event,
	}
	var clean = _redact(data)
	if clean is Dictionary:
		for k in clean.keys():
			payload[k] = clean[k]
	var f = FileAccess.open(path, FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(JSON.stringify(payload))
	f.close()


static func event(host, name: String, data: Dictionary = {}) -> void:
	_write(host, name, data)


static func model_request(host, kind: String, model: String, endpoint: String, body: Dictionary, extra: Dictionary = {}) -> void:
	var msgs: Array = body.get("messages", []) if body.get("messages") is Array else []
	var data := {
		"kind": kind,
		"model": model,
		"endpoint": endpoint,
		"temperature": body.get("temperature", null),
		"max_tokens": body.get("max_tokens", null),
		"stream": body.get("stream", null),
		"json_mode": body.has("response_format"),
		"messages": _message_preview(msgs),
		"message_count": msgs.size(),
	}
	for k in extra.keys():
		data[k] = extra[k]
	_last_request_model[kind] = model
	_write(host, "model_request", data)


static func model_response(host, kind: String, code: int, raw: String, extra: Dictionary = {}) -> void:
	var data := {"kind": kind, "http": code, "raw": raw}
	if not data.has("model"):
		var last_model := str(_last_request_model.get(kind, ""))
		if last_model != "":
			data["model"] = last_model
	for k in extra.keys():
		data[k] = extra[k]
	_write(host, "model_response", data)


static func model_error(host, kind: String, message: String, extra: Dictionary = {}) -> void:
	var data := {"kind": kind, "error": message}
	for k in extra.keys():
		data[k] = extra[k]
	_write(host, "model_error", data)


static func proactive(host, kind: String, detail: Dictionary = {}) -> void:
	_write(host, "proactive", {"kind": kind, "detail": detail})


static func tool(host, action: String, args: Dictionary = {}, result: String = "") -> void:
	_write(host, "tool", {"action": action, "args": args, "result": result})
