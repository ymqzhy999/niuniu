"""把食物图标底板统一成商店纸卡颜色，消除方形色差。

不抠背景，只把靠近底色的像素渐隐到 CARD 色；纸影会自然过渡。
用法：python tools/normalize_food_bg.py assets/paper/foo.png ...
输出：原地覆盖（先备份到 assets/paper/_icon_backup/）。
"""
import sys
from pathlib import Path
from PIL import Image, ImageChops, ImageFilter

CARD = (255, 251, 242)  # mobile_ui.gd 的 CARD 色 #FFFBF2


def corners_bg(im: Image.Image):
    w, h = im.size
    pts = [(3, 3), (w - 4, 3), (3, h - 4), (w - 4, h - 4)]
    vals = [im.getpixel(p) for p in pts]
    return tuple(sum(v[i] for v in vals) // len(vals) for i in range(3))


def normalize(src: Path) -> None:
    im = Image.open(src).convert("RGB")
    bg = corners_bg(im)
    diff = ImageChops.difference(im, Image.new("RGB", im.size, bg))
    lum = diff.convert("L")

    def alpha(p: int) -> int:
        if p <= 5:
            return 0
        if p >= 20:
            return 255
        return int((p - 5) / 15 * 255)

    mask = lum.point(alpha).filter(ImageFilter.GaussianBlur(1.0))
    card = Image.new("RGB", im.size, CARD)
    out = Image.composite(im, card, mask)
    out.save(src, "PNG", optimize=True)
    print(f"{src.name}: 底板 {bg} -> {CARD}")


def main() -> None:
    if len(sys.argv) < 2:
        raise SystemExit("缺少输入文件")
    backup = Path(sys.argv[1]).parent / "_icon_backup"
    backup.mkdir(exist_ok=True)
    for arg in sys.argv[1:]:
        src = Path(arg)
        dst = backup / src.name
        if not dst.exists():
            dst.write_bytes(src.read_bytes())
        normalize(src)


if __name__ == "__main__":
    main()
