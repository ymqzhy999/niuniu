from pathlib import Path
import re

p = Path(r"F:\牛牛手机版\scripts\mobile\food_db.gd")
t = p.read_text(encoding="utf-8")
t, n = re.subn(
    r'"icon":""(res://assets/paper/[^"]+)"emoji"',
    r'"icon":"\1","emoji"',
    t,
)
p.write_text(t, encoding="utf-8")
print("修复行数", n)
