extends Node

## 折纸小卖部：24 种食物数据 + 购买/投喂结算。
## 即时：饱腹/心情/好感；长期：糖分/热量/健康/体型/免疫 交给 Growth。
## 实际动画和 Toast 由 mobile_ui 负责，这样商店逻辑可以单独测试。

const FoodDB = preload("res://scripts/mobile/food_db.gd")

var affection: Node
var growth: Node
var _rng := RandomNumberGenerator.new()


func setup(owner) -> void:
	affection = owner.get_node_or_null("Affection")
	growth = owner.get_node_or_null("Growth")
	_rng.randomize()


func categories() -> Array:
	return FoodDB.CATEGORIES


func products(cat := "全部") -> Array:
	return FoodDB.by_category(cat)


func product(id: String) -> Dictionary:
	return FoodDB.get_food(id)


func price_for(id: String) -> int:
	var p := product(id)
	if p.is_empty():
		return 0
	var price := int(p.get("price", 0))
	if id == "cake" and affection and affection.is_birthday_today():
		price = int(price * 0.5)
	return price


func can_buy(id: String) -> Dictionary:
	var p := product(id)
	if p.is_empty():
		return {"ok": false, "reason": "没有这件商品"}
	if not affection.can_feed_today():
		return {"ok": false, "reason": "今天已经投喂 3 次啦，明天再来"}
	if not affection.can_afford(price_for(id)):
		return {"ok": false, "reason": "牛牛币不够，去签到或聊天赚一点"}
	return {"ok": true, "price": price_for(id), "product": p}


func feed(id: String) -> Dictionary:
	var chk := can_buy(id)
	if not bool(chk.get("ok", false)):
		return chk
	var p: Dictionary = chk["product"]
	var price := int(chk["price"])
	if not affection.spend_coins(price):
		return {"ok": false, "reason": "牛牛币不够"}
	var eff := {
		"satiety": int(p.get("satiety", 0)),
		"affection": int(p.get("affection", 0)),
		"mood": int(p.get("mood", 0)),
	}
	var special := ""
	if id == "mystery":
		var roll := _rng.randi_range(0, 2)
		if roll == 0:
			eff["satiety"] = _rng.randi_range(30, 55)
			special = "盲盒里是一大把青草，饱腹大幅提升"
		elif roll == 1:
			eff["mood"] = _rng.randi_range(35, 60)
			special = "盲盒里是一颗会冒泡的糖，心情大幅提升"
		else:
			eff["affection"] = _rng.randi_range(35, 60)
			special = "盲盒里是一张写着「喜欢你」的纸片"
	elif id == "strawberry_milk":
		affection.evolve("strawberry_milk")
		special = "草莓牛奶让牛牛的性格轻轻晃了一下"
	elif id == "clover":
		affection.add_affection(4, "")
		special = "四叶草触发了一个小小的关系升温事件"
	elif id == "donut":
		special = "牛牛开心地转了个圈"
	elif id == "spicy_strip":
		special = "牛牛被辣得直吸气，喝了好几口水"
	elif id == "americano":
		special = "牛牛喝了一口冰美式，耳朵抖了抖"
	var g: Dictionary = {}
	if growth:
		g = growth.apply_feed(p)
		if str(g.get("favorite_cat", "")) == str(p.get("cat", "")):
			eff["mood"] = int(eff["mood"]) + 4
			special += "，是它最近偏爱的口味"
	affection.add_satiety(float(eff["satiety"]), "feed")
	affection.add_affection(float(eff["affection"]), "feed")
	affection.add_mood(float(eff["mood"]), "feed")
	if id == "cake" and affection.is_birthday_today():
		affection.add_affection(10, "birthday")
		special = "今天是牛牛的生日，它把第一口留给了你"
	affection.record_feed(p, eff)
	affection.check_achievements()
	affection.save()
	return {
		"ok": true, "product": p, "effects": eff, "special": special, "price": price,
		"growth": g, "growth_summary": growth.summary() if growth else {},
	}


func feed_log() -> Array:
	return affection.feed_log if affection else []


func remaining_today() -> int:
	if affection == null:
		return 0
	return maxi(0, affection.feed_limit() - affection.feeds_today())


func today_tip() -> String:
	if growth == null:
		return ""
	var cats: int = int(growth.categories_today.size())
	var sugar: int = int(growth.sugar_today)
	var line := "今天吃了 %d 类 · 糖 %d g" % [cats, sugar]
	if sugar > 40:
		line += " · 糖分超标了"
	if cats >= 4:
		line += " · 饮食很丰富"
	return line
