extends Node
## 聊天记录追加存储：正常聊天只 append 一行，不再每说一句全量重写。
## 「保存记录」/删除后整理仍走 rewrite_all，保持可回滚。

func _path() -> String:
	return ConfigStore.chat_path

func append_message(it: Dictionary, path := "") -> bool:
	path = path if path != "" else _path()
	var f: FileAccess
	if FileAccess.file_exists(path):
		f = FileAccess.open(path, FileAccess.READ_WRITE)
		if f != null:
			f.seek_end()
	else:
		f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var rec := {
		"ts": float(it.get("ts", Time.get_unix_time_from_system())),
		"role": str(it.get("role", "assistant")),
		"text": str(it.get("text", "")),
	}
	for k in ["image", "thumb", "kind"]:
		if it.has(k) and str(it[k]) != "":
			rec[k] = str(it[k])
	f.store_line(JSON.stringify(rec))
	f.close()
	return true

func load_all(path := "") -> Array:
	var out: Array = []
	path = path if path != "" else _path()
	if not FileAccess.file_exists(path):
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "":
			continue
		var v = JSON.parse_string(line)
		if v is Dictionary:
			out.append(v)
	f.close()
	return out

func rewrite_all(items: Array, path := "") -> bool:
	path = path if path != "" else _path()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	for it in items:
		if not (it is Dictionary):
			continue
		var rec := {
			"ts": float(it.get("ts", 0.0)),
			"role": str(it.get("role", "assistant")),
			"text": str(it.get("text", "")),
		}
		for k in ["image", "thumb", "kind"]:
			if it.has(k) and str(it[k]) != "":
				rec[k] = str(it[k])
		f.store_line(JSON.stringify(rec))
	f.close()
	return true
