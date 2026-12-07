extends RefCounted

## 表情提示词模板：四要素随机 + 最近 20 次去重。
## 生成的 prompt 仍然走 host._generate_image(..., sticker_mode=true)。

const EMOTIONS := ["开心", "害羞", "困困", "惊讶", "委屈", "得意", "好奇", "放松", "期待", "小生气", "满足", "想抱抱"]
const SCENES := ["抱着草莓牛奶", "坐在纸箱里", "举着小牌子", "趴在桌角", "被纸胶带粘住", "戴着小围巾", "在草地上打滚", "举着四叶草", "吃甜甜圈", "缩成一团", "挥手打招呼", "抱着枕头", "看着窗外", "捧着日记本", "举着生日蛋糕", "背着帆布包", "在雨里撑伞", "趴在云朵上", "偷看主人", "叼着一封信"]
const STYLES := ["折纸拼贴", "纸片剪贴", "手撕纸艺", "牛皮纸拼贴", "软纸黏土"]
const COW_FEATURES := "Q版奶牛牛牛，奶白色与浅杏色纸片拼贴，圆润黑色眼睛，淡陶土粉腮红，头顶一小撮青草，短腿，大鼻子，纸片边缘有折痕与柔和纸影"
const NEGATIVE := "不要文字，不要边框，不要描边，不要白边，不要只画服装或局部，不要写实照片，不要复杂背景"


static func random_prompt(recent: Array = []) -> String:
	var pick := random_pick(recent)
	return str(pick.get("prompt", ""))


static func random_pick(recent: Array = []) -> Dictionary:
	var pool: Array = []
	for e in EMOTIONS:
		for s in SCENES:
			for st in STYLES:
				var p := "%s，%s，%s，%s，%s" % [COW_FEATURES, e, s, st, NEGATIVE]
				if not recent.has(p):
					pool.append({"prompt": p, "emotion": e, "scene": s, "style": st})
	if pool.is_empty():
		pool.append({"prompt": "%s，开心，抱着草莓牛奶，折纸拼贴，%s" % [COW_FEATURES, NEGATIVE], "emotion": "开心", "scene": "抱着草莓牛奶", "style": "折纸拼贴"})
	return pool[randi() % pool.size()]


static func random_candidates(recent: Array = [], count := 3) -> Array:
	var out: Array = []
	for i in range(count):
		out.append(random_prompt(recent))
	return out


static func label_of(item: Dictionary) -> String:
	return "%s · %s" % [str(item.get("emotion", "")), str(item.get("scene", ""))]
