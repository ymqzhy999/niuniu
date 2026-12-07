from pathlib import Path
import re

p = Path(r"F:\牛牛手机版\scripts\mobile\food_db.gd")
t = p.read_text(encoding="utf-8")
t = t.replace(",,", ",")
t = re.sub(r'("effect":"[^"]+")\s*("tint":)', r"\1,\2", t)
p.write_text(t, encoding="utf-8")
print("fixed")
print(p.read_text(encoding="utf-8").splitlines()[12])
