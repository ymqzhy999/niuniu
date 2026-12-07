extends Node

## 牛牛成长内核（v1）
## 12 项属性分四层；食物即时反馈仍走 Affection，健康/体型/糖分/免疫走这里。
## 设计原则：有代价、会变化、有惯性、可逆转、可感知。
## 数据只写 App 私有 user://data/growth.json + 备份，不联网。

const SAVE_PATH := "user://data/growth.json"
const BACKUP_PATH := "user://data/growth.backup.json"
const LOG_PATH := "user://data/growth_log.jsonl"
const SUMMARY_PATH := "user://data/daily_summary.json"

const STAGE_NAMES := ["幼崽期", "成长期", "青春期", "成熟期", "老友期"]
const STAGE_DAYS := [7, 30, 60, 180]

## 生理 / 心理 / 社交 / 能力（12 项；satiety/mood/affection 由 Affection 持有）
var energy := 82.0
var health := 84.0
var body := 0.0          # -100 偏瘦 ~ +100 偏胖
var immune := 72.0
var stress := 14.0
var security := 62.0
var trust := 40.0
var knowledge := 18.0
var skills: Array = ["唱歌"]

## 大五人格（0–100，初始 50 ±15）
var big5 := {
	"extroversion": 50.0,
	"openness": 50.0,
	"conscientiousness": 50.0,
	"agreeableness": 50.0,
	"stability": 50.0,
}
var traits: Array = []

## 每日饮食账本
var day_key := ""
var sugar_today := 0.0
var kcal_today := 0.0
var meals_today := 0
var categories_today: Array = []
var junk_today := 0
var sweet_foods_today := 0
var total_meals := 0
var night_feed_count := 0
var sugar_tendency := 0.0
var sugar_streak := 0
var favorite_cat := ""
var cat_counts: Dictionary = {}
var food_counts: Dictionary = {}
var last_saved := 0.0
var last_settle_day := ""
var daily_summaries: Array = []
var growth_log: Array = []
var rng_seed := 0
var sick := false
var sick_left := 0

var _affection: Node
var _tick_acc := 0.0
var _rng := RandomNumberGenerator.new()


func setup(owner) -> void:
	_affection = owner.get_node_or_null("Affection")
	if rng_seed == 0:
		rng_seed = int(Time.get_unix_time_from_system()) ^ int(randi())
	_rng.seed = rng_seed


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://data"))
	load_state()
	_apply_offline()
	if day_key == "":
		day_key = _today()
		last_settle_day = day_key
		save()
	else:
		var today := _today()
		if day_key != today:
			_settle_day(day_key)
			day_key = today
			_reset_day()
			save()
	set_process(true)


func _process(delta: float) -> void:
	_tick_acc += delta
	if _tick_acc < 60.0:
		return
	_tick_acc = 0.0
	_tick()
	_check_day_rollover()


func _tick() -> void:
	# 精力：清醒时缓慢下降；睡觉由 main 的睡眠状态间接影响（暂用夜间回升近似）
	var h := int(Time.get_datetime_dict_from_system()["hour"])
	if h >= 23 or h < 7:
		energy = clampf(energy + 1.2, 0.0, 100.0)
	else:
		energy = maxf(0.0, energy - 0.3)
	var sat := float(_affection.satiety) if _affection else 70.0
	var mood := float(_affection.mood) if _affection else 70.0
	if sat < 25.0 or mood < 30.0:
		stress = clampf(stress + 0.25, 0.0, 100.0)
	else:
		stress = maxf(0.0, stress - 0.08)
	if mood > 60.0 and sat > 45.0:
		security = clampf(security + 0.02, 0.0, 100.0)
	if sick_left > 0:
		sick_left -= 1
		if sick_left <= 0:
			sick = false
			_log("感冒好了", "健康恢复")
	save()


func _check_day_rollover() -> void:
	var today := _today()
	if day_key == "":
		day_key = today
		return
	if today != day_key:
		_settle_day(day_key)
		day_key = today
		_reset_day()
		save()


func _settle_day(for_day: String) -> void:
	if last_settle_day == for_day:
		return
	last_settle_day = for_day
	var sugar_over := maxf(0.0, sugar_today - 40.0)
	var sugar_penalty := sugar_over * 0.15
	if sugar_over > 0.0:
		health = clampf(health - sugar_penalty, 0.0, 100.0)
		sugar_tendency = clampf(sugar_tendency + (12.0 if sugar_over > 20.0 else 6.0), 0.0, 100.0)
		sugar_streak += 1
		if sugar_streak >= 3:
			sugar_tendency = clampf(sugar_tendency + 20.0, 0.0, 100.0)
			sugar_streak = 0
			_log("嗜甜倾向加深", "连续 3 天糖分超标，牛牛开始主动想甜的")
	else:
		sugar_streak = maxi(0, sugar_streak - 1)
	if int(categories_today.size()) >= 4:
		immune = clampf(immune + 2.0, 0.0, 100.0)
		health = clampf(health + 1.0, 0.0, 100.0)
	elif meals_today > 0 and categories_today.size() <= 1:
		immune = clampf(immune - 1.0, 0.0, 100.0)
	if junk_today >= 2:
		stress = clampf(stress + 5.0, 0.0, 100.0)
		if _affection:
			_affection.add_mood(-5.0, "junk_next_day")
	if body > 60.0:
		health = clampf(health - 1.0, 0.0, 100.0)
	if stress > 60.0:
		health = clampf(health - 2.0, 0.0, 100.0)
	if health < 30.0 and immune < 40.0 and not sick:
		sick = true
		sick_left = 36
		_log("感冒了", "健康低、免疫力低，牛牛蔫蔫的")
	var sum := {
		"date": for_day, "sugar": round(sugar_today), "kcal": round(kcal_today),
		"meals": meals_today, "categories": categories_today.duplicate(),
		"health": round(health), "body": round(body), "immune": round(immune),
		"stress": round(stress), "sick": sick,
	}
	daily_summaries.push_front(sum)
	if daily_summaries.size() > 30:
		daily_summaries.resize(30)
	_write_json(SUMMARY_PATH, {"items": daily_summaries})
	_log("日结算", "糖 %d g · 热量 %d kcal · 健康 %d" % [int(sugar_today), int(kcal_today), int(health)])


func _reset_day() -> void:
	sugar_today = 0.0
	kcal_today = 0.0
	meals_today = 0
	categories_today = []
	junk_today = 0
	sweet_foods_today = 0


func _check_day_rollover_force() -> void:
	_check_day_rollover()


func apply_feed(food: Dictionary) -> Dictionary:
	var cat := str(food.get("cat", ""))
	var sugar := float(food.get("sugar", 0))
	var kcal := float(food.get("kcal", 0))
	var hdelta := float(food.get("health", 0))
	var side := str(food.get("side", ""))
	sugar_today += sugar
	kcal_today += kcal
	meals_today += 1
	total_meals += 1
	if not categories_today.has(cat):
		categories_today.append(cat)
	cat_counts[cat] = int(cat_counts.get(cat, 0)) + 1
	var fid := str(food.get("id", ""))
	food_counts[fid] = int(food_counts.get(fid, 0)) + 1
	if cat_counts[cat] >= 10 and favorite_cat == "":
		favorite_cat = cat
		_log("口味偏好形成", "开始偏爱「%s」" % cat)
	if sugar >= 15 or side.contains("嗜甜"):
		sweet_foods_today += 1
		sugar_tendency = clampf(sugar_tendency + 2.0, 0.0, 100.0)
	if side.contains("油腻") or side.contains("刺激"):
		junk_today += 1
		stress = clampf(stress + 2.0, 0.0, 100.0)
	stress = clampf(stress + float(food.get("stress", 0)), 0.0, 100.0)
	immune = clampf(immune + float(food.get("immune", 0)), 0.0, 100.0)
	security = clampf(security + float(food.get("security", 0)), 0.0, 100.0)
	knowledge = clampf(knowledge + float(food.get("knowledge", 0)), 0.0, 100.0)
	var hh := int(Time.get_datetime_dict_from_system()["hour"])
	if hh >= 22 or hh < 3:
		night_feed_count += 1
	# 健康长期影响先按 0.5 即时反馈，日结算再放大；不会一餐立刻掉一半
	health = clampf(health + hdelta * 0.5, 0.0, 100.0)
	# 热量盈余：每日超过 300 kcal 的部分慢慢长体型；这里按每餐均摊
	body = clampf(body + (kcal - 120.0) / 500.0, -100.0, 100.0)
	energy = clampf(energy + maxf(0.0, kcal) / 150.0 + float(food.get("energy", 0)), 0.0, 100.0)
	trust = clampf(trust + float(food.get("affection", 0)) * 0.03, 0.0, 100.0)
	security = clampf(security + 0.2, 0.0, 100.0)
	_eval_traits()
	save()
	return {
		"sugar": sugar, "kcal": kcal, "health": hdelta, "body": body,
		"sugar_today": sugar_today, "kcal_today": kcal_today,
		"categories": categories_today.size(), "sick": sick,
		"side": side, "favorite_cat": favorite_cat,
		"energy": float(food.get("energy", 0)), "stress": float(food.get("stress", 0)),
		"immune": float(food.get("immune", 0)), "security": float(food.get("security", 0)),
		"knowledge": float(food.get("knowledge", 0)), "effect": str(food.get("effect", "")),
	}


func _eval_traits() -> void:
	var wanted: Array = []
	if sugar_tendency >= 60.0:
		wanted.append("嗜甜鬼")
	if body >= 55.0:
		wanted.append("大胃王")
	if night_feed_count >= 10:
		wanted.append("夜猫子")
	if health >= 85.0 and immune >= 80.0:
		wanted.append("养生牛")
	if float(big5.get("stability", 50.0)) < 30.0 and stress > 50.0:
		wanted.append("小哭包")
	if knowledge >= 70.0:
		wanted.append("哲学家")
	if _affection and float(_affection.axes.get("clingy", 50.0)) >= 70.0:
		wanted.append("粘人精")
	for t in wanted:
		if not traits.has(t):
			traits.append(t)
			_log("获得特质", t)
	for t in traits.duplicate():
		if not wanted.has(t):
			# 条件不满足先不立刻掉，等日结算每 7 天消退；这里只移除明显不符的
			if t == "嗜甜鬼" and sugar_tendency < 45.0:
				traits.erase(t)
			elif t == "小哭包" and stress < 35.0:
				traits.erase(t)


func apply_chat_event() -> void:
	knowledge = clampf(knowledge + 0.5, 0.0, 100.0)
	trust = clampf(trust + 0.3, 0.0, 100.0)
	security = clampf(security + 0.3, 0.0, 100.0)
	energy = maxf(0.0, energy - 0.5)
	save()


func apply_pet_event() -> void:
	security = clampf(security + 1.0, 0.0, 100.0)
	stress = maxf(0.0, stress - 1.5)
	save()


func evolve_personality(reason := "") -> void:
	# 与四轴一样是“有惯性的随机”：阶段系数越大，幼崽期越容易被经历塑形。
	var step := 6.0 * stage_factor()
	for k in big5.keys():
		var d := _rng.randf_range(-step, step)
		big5[k] = clampf(float(big5[k]) + clampf(d, -8.0, 8.0), 0.0, 100.0)
	if reason != "":
		_log("人格漂移", "一次「%s」让大五人格轻轻动了一下" % reason)
	save()


func _apply_offline() -> void:
	if last_saved <= 0.0:
		return
	var now := Time.get_unix_time_from_system()
	var hours := clampf((now - last_saved) / 3600.0, 0.0, 72.0)
	if hours < 0.25:
		return
	energy = clampf(energy - hours * 0.6, 0.0, 100.0)
	stress = clampf(stress + minf(18.0, hours * 1.2), 0.0, 100.0)
	if hours >= 24.0:
		health = clampf(health - minf(8.0, hours * 0.4), 0.0, 100.0)
		security = maxf(0.0, security - minf(10.0, hours * 0.5))
	# 睡眠时段补精力
	var h := int(Time.get_datetime_dict_from_system()["hour"])
	if h >= 7 and h <= 12:
		energy = clampf(energy + minf(20.0, hours * 2.0), 0.0, 100.0)
	_log("离线补算", "离开 %.1f 小时，精力 %d，压力 %d" % [hours, int(energy), int(stress)])
	save()


func stage_index() -> int:
	var days := 0
	var owner := get_parent()
	if owner:
		var d = owner.get("buddy_days")
		if d is int or d is float:
			days = int(d)
	if days >= STAGE_DAYS[3]:
		return 4
	if days >= STAGE_DAYS[2]:
		return 3
	if days >= STAGE_DAYS[1]:
		return 2
	if days >= STAGE_DAYS[0]:
		return 1
	return 0


func stage_name() -> String:
	return STAGE_NAMES[stage_index()]


func stage_factor() -> float:
	return [2.0, 1.5, 1.0, 0.5, 0.2][stage_index()]


func mental_age() -> int:
	return 6 + stage_index() * 5 + mini(12, int(total_meals / 10))


func affinity_label() -> String:
	var days := 1
	var owner := get_parent()
	if owner:
		var d = owner.get("buddy_days")
		if d is int or d is float:
			days = maxi(1, int(d))
	var tier := ""
	if _affection:
		tier = str(_affection.tier_name(_affection.affection)) if _affection.has_method("tier_name") else "初识"
	return "第 %d 天 · %s" % [days, tier]


func body_text() -> String:
	if body > 35.0:
		return "有点圆滚滚"
	if body > 10.0:
		return "最近长肉了"
	if body < -35.0:
		return "瘦了一圈"
	if body < -10.0:
		return "轻了一点"
	return "刚刚好"


func health_text() -> String:
	if sick:
		return "感冒中，需要照顾"
	if health < 30:
		return "身体很虚"
	if health > 85:
		return "结实得很"
	if health > 60:
		return "状态不错"
	return "有点亚健康"


func immune_text() -> String:
	if sick:
		return "正在闹小病"
	if immune > 80:
		return "不容易生病"
	if immune > 55:
		return "抵抗力还行"
	if immune > 35:
		return "有点弱"
	return "很容易感冒"


func energy_text() -> String:
	if energy > 80:
		return "精神头很足"
	if energy > 55:
		return "还挺有劲"
	if energy > 30:
		return "有点犯困"
	return "没什么力气"


func stress_text() -> String:
	if stress > 65:
		return "心里压着事"
	if stress > 35:
		return "有点紧张"
	return "很放松"


func trust_text() -> String:
	if trust > 78:
		return "很信你"
	if trust > 50:
		return "开始依赖你"
	if trust > 28:
		return "慢慢熟起来"
	return "还在观察"


func security_text() -> String:
	if security > 78:
		return "很安心"
	if security > 45:
		return "不太怕了"
	if security > 25:
		return "有点怕生"
	return "总躲起来"


func knowledge_text() -> String:
	if knowledge > 70:
		return "懂很多事"
	if knowledge > 40:
		return "知道不少"
	if knowledge > 15:
		return "还在学"
	return "什么都不懂"


func mood_phrase(mood: float) -> String:
	if mood > 85:
		return "尾巴摇得停不下来"
	if mood > 70:
		return "心情很好"
	if mood > 50:
		return "安安静静待着"
	if mood > 30:
		return "有点闷闷的"
	return "想被抱抱"


func axis_human(key: String, v: float) -> String:
	match key:
		"lively":
			return "安静，喜欢趴着" if v < 35 else ("有点爱闹，也会安静一会儿" if v < 70 else "一刻停不下来")
		"curious":
			return "有点怕生" if v < 35 else ("什么都想闻一下" if v < 70 else "见啥都想研究")
		"foodie":
			return "吃一点就饱" if v < 35 else ("到点会想吃" if v < 70 else "满脑子都是吃的")
		"clingy":
			return "自己玩也行" if v < 35 else ("想你在旁边" if v < 70 else "你走开就找你")
	return ""


func big5_text(key: String) -> String:
	var v := float(big5.get(key, 50.0))
	match key:
		"extroversion": return "话少" if v < 35 else ("看心情" if v < 70 else "话痨")
		"openness": return "保守" if v < 35 else ("愿意试试" if v < 70 else "什么都好奇")
		"conscientiousness": return "随性" if v < 35 else ("有分寸" if v < 70 else "很自律")
		"agreeableness": return "有点别扭" if v < 35 else ("挺好说话" if v < 70 else "很温柔")
		"stability": return "敏感" if v < 35 else ("稳当" if v < 70 else "很淡定")
	return ""


func apply_ai_state(changes: Dictionary) -> void:
	# 聊天里 AI 自己判断这一轮该不该改成长属性；每项限幅，避免一句话暴涨暴跌。
	if changes.is_empty():
		return
	var changed := false
	for key in ["energy", "health", "stress", "trust", "security", "knowledge"]:
		if not changes.has(key):
			continue
		var raw = changes.get(key)
		var t := typeof(raw)
		var d := 0.0
		if t == TYPE_INT or t == TYPE_FLOAT:
			d = float(raw)
		elif t == TYPE_STRING and str(raw).strip_edges().is_valid_float():
			d = float(str(raw).strip_edges())
		d = clampf(d, -3.0, 3.0)
		if absf(d) < 0.01:
			continue
		match key:
			"energy":
				energy = clampf(energy + d, 0.0, 100.0)
			"health":
				health = clampf(health + d, 0.0, 100.0)
			"stress":
				stress = clampf(stress + d, 0.0, 100.0)
			"trust":
				trust = clampf(trust + d, 0.0, 100.0)
			"security":
				security = clampf(security + d, 0.0, 100.0)
			"knowledge":
				knowledge = clampf(knowledge + d, 0.0, 100.0)
		changed = true
	if changed:
		save()


func summary() -> Dictionary:
	return {
		"energy": energy, "health": health, "body": body, "immune": immune,
		"stress": stress, "security": security, "trust": trust,
		"knowledge": knowledge, "skills": skills, "big5": big5,
		"traits": traits, "stage": stage_name(), "stage_index": stage_index(),
		"sugar_today": sugar_today, "kcal_today": kcal_today,
		"categories_today": categories_today, "sick": sick,
		"favorite_cat": favorite_cat, "sugar_tendency": sugar_tendency,
	}


func save() -> void:
	last_saved = Time.get_unix_time_from_system()
	var d := {
		"energy": energy, "health": health, "body": body, "immune": immune,
		"stress": stress, "security": security, "trust": trust,
		"knowledge": knowledge, "skills": skills, "big5": big5, "traits": traits,
		"day_key": day_key, "sugar_today": sugar_today, "kcal_today": kcal_today,
		"meals_today": meals_today, "categories_today": categories_today,
		"junk_today": junk_today, "sweet_foods_today": sweet_foods_today,
		"total_meals": total_meals, "sugar_tendency": sugar_tendency,
		"night_feed_count": night_feed_count, "sugar_streak": sugar_streak,
		"favorite_cat": favorite_cat, "cat_counts": cat_counts, "food_counts": food_counts,
		"last_saved": last_saved, "last_settle_day": last_settle_day,
		"daily_summaries": daily_summaries, "rng_seed": rng_seed,
		"sick": sick, "sick_left": sick_left,
	}
	_write_json(SAVE_PATH, d)
	_write_json(BACKUP_PATH, d)
	_write_json(SUMMARY_PATH, {"items": daily_summaries})


func load_state() -> void:
	var d := _read_json(SAVE_PATH)
	if d.is_empty() or not d.has("energy"):
		var bak := _read_json(BACKUP_PATH)
		if not bak.is_empty() and bak.has("energy"):
			d = bak
			print("[成长] 主存档不可用，从备份恢复")
	if d.is_empty():
		_birth_personality()
		return
	energy = clampf(float(d.get("energy", 82.0)), 0.0, 100.0)
	health = clampf(float(d.get("health", 84.0)), 0.0, 100.0)
	body = clampf(float(d.get("body", 0.0)), -100.0, 100.0)
	immune = clampf(float(d.get("immune", 72.0)), 0.0, 100.0)
	stress = clampf(float(d.get("stress", 14.0)), 0.0, 100.0)
	security = clampf(float(d.get("security", 62.0)), 0.0, 100.0)
	trust = clampf(float(d.get("trust", 40.0)), 0.0, 100.0)
	knowledge = clampf(float(d.get("knowledge", 18.0)), 0.0, 100.0)
	skills = d.get("skills", ["唱歌"]) if d.get("skills", []) is Array else ["唱歌"]
	var b = d.get("big5", {})
	if b is Dictionary:
		for k in big5.keys():
			big5[k] = clampf(float((b as Dictionary).get(k, 50.0)), 0.0, 100.0)
	traits = d.get("traits", []) if d.get("traits", []) is Array else []
	day_key = str(d.get("day_key", ""))
	sugar_today = float(d.get("sugar_today", 0.0))
	kcal_today = float(d.get("kcal_today", 0.0))
	meals_today = int(d.get("meals_today", 0))
	categories_today = d.get("categories_today", []) if d.get("categories_today", []) is Array else []
	junk_today = int(d.get("junk_today", 0))
	sweet_foods_today = int(d.get("sweet_foods_today", 0))
	total_meals = int(d.get("total_meals", 0))
	night_feed_count = int(d.get("night_feed_count", 0))
	sugar_tendency = float(d.get("sugar_tendency", 0.0))
	sugar_streak = int(d.get("sugar_streak", 0))
	favorite_cat = str(d.get("favorite_cat", ""))
	cat_counts = d.get("cat_counts", {}) if d.get("cat_counts", {}) is Dictionary else {}
	food_counts = d.get("food_counts", {}) if d.get("food_counts", {}) is Dictionary else {}
	last_saved = float(d.get("last_saved", 0.0))
	last_settle_day = str(d.get("last_settle_day", ""))
	daily_summaries = d.get("daily_summaries", []) if d.get("daily_summaries", []) is Array else []
	rng_seed = int(d.get("rng_seed", 0))
	sick = bool(d.get("sick", false))
	sick_left = int(d.get("sick_left", 0))
	if rng_seed == 0:
		rng_seed = int(Time.get_unix_time_from_system()) ^ int(randi())
	_rng.seed = rng_seed
	_load_log()


func _birth_personality() -> void:
	rng_seed = int(Time.get_unix_time_from_system()) ^ int(randi())
	_rng.seed = rng_seed
	for k in big5.keys():
		big5[k] = clampf(50.0 + _rng.randf_range(-15.0, 15.0), 0.0, 100.0)
	day_key = _today()
	last_settle_day = day_key
	_log("出生", "大五人格已随机生成")
	save()


func _load_log() -> void:
	growth_log.clear()
	if not FileAccess.file_exists(LOG_PATH):
		return
	for line in FileAccess.get_file_as_string(LOG_PATH).split("\n"):
		var t := line.strip_edges()
		if t == "":
			continue
		var j = JSON.parse_string(t)
		if j is Dictionary:
			growth_log.append(j)
	if growth_log.size() > 200:
		growth_log = growth_log.slice(growth_log.size() - 200, growth_log.size())


func _log(title: String, text: String) -> void:
	var e := {"ts": Time.get_unix_time_from_system(), "time": _now_text(), "title": title, "text": text}
	growth_log.push_front(e)
	if growth_log.size() > 200:
		growth_log.resize(200)
	var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line(JSON.stringify(e))
		f.close()


func _today() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]


func _now_text() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d %02d:%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"]), int(dt["hour"]), int(dt["minute"])]


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string(path))
	return j if j is Dictionary else {}


func _write_json(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
