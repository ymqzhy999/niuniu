# -*- coding: utf-8 -*-
import math
from PIL import Image, ImageDraw

S = 4
W = 128 * S
img = Image.new('RGBA', (W, W), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
cx = cy = W // 2

def ell(cx0, cy0, rx, ry, color):
    d.ellipse([cx0 - rx, cy0 - ry, cx0 + rx, cy0 + ry], fill=color)

# 叶子
for i in range(16):
    a = 2 * math.pi * i / 16 + math.pi / 16
    x = cx + math.cos(a) * 58 * S
    y = cy + math.sin(a) * 58 * S
    ell(x, y, 7 * S, 3.2 * S, (126, 196, 132, 255))
    ell(x, y, 12 * S, 1.4 * S, (150, 214, 150, 220))

# 花朵
for i in range(16):
    a = 2 * math.pi * i / 16
    x = cx + math.cos(a) * 54 * S
    y = cy + math.sin(a) * 54 * S
    pink = (255, 183, 207, 255) if i % 2 == 0 else (255, 245, 249, 255)
    for k in range(5):
        b = 2 * math.pi * k / 5 - math.pi / 2
        px = x + math.cos(b) * 5.2 * S
        py = y + math.sin(b) * 5.2 * S
        ell(px, py, 4.6 * S, 4.6 * S, pink)
    ell(x, y, 2.8 * S, 2.8 * S, (255, 214, 107, 255))

# 上方小蝴蝶结
ell(cx - 12 * S, 10 * S, 10 * S, 6 * S, (255, 143, 177, 255))
ell(cx + 12 * S, 10 * S, 10 * S, 6 * S, (255, 143, 177, 255))
ell(cx, 10 * S, 4 * S, 4 * S, (255, 214, 107, 255))

img = img.resize((128, 128), Image.LANCZOS)
img.save(r'F:\新建游戏项目\ui_wreath.png')
print('saved', img.size)
