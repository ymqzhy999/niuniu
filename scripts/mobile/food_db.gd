extends RefCounted

## 牛牛食物库：24 种常规 + 6 种新品，共 30 种，按 7 类分。
## 即时属性（饱腹/心情/好感）喂完立刻结算；糖分、热量、健康、体型走 growth 的日结算。
## 字段说明：
## satiety/mood/affection 即时；kcal 热量；sugar 糖分(g)；protein 蛋白质(g)；
## health 长期健康影响（每餐累积，日结算放大）；side 副作用标签；
## energy/stress/immune/security/knowledge 是这一口的成长小效果；effect 是短标签；
## tag 商品短标签；desc 商店说明；icon 纸艺图标；emoji 无 PNG 时的兜底。

const CATEGORIES := ["全部", "主食", "蔬果", "甜食", "饮品", "肉蛋", "零食", "特殊"]

const FOODS := [
	{"id":"grass","name":"青草干","cat":"主食","price":20,"satiety":20,"mood":3,"affection":5,"kcal":60,"sugar":0,"protein":3,"vitamins":2,"health":1,"side":"","tag":"基础口粮","desc":"脆脆的，牛牛每天都要嚼两口。","icon":"res://assets/paper/grass.png","emoji":"🌿","energy":2,"stress":-1,"immune":1,"security":0,"knowledge":0,"effect":"清口","tint":"#A8C5A2"},
	{"id":"rice_ball","name":"杂粮饭团","cat":"主食","price":45,"satiety":35,"mood":5,"affection":7,"kcal":180,"sugar":2,"protein":6,"vitamins":2,"health":2,"side":"","tag":"扎实一顿","desc":"咬开是糙米和一点点芝麻。","icon":"res://assets/paper/rice_ball.png","emoji":"🍙","energy":8,"stress":0,"immune":0,"security":0,"knowledge":0,"effect":"扛饿","tint":"#C9B78F"},
	{"id":"whole_bread","name":"全麦面包","cat":"主食","price":40,"satiety":30,"mood":4,"affection":6,"kcal":160,"sugar":3,"protein":5,"vitamins":1,"health":2,"side":"","tag":"慢慢嚼","desc":"边角烤得有点脆，适合当早餐。","icon":"res://assets/paper/whole_bread.png","emoji":"🍞","energy":6,"stress":0,"immune":1,"security":0,"knowledge":0,"effect":"慢碳水","tint":"#D8B98C"},
	{"id":"apple","name":"苹果","cat":"蔬果","price":30,"satiety":10,"mood":6,"affection":5,"kcal":80,"sugar":8,"protein":1,"vitamins":4,"health":2,"side":"","tag":"脆生生","desc":"洗得干干净净，咬下去会响。","icon":"res://assets/paper/apple.png","emoji":"🍎","energy":3,"stress":0,"immune":2,"security":0,"knowledge":0,"effect":"脆甜","tint":"#D98E86"},
	{"id":"carrot","name":"胡萝卜","cat":"蔬果","price":25,"satiety":12,"mood":4,"affection":4,"kcal":40,"sugar":3,"protein":1,"vitamins":5,"health":3,"side":"","tag":"眼睛亮","desc":"切成小条，牛牛会先闻一闻。","icon":"res://assets/paper/carrot.png","emoji":"🥕","energy":2,"stress":0,"immune":3,"security":0,"knowledge":0,"effect":"亮眼","tint":"#E0A06F"},
	{"id":"strawberry_box","name":"草莓盒","cat":"蔬果","price":50,"satiety":15,"mood":10,"affection":9,"kcal":60,"sugar":6,"protein":1,"vitamins":5,"health":2,"side":"","tag":"甜甜的","desc":"红得很整齐，像一小盒纸灯。","icon":"res://assets/paper/strawberry_box.png","emoji":"🍓","energy":2,"stress":-1,"immune":3,"security":0,"knowledge":0,"effect":"维C","tint":"#D98E96"},
	{"id":"salad","name":"沙拉碗","cat":"蔬果","price":70,"satiety":25,"mood":8,"affection":10,"kcal":120,"sugar":2,"protein":3,"vitamins":6,"health":4,"side":"偏清淡","tag":"清清爽爽","desc":"生菜、玉米和一点点醋。","icon":"res://assets/paper/salad.png","emoji":"🥗","energy":5,"stress":-2,"immune":5,"security":0,"knowledge":0,"effect":"清肠","tint":"#A8C5A2"},
	{"id":"donut","name":"甜甜圈","cat":"甜食","price":60,"satiety":25,"mood":18,"affection":15,"kcal":250,"sugar":20,"protein":3,"vitamins":1,"health":-2,"side":"嗜甜","tag":"开心转圈","desc":"糖霜会在鼻尖上留下一点白。","icon":"res://assets/paper/donut.png","emoji":"🍩","energy":10,"stress":1,"immune":-1,"security":0,"knowledge":0,"effect":"快乐糖","tint":"#D9A5A0"},
	{"id":"cream_cake","name":"奶油蛋糕","cat":"甜食","price":90,"satiety":20,"mood":22,"affection":20,"kcal":350,"sugar":25,"protein":4,"vitamins":1,"health":-3,"side":"嗜甜+上瘾","tag":"软乎乎","desc":"奶油层很厚，吃完会安静一会儿。","icon":"res://assets/paper/cream_cake.png","emoji":"🍰","energy":14,"stress":2,"immune":-2,"security":0,"knowledge":0,"effect":"上瘾","tint":"#E8B9B2"},
	{"id":"chocolate","name":"巧克力","cat":"甜食","price":55,"satiety":8,"mood":15,"affection":12,"kcal":200,"sugar":18,"protein":3,"vitamins":1,"health":-2,"side":"嗜甜","tag":"一小块","desc":"掰开的时候声音很轻。","icon":"res://assets/paper/chocolate.png","emoji":"🍫","energy":7,"stress":-3,"immune":-1,"security":1,"knowledge":0,"effect":"安慰","tint":"#B98A6A"},
	{"id":"icecream","name":"冰淇淋","cat":"甜食","price":65,"satiety":10,"mood":20,"affection":14,"kcal":180,"sugar":22,"protein":2,"vitamins":1,"health":-3,"side":"刺激肠胃","tag":"凉丝丝","desc":"吃太快会皱一下眉。","icon":"res://assets/paper/icecream.png","emoji":"🍦","energy":5,"stress":-3,"immune":-2,"security":1,"knowledge":0,"effect":"透心凉","tint":"#B9D3D8"},
	{"id":"marshmallow","name":"棉花糖","cat":"甜食","price":35,"satiety":2,"mood":12,"affection":8,"kcal":80,"sugar":15,"protein":0,"vitamins":0,"health":-1,"side":"嗜甜","tag":"轻飘飘","desc":"拿起来像一朵小云。","icon":"res://assets/paper/marshmallow.png","emoji":"☁️","energy":2,"stress":-2,"immune":-1,"security":1,"knowledge":0,"effect":"轻飘飘","tint":"#E8D6E2"},
	{"id":"strawberry_milk","name":"草莓牛奶","cat":"饮品","price":80,"satiety":10,"mood":18,"affection":12,"kcal":120,"sugar":14,"protein":4,"vitamins":2,"health":1,"side":"嗜甜弱","tag":"心情变软","desc":"喝一口，今天说话都会变甜。","icon":"res://assets/paper/strawberry_milk.png","emoji":"🥛","energy":5,"stress":-1,"immune":1,"security":1,"knowledge":0,"effect":"甜心","tint":"#E8B9B2"},
	{"id":"americano","name":"冰美式","cat":"饮品","price":50,"satiety":2,"mood":-5,"affection":4,"kcal":10,"sugar":0,"protein":0,"vitamins":0,"health":-1,"side":"刺激","tag":"苦一点","desc":"牛牛喝一口会抖抖耳朵。","icon":"res://assets/paper/americano.png","emoji":"☕","energy":12,"stress":5,"immune":-1,"security":0,"knowledge":2,"effect":"提神","tint":"#8A6E5A"},
	{"id":"cocoa","name":"热可可","cat":"饮品","price":60,"satiety":8,"mood":15,"affection":12,"kcal":140,"sugar":12,"protein":3,"vitamins":1,"health":-1,"side":"嗜甜","tag":"暖手","desc":"杯子捧在蹄子里刚刚好。","icon":"res://assets/paper/cocoa.png","emoji":"🍫","energy":6,"stress":-3,"immune":1,"security":2,"knowledge":0,"effect":"暖手","tint":"#B98A6A"},
	{"id":"egg","name":"煎蛋","cat":"肉蛋","price":40,"satiety":18,"mood":6,"affection":8,"kcal":90,"sugar":0,"protein":7,"vitamins":2,"health":2,"side":"","tag":"热乎的","desc":"边缘煎得有一点焦。","icon":"res://assets/paper/egg.png","emoji":"🍳","energy":5,"stress":0,"immune":2,"security":0,"knowledge":0,"effect":"长肌肉","tint":"#E8C98A"},
	{"id":"chicken","name":"鸡胸肉","cat":"肉蛋","price":75,"satiety":30,"mood":5,"affection":10,"kcal":220,"sugar":0,"protein":12,"vitamins":2,"health":3,"side":"","tag":"长力气","desc":"切得整整齐齐，牛牛吃得很认真。","icon":"res://assets/paper/chicken.png","emoji":"🍗","energy":10,"stress":0,"immune":2,"security":0,"knowledge":0,"effect":"长力气","tint":"#D8B98C"},
	{"id":"fish","name":"烤鱼","cat":"肉蛋","price":85,"satiety":28,"mood":8,"affection":12,"kcal":240,"sugar":0,"protein":11,"vitamins":3,"health":2,"side":"","tag":"香喷喷","desc":"没有刺，只有一点点焦香。","icon":"res://assets/paper/fish.png","emoji":"🐟","energy":9,"stress":0,"immune":2,"security":0,"knowledge":3,"effect":"补脑","tint":"#93AFC4"},
	{"id":"chips","name":"薯片","cat":"零食","price":45,"satiety":6,"mood":12,"affection":6,"kcal":280,"sugar":2,"protein":2,"vitamins":0,"health":-3,"side":"油腻","tag":"咔嚓咔嚓","desc":"袋子里最后一片总是最好吃。","icon":"res://assets/paper/chips.png","emoji":"🥔","energy":3,"stress":4,"immune":-2,"security":0,"knowledge":0,"effect":"咔嚓","tint":"#E8C98A"},
	{"id":"spicy_strip","name":"辣条","cat":"零食","price":30,"satiety":5,"mood":14,"affection":5,"kcal":150,"sugar":4,"protein":2,"vitamins":0,"health":-4,"side":"刺激","tag":"辣得吸气","desc":"牛牛吃完会去找水喝。","icon":"res://assets/paper/spicy_strip.png","emoji":"🌶️","energy":2,"stress":6,"immune":-3,"security":0,"knowledge":0,"effect":"上头","tint":"#D96A5A"},
	{"id":"nuts","name":"坚果","cat":"零食","price":60,"satiety":10,"mood":6,"affection":7,"kcal":180,"sugar":2,"protein":5,"vitamins":3,"health":2,"side":"","tag":"一小把","desc":"要慢慢嚼，不然会掉渣。","icon":"res://assets/paper/nuts.png","emoji":"🥜","energy":7,"stress":0,"immune":2,"security":0,"knowledge":2,"effect":"慢慢嚼","tint":"#C9A06A"},
	{"id":"clover","name":"幸运四叶草","cat":"特殊","price":150,"satiety":0,"mood":20,"affection":30,"kcal":0,"sugar":0,"protein":0,"vitamins":0,"health":1,"side":"","tag":"关系升温","desc":"据说吃到的人，会更容易被想念。","icon":"res://assets/paper/clover.png","emoji":"🍀","energy":0,"stress":-4,"immune":0,"security":6,"knowledge":1,"effect":"幸运","tint":"#A8C5A2"},
	{"id":"cake","name":"生日蛋糕","cat":"特殊","price":300,"satiety":25,"mood":35,"affection":50,"kcal":400,"sugar":28,"protein":4,"vitamins":1,"health":-2,"side":"嗜甜","tag":"生日半价","desc":"蜡烛点起来的时候，它会安静三秒。","icon":"res://assets/paper/cake.png","emoji":"🎂","energy":12,"stress":-3,"immune":-3,"security":2,"knowledge":0,"effect":"仪式感","tint":"#E8B98A"},
	{"id":"mystery","name":"神秘盲盒饭","cat":"特殊","price":100,"satiety":0,"mood":0,"affection":0,"kcal":200,"sugar":0,"protein":4,"vitamins":2,"health":0,"side":"随机","tag":"随机惊喜","desc":"打开之前，谁也不知道里面是什么。","icon":"res://assets/paper/mystery_box.png","emoji":"🎁","energy":5,"stress":-1,"immune":0,"security":1,"knowledge":1,"effect":"开盲盒","tint":"#93AFC4"},
	{"id":"honey_pancake","name":"蜂蜜松饼","cat":"主食","price":12,"satiety":14,"mood":8,"affection":5,"kcal":120,"sugar":7,"protein":3,"vitamins":1,"health":0,"side":"嗜甜弱","tag":"蜂蜜香","desc":"小圆饼叠在一起，淋一点蜂蜜。","icon":"","emoji":"🥞","energy":4,"stress":-1,"immune":0,"security":0,"knowledge":0,"effect":"甜甜的早餐","tint":"#D9B98C"},
	{"id":"strawberry_shake","name":"草莓奶昔","cat":"饮品","price":18,"satiety":8,"mood":10,"affection":6,"kcal":110,"sugar":9,"protein":3,"vitamins":2,"health":0,"side":"嗜甜弱","tag":"粉粉的","desc":"吸管插在纸杯里，喝一口会晃脚。","icon":"","emoji":"🥤","energy":3,"stress":-1,"immune":1,"security":1,"knowledge":0,"effect":"心情变软","tint":"#D98E96"},
	{"id":"seaweed_riceball","name":"海苔饭团","cat":"主食","price":15,"satiety":20,"mood":6,"affection":5,"kcal":150,"sugar":1,"protein":4,"vitamins":1,"health":1,"side":"","tag":"咸香","desc":"海苔包住米饭，方便牛牛捧着吃。","icon":"","emoji":"🍙","energy":4,"stress":0,"immune":1,"security":0,"knowledge":0,"effect":"扛饿","tint":"#8A9A7A"},
	{"id":"caramel_pudding","name":"焦糖布丁","cat":"甜食","price":22,"satiety":10,"mood":12,"affection":7,"kcal":130,"sugar":11,"protein":2,"vitamins":1,"health":0,"side":"嗜甜","tag":"抖一抖","desc":"勺子敲上去，布丁会轻轻晃。","icon":"","emoji":"🍮","energy":3,"stress":-2,"immune":0,"security":1,"knowledge":0,"effect":"软乎乎","tint":"#C9A06A"},
	{"id":"carrot_cake","name":"胡萝卜蛋糕","cat":"甜食","price":26,"satiety":12,"mood":10,"affection":7,"kcal":160,"sugar":9,"protein":3,"vitamins":2,"health":1,"side":"嗜甜弱","tag":"烤得松软","desc":"有胡萝卜丝，但牛牛没发现。","icon":"","emoji":"🍰","energy":4,"stress":-1,"immune":1,"security":0,"knowledge":0,"effect":"藏起来的蔬菜","tint":"#E0A06F"},
	{"id":"green_apple","name":"青苹果","cat":"蔬果","price":8,"satiety":8,"mood":5,"affection":4,"kcal":70,"sugar":6,"protein":1,"vitamins":3,"health":2,"side":"","tag":"酸脆","desc":"小小一颗，口袋里刚好放得下。","icon":"","emoji":"🍏","energy":2,"stress":0,"immune":2,"security":0,"knowledge":0,"effect":"脆生生","tint":"#A8C5A2"},
]


static func all() -> Array:
	return FOODS


static func get_food(id: String) -> Dictionary:
	for p in FOODS:
		if str(p.get("id", "")) == id:
			return p
	return {}


static func by_category(cat: String) -> Array:
	if cat == "" or cat == "全部":
		return FOODS
	var out: Array = []
	for p in FOODS:
		if str(p.get("cat", "")) == cat:
			out.append(p)
	return out


static func category_color(cat: String) -> Color:
	match cat:
		"主食": return Color("#C9B78F")
		"蔬果": return Color("#A8C5A2")
		"甜食": return Color("#D9A5A0")
		"饮品": return Color("#93AFC4")
		"肉蛋": return Color("#E8B98A")
		"零食": return Color("#D0A06A")
		"特殊": return Color("#B7A6C9")
	return Color("#8A7F6E")


static func sugar_tip(sugar: int) -> String:
	if sugar >= 20:
		return "糖分很高"
	if sugar >= 10:
		return "有点甜"
	if sugar > 0:
		return "微甜"
	return "无糖"


static func health_tip(v: int) -> String:
	if v >= 3:
		return "很养身"
	if v >= 1:
		return "养身"
	if v <= -3:
		return "伤身体"
	if v <= -1:
		return "有点负担"
	return "平平"
