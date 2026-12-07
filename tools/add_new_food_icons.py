from pathlib import Path
import re

p = Path(r"F:\牛牛手机版\scripts\mobile\food_db.gd")
t = p.read_text(encoding="utf-8")
icons = {
    "chocolate": "chocolate.png",
    "icecream": "icecream.png",
    "marshmallow": "marshmallow.png",
    "americano": "americano.png",
    "cocoa": "cocoa.png",
    "egg": "egg.png",
    "chicken": "chicken.png",
    "fish": "fish.png",
    "chips": "chips.png",
    "spicy_strip": "spicy_strip.png",
    "nuts": "nuts.png",
}
for fid, name in icons.items():
    pat = re.compile(r'({"id":"' + re.escape(fid) + r'",.*?"icon":")(")(.*?)(")')
    t, n = pat.subn(lambda m: m.group(1) + m.group(2) + "res://assets/paper/" + name + m.group(4), t, count=1)
    if n != 1:
        raise SystemExit(f"未匹配: {fid}")
p.write_text(t, encoding="utf-8")
print("已接入 11 张新图标")
