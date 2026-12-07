"""把生成的食物大图裁成 256 方形纸艺图标。

用法：python tools/trim_food_icons.py assets/paper/foo_raw.png ...
输出：同目录 foo.png（去掉大片空白背景，保留纸影）。
"""
import sys
from pathlib import Path
from PIL import Image, ImageChops


def background(im: Image.Image):
    w, h = im.size
    pts = [(3, 3), (w - 4, 3), (3, h - 4), (w - 4, h - 4)]
    vals = [im.getpixel(p) for p in pts]
    return tuple(sum(v[i] for v in vals) // len(vals) for i in range(3))


def trim_one(src: Path, dst: Path, size: int = 256) -> None:
    im = Image.open(src).convert("RGB")
    bg = background(im)
    diff = ImageChops.difference(im, Image.new("RGB", im.size, bg))
    mask = diff.convert("L").point(lambda p: 255 if p > 8 else 0)
    bbox = mask.getbbox()
    if bbox is None:
        bbox = (0, 0, im.width, im.height)
    cx = (bbox[0] + bbox[2]) / 2
    cy = (bbox[1] + bbox[3]) / 2
    side = max(bbox[2] - bbox[0], bbox[3] - bbox[1])
    side = int(side * 1.16)
    side = max(side, 32)
    side = min(side, min(im.width, im.height))
    left = int(round(cx - side / 2))
    top = int(round(cy - side / 2))
    left = max(0, min(left, im.width - side))
    top = max(0, min(top, im.height - side))
    if 0 <= left <= im.width - side and 0 <= top <= im.height - side:
        canvas = im.crop((left, top, left + side, top + side))
    else:
        canvas = Image.new("RGB", (side, side), bg)
        # 只有裁切框超出原图时才补背景
        sx0, sy0 = max(0, left), max(0, top)
        sx1, sy1 = min(im.width, left + side), min(im.height, top + side)
        if sx1 > sx0 and sy1 > sy0:
            piece = im.crop((sx0, sy0, sx1, sy1))
            canvas.paste(piece, (sx0 - left, sy0 - top))
    canvas.resize((size, size), Image.LANCZOS).save(dst, "PNG", optimize=True)
    print(f"{dst.name}: {im.size} -> {dst.stat().st_size} bytes")


def main() -> None:
    if len(sys.argv) < 2:
        raise SystemExit("缺少输入文件")
    for arg in sys.argv[1:]:
        src = Path(arg)
        dst = src.with_name(src.name.replace("_raw", ""))
        trim_one(src, dst)


if __name__ == "__main__":
    main()
