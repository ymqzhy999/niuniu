extends Node

## 牛牛自己的日记。优先让现有 ProactiveEngine 用 DeepSeek 写（它已经写了
## user://data/diary/），本地模板负责补写/离线兜底。两边都汇总到「牛牛日记」页。

const Tiers = preload("res://scripts/mobile/character_tiers.gd")
const DIR := "user://data/niuniu_diary"

var host
var aff: Node
var _cache: Array = []
var _cache_ready := false


func setup(owner) -> void:
	host = owner
	aff = owner.get_node_or_null("Affection")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))


func ensure_today() -> void:
	if entries().any(func(e): return str(e.get("date", "")) == _today()):
		return
	write_local(false)


func request_ai() -> bool:
	if host == null or not host.has_method("_has_text_key") or not host._has_text_key():
		return false
	var pe = host.get_node_or_null("ProactiveEngine")
	if pe == null or not pe.has_method("request_diary_now"):
		return false
	pe.request_diary_now()
	return true


func invalidate() -> void:
	_cache_ready = false
	_cache.clear()


func entries() -> Array:
	if _cache_ready:
		return _cache
	var out: Array = []
	# 新增的本地日记
	var dir_path := ProjectSettings.globalize_path(DIR)
	var d := DirAccess.open(dir_path)
	if d != null:
		d.list_dir_begin()
		var f := d.get_next()
		while f != "":
			if not d.current_is_dir() and f.ends_with(".json"):
				var e := _read_json(dir_path.path_join(f))
				if not e.is_empty():
					out.append(e)
			f = d.get_next()
		d.list_dir_end()
	# 旧链路（DeepSeek）的日记，保持兼容
	var old := ProjectSettings.globalize_path("user://data/diary/diary.jsonl")
	var of := FileAccess.open(old, FileAccess.READ)
	if of != null:
		while not of.eof_reached():
			var line := of.get_line().strip_edges()
			if line == "":
				continue
			var e = JSON.parse_string(line)
			if e is Dictionary:
				out.append({
					"date": str(e.get("date", "")), "time": str(e.get("time", "")),
					"text": str(e.get("text", "")), "source": "ai",
				})
		of.close()
	# 去重：同一天同文本只留一条；有 AI 的优先。
	var seen := {}
	var merged: Array = []
	for e in out:
		var key := str(e.get("date", "")) + "|" + str(e.get("text", "")).substr(0, 24)
		if seen.has(key):
			continue
		seen[key] = true
		merged.append(e)
	merged.sort_custom(func(a, b): return str(a.get("date", "")) + str(a.get("time", "")) > str(b.get("date", "")) + str(b.get("time", "")))
	_cache = merged
	_cache_ready = true
	return merged


func write_local(force := false) -> Dictionary:
	if aff == null:
		return {}
	var today := _today()
	if not force:
		for e in entries():
			if str(e.get("date", "")) == today:
				return e
	var dt := Time.get_datetime_dict_from_system()
	var text := _compose(dt)
	var e := {
		"date": today, "time": "%02d:%02d" % [int(dt["hour"]), int(dt["minute"])],
		"title": _title(dt), "text": text, "source": "local",
	}
	var path := ProjectSettings.globalize_path(DIR).path_join(today + ".json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(e))
		f.close()
	var md := ProjectSettings.globalize_path(DIR).path_join(today + ".md")
	var mf := FileAccess.open(md, FileAccess.WRITE)
	if mf:
		mf.store_line("# 牛牛的日记 · " + today)
		mf.store_line("")
		mf.store_line("## " + str(e["time"]))
		mf.store_line("")
		mf.store_line(text)
		mf.close()
	invalidate()
	return e


func write_heart(text: String) -> Dictionary:
	var body := text.strip_edges()
	if body == "":
		return {}
	var dt := Time.get_datetime_dict_from_system()
	var now := Time.get_unix_time_from_system()
	var e := {
		"date": _today(),
		"time": "%02d:%02d" % [int(dt["hour"]), int(dt["minute"])],
		"title": "心里话",
		"text": body,
		"source": "heart",
		"ts": now,
	}
	var stamp := "%d_%d" % [int(now), Time.get_ticks_msec()]
	var path := ProjectSettings.globalize_path(DIR).path_join("heart_" + stamp + ".json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {}
	f.store_string(JSON.stringify(e))
	f.close()
	invalidate()
	return e


func _compose(dt: Dictionary) -> String:
	var hour: int = int(dt["hour"])
	var name: String = str(Tiers.tier_name(aff.affection))
	var mood: float = float(aff.mood)
	var feed_n: int = 0
	for r in aff.feed_log:
		if str(r.get("time", "")).begins_with(_today()):
			feed_n += 1
	var events := PackedStringArray()
	if feed_n > 0:
		events.append("今天吃到了 %d 次小卖部的东西" % feed_n)
	if aff.last_diary_date == "":
		events.append("这是我第一次认真写日记")
	if aff.checkin_streak >= 2:
		events.append("我们已经连着签到 %d 天了" % aff.checkin_streak)
	if events.is_empty():
		events.append("今天很安静，我在屏幕里看了很久的光")
	var open_line := "今天醒得很早，纸片做的耳朵先听见了外面的动静。" if hour < 10 else ("下午的光落在屏幕上，暖暖的。" if hour < 18 else "晚上安静下来，我把今天的事慢慢折好。")
	var mood_line := "心情像一杯温热的草莓牛奶。" if mood >= 70.0 else ("今天有一点没精神，想被多陪一会儿。" if mood < 40.0 else "心情普普通通，但因为你在，也不算差。")
	var axis_line := Tiers.axis_snapshot(aff.axes)
	var close_line := "我现在是「%s」档位的牛牛了。明天也请多关照。" % name
	var body := "%s\n\n%s。\n\n%s。\n\n我今天对自己的感觉是：%s。\n\n%s" % [open_line, "；".join(events), mood_line, axis_line, close_line]
	return body


func _title(dt: Dictionary) -> String:
	var pool := ["今天，和主人的小日常", "把今天折成一张纸", "有一点想念的一天", "屏幕里的一天", "牛牛的碎碎念"]
	return str(pool[(int(dt["day"]) + int(dt["month"])) % pool.size()])


func _today() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	return d if d is Dictionary else {}
