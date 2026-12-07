extends Node

## 牛牛主动找我：伪随机调度、价值观偏移、夜间静默、每日上限。
## 说明：Godot 4 Android 没有内置通知 API；本模块先把待触发的互动存进
## affection.json，App 内会显示折纸横幅。若后续集成 Android 通知 AAR，
## 只需要在 _notify 里调用插件，其他逻辑不变。

signal poke_event(text: String, kind: String)

const Affection = preload("res://scripts/mobile/affection.gd")

var host
var aff: Node
var _timer: Timer
var _last_check := 0.0
var _pending := ""

const GREETINGS := ["你在干嘛呀？", "我来看看你。", "刚刚想到一件小事。", "今天的光线好像很软。"]
const HUNGry := ["我有点饿啦～", "小卖部今天开门了吗？", "肚子在叫，你听见没。"]
const MISS := ["一天没见你啦…", "你终于回来啦。", "我刚刚在等你。"]
const PLAY := ["陪我玩一会儿嘛。", "今天想和你多待一会儿。", "别忙太久，看看我。"]
const RANDOM := ["外面的云像棉花糖。", "我把今天的心情折成了一个小方块。", "如果现在有一杯草莓牛奶就好了。", "你今天有没有好好吃饭？"]


func setup(owner) -> void:
	host = owner
	aff = owner.get_node_or_null("Affection")
	_timer = Timer.new()
	_timer.wait_time = 15.0
	_timer.autostart = true
	_timer.timeout.connect(_tick)
	add_child(_timer)
	_ensure_schedule()


func _tick() -> void:
	if aff == null:
		return
	var now := Time.get_unix_time_from_system()
	if aff.next_poke_at <= 0.0:
		_ensure_schedule()
		return
	if now - _last_check < 5.0:
		return
	_last_check = now
	if not _allowed_now():
		return
	var due: bool = aff.satiety < 20.0 or aff.mood < 30.0
	if now < aff.next_poke_at and not due:
		return
	var kind := "hungry" if aff.satiety < 20.0 else ("play" if aff.mood < 30.0 else _pick_kind())
	var text := _pick_text(kind)
	aff.poke_count_today += 1
	aff.poke_day = _today()
	aff.next_poke_at = now + _next_interval()
	aff.save()
	_pending = text
	poke_event.emit(text, kind)
	_notify(text)


func _allowed_now() -> bool:
	var dt := Time.get_datetime_dict_from_system()
	var h := int(dt["hour"])
	if h >= 23 or h < 8:
		return false
	if aff.poke_day != _today():
		aff.poke_day = _today()
		aff.poke_count_today = 0
	return aff.poke_count_today < 3


func _ensure_schedule() -> void:
	if aff == null:
		return
	if aff.next_poke_at <= 0.0:
		aff.next_poke_at = Time.get_unix_time_from_system() + _next_interval()
		aff.save()


func _next_interval() -> float:
	var base := randf_range(2.0, 8.0) * 3600.0
	var clingy := float(aff.axes.get("clingy", 50.0))
	var lively := float(aff.axes.get("lively", 50.0))
	if clingy >= 70.0:
		base *= 0.60
	if lively >= 70.0:
		base *= 0.80
	if aff.poke_freq == "often":
		base *= 0.70
	elif aff.poke_freq == "rare":
		base *= 1.50
	return maxf(45.0 * 60.0, base)


func _pick_kind() -> String:
	var r := randf()
	var clingy := float(aff.axes.get("clingy", 50.0))
	if r < 0.24:
		return "greet"
	if r < 0.42:
		return "hungry"
	if r < 0.58:
		return "random"
	if r < 0.78 and clingy >= 55.0:
		return "miss"
	return "play" if r < 0.9 else "random"


func _pick_text(kind: String) -> String:
	match kind:
		"greet": return GREETINGS.pick_random()
		"hungry": return HUNGry.pick_random()
		"miss": return MISS.pick_random()
		"play": return PLAY.pick_random()
		_: return RANDOM.pick_random()


func trigger_now(kind := "random") -> String:
	var text := _pick_text(kind)
	poke_event.emit(text, kind)
	return text


func _notify(text: String) -> void:
	# App 外通知需要 Android 插件；未接入时保持静默，不伪造系统通知。
	if host and host.has_method("_show_bubble") and host.chat_open:
		host._show_bubble(text)


func _today() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]
