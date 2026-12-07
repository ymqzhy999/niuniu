# -*- coding: utf-8 -*-
from PIL import Image, ImageDraw

W, H = 900, 1200
R = 46

def hexc(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i+2], 16) for i in (0, 2, 4))

def make(name, top, mid, bot, border):
    top, mid, bot, border = map(hexc, (top, mid, bot, border))
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    px = img.load()
    for y in range(H):
        t = y / (H - 1)
        if t < 0.55:
            k = t / 0.55
            c = tuple(int(top[i] + (mid[i] - top[i]) * k) for i in range(3))
        else:
            k = (t - 0.55) / 0.45
            c = tuple(int(mid[i] + (bot[i] - mid[i]) * k) for i in range(3))
        for x in range(W):
            px[x, y] = c + (255,)
    mask = Image.new('L', (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, H - 1], radius=R, fill=255)
    img.putalpha(mask)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([1, 1, W - 2, H - 2], radius=R, outline=border + (255,), width=4)
    img.save(r'F:\新建游戏项目\ui_chat_card_%s.png' % name)
    print(name, img.size)

make('cream', '#fff8f2', '#fffdf8', '#fff1e6', '#ffd8d2')
make('berry', '#fff3f8', '#fffbfe', '#ffe9f3', '#ffc7dd')
make('midnight', '#1c2230', '#212838', '#161c27', '#3b4357')
