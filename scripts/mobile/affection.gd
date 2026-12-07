extends Node

## 牛牛的三维亲密值、牛牛币、四价值观轴、签到与成就。
## 数据只写 user://，不联网；旧版 pet.cfg 里的 affinity 仍会同步一份，保证旧逻辑不炸。

const Tiers = preload("res://scripts/mobile/character_tiers.gd")

const SAVE_PATH := "user://data/affection.json"
const BACKUP_PATH := "user://data/affection.backup.json"
const FEED_LOG_PATH := "user://data/feed_log.json"
const ACHIEVEMENTS_PATH := "user://data/achievements.json"

const AXIS_KEYS := ["lively", "curious", "foodie", "clingy"]

var affection := 0
var satiety := 78.0
var mood := 76.0
var coins := 90
var tier_index := 0
var axes := {"lively": 50.0, "curious": 50.0, "foodie": 50.0, "clingy": 50.0}
var birthday := ""
var last_saved := 0.0
var last_offline_hours := 0.0
var last_checkin := ""
var checkin_streak := 0
var checkin_month := ""
var checkin_days: Array = []
var feed_log: Array = []
var unlocked: Array = []
var event_marks: Dictionary = {}
var next_poke_at := 0.0
var poke_count_today := 0
var poke_day := ""
var notify_on := true
var poke_freq := "normal"
var last_diary_date := ""
var _save_cd := 0.0
## 每日快照只存关系/心情/饱腹和成长底盘，成长报告用它画 7 天曲线。
var daily_history: Array = []


func _ready() -> void:
	_ensure_files()
	load_state()
	_apply_offline_decay()
	set_process(true)
	sync_host()


func _process(delta: float) -> void:
	_save_cd -= delta
	if _save_cd <= 0.0:
		_save_cd = 6.0
		save()
	# 每 2 小时掉 1 点饱腹；用真实时间差，不在后台逐帧扣。
	if satiety > 0.0:
		satiety = maxf(0.0, satiety - delta / 7200.0)


func _ensure_files() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://data"))


func load_state() -> void:
	var d := _read_json(SAVE_PATH)
	# 主文件写坏了（断电/强制结束 App）就吃备份，别让好感一夜回到 0。
	if d.is_empty() or not d.has("affection"):
		var bak := _read_json(BACKUP_PATH)
		if not bak.is_empty() and bak.has("affection"):
			d = bak
			print("[亲密值] 主存档不可用，已从备份恢复")
	if not d.is_empty():
		affection = clampi(int(d.get("affection", 0)), 0, 1000)
		satiety = clampf(float(d.get("satiety", 78.0)), 0.0, 100.0)
		mood = clampf(float(d.get("mood", 76.0)), 0.0, 100.0)
		coins = maxi(0, int(d.get("coins", 90)))
		birthday = str(d.get("birthday", ""))
		last_saved = float(d.get("last_saved", 0.0))
		last_checkin = str(d.get("last_checkin", ""))
		checkin_streak = maxi(0, int(d.get("checkin_streak", 0)))
		checkin_month = str(d.get("checkin_month", ""))
		checkin_days = d.get("checkin_days", []) if d.get("checkin_days", []) is Array else []
		next_poke_at = float(d.get("next_poke_at", 0.0))
		poke_count_today = maxi(0, int(d.get("poke_count_today", 0)))
		poke_day = str(d.get("poke_day", ""))
		notify_on = bool(d.get("notify_on", true))
		poke_freq = str(d.get("poke_freq", "normal"))
		last_diary_date = str(d.get("last_diary_date", ""))
		daily_history = d.get("daily_history", []) if d.get("daily_history", []) is Array else []
		var ax = d.get("axes", {})
		if ax is Dictionary:
			for k in AXIS_KEYS:
				axes[k] = clampf(float(ax.get(k, 50.0)), 0.0, 100.0)
	unlocked = _read_json_arr(ACHIEVEMENTS_PATH)
	feed_log = _read_json_arr(FEED_LOG_PATH)
	if birthday == "":
		var dt := Time.get_datetime_dict_from_system()
		birthday = "%02d-%02d" % [randi_range(1, 12), randi_range(1, 28)]
		# 生日不落在今天，避免第一次打开就半价；除非随机正好碰上。
		if birthday == "%02d-%02d" % [int(dt["month"]), int(dt["day"])]:
			birthday = "%02d-%02d" % [((int(dt["month"]) + 2) % 12) + 1, 18]
	tier_index = Tiers.tier_index(affection)


func _apply_offline_decay() -> void:
	if last_saved <= 0.0:
		return
	var now := Time.get_unix_time_from_system()
	var hours := clampf((now - last_saved) / 3600.0, 0.0, 24.0 * 14.0)
	last_offline_hours = hours
	if hours > 0.25:
		satiety = maxf(0.0, satiety - hours * 0.5)
		if hours >= 24.0:
			mood = maxf(0.0, mood - minf(25.0, hours * 0.6))
		if hours >= 24.0:
			add_affection(-3, "offline")
			add_mood(-15, "offline")
			add_satiety(-20, "offline")
	# 回访补偿：超过 12 小时，黏人度越高越明显。
	if hours >= 12.0:
		var clingy := float(axes["clingy"])
		add_mood(4.0 + clingy * 0.04, "return")
		if hours >= 25.0 and clingy >= 55.0:
			add_affection(3, "return")


func save() -> void:
	record_daily_history()
	last_saved = Time.get_unix_time_from_system()
	var d := {
		"affection": affection, "satiety": satiety, "mood": mood, "coins": coins,
		"birthday": birthday, "last_saved": last_saved,
		"last_checkin": last_checkin, "checkin_streak": checkin_streak,
		"checkin_month": checkin_month, "checkin_days": checkin_days,
		"axes": axes, "next_poke_at": next_poke_at, "poke_count_today": poke_count_today,
		"poke_day": poke_day, "notify_on": notify_on, "poke_freq": poke_freq,
		"last_diary_date": last_diary_date, "daily_history": daily_history,
	}
	_write_json(SAVE_PATH, d)
	# 双份落盘：一份主档，一份备份；都在 App 私有 files 里，清理缓存/垃圾不会动。
	_write_json(BACKUP_PATH, d)
	_write_json_arr(ACHIEVEMENTS_PATH, unlocked)
	_write_json_arr(FEED_LOG_PATH, feed_log)
	sync_host()


func sync_host() -> void:
	var h := get_parent()
	if h == null:
		return
	# 旧逻辑只认识 0~100 的 affinity；保持它同步，避免旧组件显示空白。
	h.set("affinity", int(round(float(affection) / 10.0)))
	tier_index = Tiers.tier_index(affection)


func record_daily_history() -> void:
	var now := Time.get_datetime_dict_from_system()
	var day := "%04d-%02d-%02d" % [int(now["year"]), int(now["month"]), int(now["day"])]
	var parent := get_parent()
	var g = parent.get_node_or_null("Growth") if parent else null
	var rec := {
		"date": day, "affection": int(affection), "mood": int(mood), "satiety": int(satiety),
		"health": int(g.health) if g else 0, "stress": int(g.stress) if g else 0,
		"trust": int(g.trust) if g else 0, "security": int(g.security) if g else 0,
	}
	if not daily_history.is_empty() and str(daily_history[daily_history.size() - 1].get("date", "")) == day:
		daily_history[daily_history.size() - 1] = rec
	else:
		daily_history.append(rec)
	while daily_history.size() > 30:
		daily_history.pop_front()


func chat_prompt() -> String:
	var p := Tiers.chat_persona(affection, axes, int(mood), int(satiety))
	var g = get_parent().get_node_or_null("Growth") if get_parent() else null
	if g:
		p += "\n当前成长属性：精力 %d，健康 %d，压力 %d，信任 %d，安全感 %d，见识 %d。" % [
			int(g.energy), int(g.health), int(g.stress), int(g.trust), int(g.security), int(g.knowledge)
		]
	p += "\n\n【隐藏状态协议｜只给系统看，绝不能向主人透露】\n" \
		+ "你现在的真实数值：亲密值 %d/1000，心情 %d/100，饱腹 %d/100，四轴 %s。\n" \
		+ "每轮聊天，你自己判断主人这句话的内容、语气和你们刚发生的互动，让这些数值自然变化；不要每次固定加同样的值。\n" \
		+ "回复的最后必须原样追加一行（不要拆成多行，不要加解释）：\n" \
		+ "[[NU_STATE]]{\"aff\":0,\"mood\":0,\"sat\":0,\"axes\":{\"lively\":0,\"curious\":0,\"foodie\":0,\"clingy\":0},\"energy\":0,\"health\":0,\"stress\":0,\"trust\":0,\"security\":0,\"knowledge\":0,\"why\":\"一句话原因\"}[[/NU_STATE]]\n" \
		+ "取值范围：aff 亲密值 -8 到 +8（被夸、撒娇、认真陪玩可以加；被冷落、责骂、敷衍可以减）；mood 心情 -6 到 +6；sat 饱腹 -2 到 +2（只有聊吃的、被投喂才加）；axes 四轴每项 -3 到 +3。\n" \
		+ "成长属性 energy/health/stress/trust/security/knowledge 每项 -3 到 +3：被关心、被道歉可以降压力、加信任和安全感；被冷落、被骂可以加压力；聊到新东西、一起解决问题可以加见识；熬夜、疲惫可以减精力；长期被照顾才加健康。\n" \
		+ "普通寒暄可以全是 0，不要为了讨好每次都加满；数值变化要跟你这句话的真实情绪一致。\n" \
		+ "这一行是系统隐藏数据，主人看不到，系统会自动剥离；正文里绝对不要提数值、标记或这个协议。"
	return p


func apply_ai_state(text: String) -> String:
	var re := RegEx.new()
	re.compile("(?s)\\[\\[NU_STATE\\]\\](.*?)\\[\\[/NU_STATE\\]\\]")
	var m := re.search(text)
	if m == null:
		# 模型偶尔会把结束标记漏掉或写错，至少别把 JSON 露给主人看
		var cut := text.find("[[NU_STATE]]")
		if cut >= 0:
			return text.substr(0, cut).strip_edges()
		return text.strip_edges()
	var raw := m.get_string(1).strip_edges()
	raw = raw.replace("```json", "").replace("```", "").strip_edges()
	var clean := text.replace(m.get_string(0), "").strip_edges()
	var d = JSON.parse_string(raw)
	if typeof(d) == TYPE_DICTIONARY:
		register_chat(d)
		print("[亲密值] AI 判定：", raw)
	else:
		print("[亲密值] 状态标记解析失败：", raw.substr(0, 120))
	return clean


func _safe_num(v: Variant, fallback := 0.0) -> float:
	var t := typeof(v)
	if t == TYPE_INT or t == TYPE_FLOAT:
		return float(v)
	if t == TYPE_STRING and str(v).strip_edges().is_valid_float():
		return float(str(v).strip_edges())
	return fallback


func add_affection(n: float, reason := "") -> void:
	affection = clampi(int(round(float(affection) + n)), 0, 1000)
	var new_idx := Tiers.tier_index(affection)
	if new_idx > tier_index:
		tier_index = new_idx
		coins += 50
		evolve("tier_up")
		_emit_event("关系升温 · 现在是「%s」" % Tiers.tier_name(affection), "tier")
		save()
	elif reason != "" and n != 0:
		save()


func add_mood(n: float, reason := "") -> void:
	mood = clampf(mood + n, 0.0, 100.0)
	if reason != "":
		save()


func add_satiety(n: float, reason := "") -> void:
	satiety = clampf(satiety + n, 0.0, 100.0)
	if reason != "":
		save()


func add_coins(n: int) -> void:
	coins = maxi(0, coins + n)
	save()


func spend_coins(n: int) -> bool:
	if coins < n:
		return false
	coins -= n
	save()
	return true


func can_afford(n: int) -> bool:
	return coins >= n


func is_birthday_today() -> bool:
	var dt := Time.get_datetime_dict_from_system()
	return birthday == "%02d-%02d" % [int(dt["month"]), int(dt["day"])]


func add_axis(key: String, n: float) -> void:
	if not axes.has(key):
		return
	axes[key] = clampf(float(axes[key]) + n, 0.0, 100.0)


func evolve(reason := "") -> void:
	# 跨档、特殊食物才漂移；单次最多 15，绝不跳变。
	var step := 8.0 if tier_index >= 3 else 10.0
	for k in AXIS_KEYS:
		var d := randf_range(-step, step)
		add_axis(k, d)
	axes["lively"] = clampf(axes["lively"] + randf_range(-4.0, 4.0), 0.0, 100.0)
	axes["curious"] = clampf(axes["curious"] + randf_range(-4.0, 4.0), 0.0, 100.0)
	axes["foodie"] = clampf(axes["foodie"] + randf_range(-4.0, 4.0), 0.0, 100.0)
	axes["clingy"] = clampf(axes["clingy"] + randf_range(-4.0, 4.0), 0.0, 100.0)
	var root := get_parent()
	if root:
		var g = root.get_node_or_null("Growth")
		if g and reason == "tier_up":
			g.evolve_personality(reason)
	if reason != "":
		save()


func record_event(kind: String, cap_key := "", cap := 0, cooldown := 0.0) -> bool:
	var now := Time.get_unix_time_from_system()
	if cooldown > 0.0:
		var last := float(event_marks.get(kind + "_last", 0.0))
		if now - last < cooldown:
			return false
		event_marks[kind + "_last"] = now
	if cap_key != "":
		var day := _today()
		var dkey := cap_key + "_" + day
		var n := int(event_marks.get(dkey, 0))
		if n >= cap:
			return false
		event_marks[dkey] = n + 1
	return true


func mark(kind: String, value := true) -> void:
	event_marks[kind] = value


func mark_value(kind: String, value: float) -> void:
	event_marks[kind] = value


func mark_number(kind: String, value: int) -> void:
	event_marks[kind] = value


func event_number(kind: String) -> int:
	return int(event_marks.get(kind, 0))


func event_value(kind: String) -> float:
	return float(event_marks.get(kind, 0.0))


func event_bool(kind: String) -> bool:
	return bool(event_marks.get(kind, false))


func register_chat(changes: Dictionary = {}) -> Dictionary:
	# 聊天本身只给一点牛牛币；亲密值/心情/饱腹/四轴完全按 AI 这一轮判断的
	# 隐藏状态来改，不再固定“每聊一句 +5 好感”。
	var reward := {"coins": 0, "aff": 0, "mood": 0, "satiety": 0}
	if record_event("chat_hour", "chat_hour", 15, 0.0):
		coins += 3
		reward["coins"] = 3
	if changes.is_empty():
		if reward["coins"] != 0:
			save()
		return reward
	var da := clampi(int(round(_safe_num(changes.get("aff", 0)))), -8, 8)
	var dm := clampi(int(round(_safe_num(changes.get("mood", 0)))), -6, 6)
	var ds := clampi(int(round(_safe_num(changes.get("sat", changes.get("satiety", 0))))), -2, 2)
	var ax = changes.get("axes", {})
	var dax := {}
	if ax is Dictionary:
		for k in AXIS_KEYS:
			dax[k] = clampf(_safe_num((ax as Dictionary).get(k, 0)), -3.0, 3.0)
	if da != 0:
		add_affection(da, "chat_ai")
		reward["aff"] = da
	if dm != 0:
		mood = clampf(mood + dm, 0.0, 100.0)
		reward["mood"] = dm
	if ds != 0:
		satiety = clampf(satiety + ds, 0.0, 100.0)
		reward["satiety"] = ds
	var axis_changed := false
	for k in AXIS_KEYS:
		var dv := float(dax.get(k, 0.0))
		if dv != 0.0:
			axes[k] = clampf(float(axes[k]) + dv, 0.0, 100.0)
			axis_changed = true
	if axis_changed or dm != 0 or ds != 0:
		save()
	var root := get_parent()
	if root:
		var g = root.get_node_or_null("Growth")
		if g:
			g.apply_ai_state(changes)
	check_achievements()
	return reward


func register_pet() -> Dictionary:
	var reward := {"coins": 0, "aff": 0}
	if record_event("pet", "", 0, 60.0):
		coins += 1
		reward["coins"] = 1
	add_affection(3, "")
	add_mood(10, "")
	reward["aff"] = 3
	save()
	return reward


func register_gallery_share() -> void:
	add_affection(8, "")
	add_mood(8, "")
	add_coins(2)


func register_diary() -> bool:
	if not record_event("diary", "diary_day", 1, 0.0):
		return false
	add_affection(6, "")
	add_mood(5, "")
	add_coins(15)
	last_diary_date = _today()
	save()
	return true


func register_sticker() -> bool:
	if not record_event("sticker", "sticker_day", 3, 0.0):
		return false
	add_affection(4, "")
	add_mood(5, "")
	add_coins(8)
	save()
	return true


func record_feed(product: Dictionary, effects: Dictionary) -> void:
	feed_log.push_front({
		"ts": Time.get_unix_time_from_system(),
		"time": _now_text(),
		"id": str(product.get("id", "")),
		"name": str(product.get("name", "")),
		"price": int(product.get("price", 0)),
		"effects": effects,
	})
	if feed_log.size() > 120:
		feed_log.resize(120)
	save()


func feeds_today() -> int:
	var day := _today()
	var n := 0
	for r in feed_log:
		if str(r.get("time", "")).begins_with(day):
			n += 1
	return n


func feed_limit() -> int:
	return 3


func can_feed_today() -> bool:
	return feeds_today() < feed_limit()


func checkin() -> Dictionary:
	var day := _today()
	if last_checkin == day:
		return {"ok": false, "message": "今天已经签到过了"}
	var last := last_checkin
	var streak := checkin_streak
	if last != "" and _days_between(last, day) == 1:
		streak += 1
	else:
		streak = 1
	var reward := 30 + mini(30, (streak - 1) * 5)
	coins += reward
	add_affection(8, "")
	add_mood(6, "")
	last_checkin = day
	checkin_streak = streak
	var month := day.substr(0, 7)
	if checkin_month != month:
		checkin_month = month
		checkin_days = []
	checkin_days.append(day)
	save()
	_emit_event("签到成功 · 牛牛币 +%d" % reward, "checkin")
	check_achievements()
	return {"ok": true, "reward": reward, "streak": streak}


func checkin_for(day: String) -> bool:
	return checkin_days.has(day)


func check_achievements() -> Array:
	var newly: Array = []
	var defs := achievement_defs()
	for a in defs:
		var id := str(a["id"])
		if unlocked.has(id):
			continue
		if bool(a["test"].call()):
			unlocked.append(id)
			coins += int(a.get("reward", 20))
			newly.append(a)
	if not newly.is_empty():
		save()
		_emit_event("解锁成就 · %s" % str(newly[0]["name"]), "achievement")
	return newly


func achievement_defs() -> Array:
	var cfg := {
		"first_feed": {"name": "第一口青草", "desc": "第一次投喂牛牛", "reward": 20},
		"feeds_10": {"name": "小卖部常客", "desc": "累计投喂 10 次", "reward": 40},
		"first_diary": {"name": "日记本的第一页", "desc": "牛牛写下第一篇日记", "reward": 25},
		"diary_7": {"name": "连续记录", "desc": "连续 7 天写日记", "reward": 60},
		"sticker_3": {"name": "表情包收藏家", "desc": "生成 3 张表情包", "reward": 30},
		"sticker_20": {"name": "表情包工厂", "desc": "生成 20 张表情包", "reward": 90},
		"aff_200": {"name": "开始熟悉", "desc": "好感达到 200", "reward": 30},
		"aff_500": {"name": "亲密伙伴", "desc": "好感达到 500", "reward": 60},
		"aff_800": {"name": "像家人一样", "desc": "好感达到 800", "reward": 100},
		"signin_7": {"name": "一周陪伴", "desc": "连续签到 7 天", "reward": 50},
		"gallery_10": {"name": "相册里有你", "desc": "收藏 10 张图片", "reward": 40},
		"chat_50": {"name": "聊得来", "desc": "累计聊天 50 轮", "reward": 50},
		"first_chat": {"name": "第一句话", "desc": "和牛牛聊第一轮", "reward": 15},
		"chat_200": {"name": "话匣子", "desc": "累计聊天 200 轮", "reward": 80},
		"first_signin": {"name": "第一枚纸印章", "desc": "第一次签到", "reward": 15},
		"signin_30": {"name": "月度陪伴", "desc": "累计签到 30 天", "reward": 100},
		"coins_500": {"name": "小富牛", "desc": "牛牛币达到 500", "reward": 30},
		"first_gallery": {"name": "第一张照片", "desc": "收藏第一张图片", "reward": 15},
		"feeds_30": {"name": "投喂大师", "desc": "累计投喂 30 次", "reward": 80},
		"diary_30": {"name": "写满一本", "desc": "累计写下 30 篇日记", "reward": 100},
	}
	var out: Array = []
	for id in cfg:
		var d: Dictionary = cfg[id].duplicate()
		d["id"] = id
		d["test"] = func():
			match id:
				"first_feed": return feed_log.size() >= 1
				"feeds_10": return feed_log.size() >= 10
				"first_diary": return _has_diary()
				"diary_7": return _diary_count() >= 7
				"sticker_3": return _sticker_count() >= 3
				"sticker_20": return _sticker_count() >= 20
				"aff_200": return affection >= 200
				"aff_500": return affection >= 500
				"aff_800": return affection >= 800
				"signin_7": return checkin_streak >= 7
				"gallery_10": return _gallery_count() >= 10
				"chat_50": return _chat_count() >= 50
				"first_chat": return _chat_count() >= 1
				"chat_200": return _chat_count() >= 200
				"first_signin": return checkin_streak >= 1
				"signin_30": return checkin_streak >= 30
				"coins_500": return coins >= 500
				"first_gallery": return _gallery_count() >= 1
				"feeds_30": return feed_log.size() >= 30
				"diary_30": return _diary_count() >= 30
			return false
		out.append(d)
	return out


func _has_diary() -> bool:
	return FileAccess.file_exists(ProjectSettings.globalize_path("user://data/diary/diary.jsonl"))


func _diary_count() -> int:
	var p := ProjectSettings.globalize_path("user://data/diary/diary.jsonl")
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return 0
	var n := 0
	while not f.eof_reached():
		if f.get_line().strip_edges() != "":
			n += 1
	f.close()
	return n


func _sticker_count() -> int:
	var d := DirAccess.open(ProjectSettings.globalize_path("user://data/stickers"))
	if d == null:
		return 0
	var n := 0
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not d.current_is_dir() and f.to_lower().ends_with(".png"):
			n += 1
		f = d.get_next()
	d.list_dir_end()
	return n


func _gallery_count() -> int:
	var d := DirAccess.open(ProjectSettings.globalize_path("user://data/gallery"))
	if d == null:
		return 0
	var n := 0
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not d.current_is_dir() and (f.to_lower().ends_with(".png") or f.to_lower().ends_with(".jpg") or f.to_lower().ends_with(".jpeg")):
			n += 1
		f = d.get_next()
	d.list_dir_end()
	return n


func _chat_count() -> int:
	var p := ProjectSettings.globalize_path("user://data/chat_log.jsonl")
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return 0
	var n := 0
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line != "" and line.contains("\"user\""):
			n += 1
	f.close()
	return n


func _emit_event(text: String, kind: String) -> void:
	EventBus.show_bubble.emit(text)
	if kind == "tier":
		var p := get_parent()
		if p and p.has_method("_play_sfx"):
			p._play_sfx("pop", 1.04)


func _read_json(path: String) -> Dictionary:
	var abs := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs):
		return {}
	var f := FileAccess.open(abs, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	return d if d is Dictionary else {}


func _read_json_arr(path: String) -> Array:
	var abs := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs):
		return []
	var f := FileAccess.open(abs, FileAccess.READ)
	if f == null:
		return []
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	return d if d is Array else []


func _write_json(path: String, d: Dictionary) -> void:
	var abs := ProjectSettings.globalize_path(path)
	var f := FileAccess.open(abs, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d))
	f.close()


func _write_json_arr(path: String, a: Array) -> void:
	var abs := ProjectSettings.globalize_path(path)
	var f := FileAccess.open(abs, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(a))
	f.close()


func _today() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]


func _now_text() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d %02d:%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"]), int(dt["hour"]), int(dt["minute"])]


func _days_between(a: String, b: String) -> int:
	var da = Time.get_datetime_dict_from_datetime_string(a + " 00:00:00", false)
	var db = Time.get_datetime_dict_from_datetime_string(b + " 00:00:00", false)
	if da == null or db == null:
		return 99
	return int(Time.get_unix_time_from_datetime_dict(db) - Time.get_unix_time_from_datetime_dict(da)) / 86400
