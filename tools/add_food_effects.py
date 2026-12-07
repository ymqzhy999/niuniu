from pathlib import Path
import re

path = Path(r"F:\牛牛手机版\scripts\mobile\food_db.gd")
text = path.read_text(encoding="utf-8")

extra = {
    "grass": (2, -1, 1, 0, 0, "清口"),
    "rice_ball": (8, 0, 0, 0, 0, "扛饿"),
    "whole_bread": (6, 0, 1, 0, 0, "慢碳水"),
    "apple": (3, 0, 2, 0, 0, "脆甜"),
    "carrot": (2, 0, 3, 0, 0, "亮眼"),
    "strawberry_box": (2, -1, 3, 0, 0, "维C"),
    "salad": (5, -2, 5, 0, 0, "清肠"),
    "donut": (10, 1, -1, 0, 0, "快乐糖"),
    "cream_cake": (14, 2, -2, 0, 0, "上瘾"),
    "chocolate": (7, -3, -1, 1, 0, "安慰"),
    "icecream": (5, -3, -2, 1, 0, "透心凉"),
    "marshmallow": (2, -2, -1, 1, 0, "轻飘飘"),
    "strawberry_milk": (5, -1, 1, 1, 0, "甜心"),
    "americano": (12, 5, -1, 0, 2, "提神"),
    "cocoa": (6, -3, 1, 2, 0, "暖手"),
    "egg": (5, 0, 2, 0, 0, "长肌肉"),
    "chicken": (10, 0, 2, 0, 0, "长力气"),
    "fish": (9, 0, 2, 0, 3, "补脑"),
    "chips": (3, 4, -2, 0, 0, "咔嚓"),
    "spicy_strip": (2, 6, -3, 0, 0, "上头"),
    "nuts": (7, 0, 2, 0, 2, "慢慢嚼"),
    "clover": (0, -4, 0, 6, 1, "幸运"),
    "cake": (12, -3, -3, 2, 0, "仪式感"),
    "mystery": (5, -1, 0, 1, 1, "开盲盒"),
}

for fid, (energy, stress, immune, security, knowledge, effect) in extra.items():
    pat = re.compile(r'({"id":"' + re.escape(fid) + r'",.*?)(\s*"tint":)')
    repl = (
        r'\1,"energy":%d,"stress":%d,"immune":%d,"security":%d,"knowledge":%d,"effect":"%s"\2'
        % (energy, stress, immune, security, knowledge, effect)
    )
    text, n = pat.subn(repl, text, count=1)
    if n != 1:
        raise SystemExit(f"未匹配: {fid}")

path.write_text(text, encoding="utf-8")
print("已写入 24 种食物的成长属性")
