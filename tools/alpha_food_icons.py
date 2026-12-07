"""把食物图标里与边缘连通的浅色背景变成透明，保留纸艺主体和纸影。

只用本地规则，不调用云端服务。输出原地覆盖，原图备份到 _alpha_backup/。
用法：python tools/alpha_food_icons.py assets/paper/foo.png ...
"""
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter


def is_bg(rgb: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    lo = np.minimum(np.minimum(r, g), b)
    hi = np.maximum(np.maximum(r, g), b)
    light = (lo > 188) & ((hi - lo) < 30)
    return (alpha < 12) | light


def flood_from_border(candidate: np.ndarray) -> np.ndarray:
    h, w = candidate.shape
    bg = np.zeros_like(candidate, dtype=bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if candidate[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if candidate[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and candidate[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))
    return bg


def process(src: Path, dst: Path) -> None:
    im = Image.open(src).convert("RGBA")
    arr = np.array(im)
    rgb = arr[:, :, :3].astype(np.int16)
    alpha = arr[:, :, 3]
    candidate = is_bg(rgb, alpha)
    bg = flood_from_border(candidate)
    out_alpha = np.where(bg, 0, 255).astype(np.uint8)
    out_alpha = np.array(Image.fromarray(out_alpha).filter(ImageFilter.GaussianBlur(1.0)))
    # 原图本身透明的地方保持透明
    out_alpha = np.minimum(out_alpha, np.where(alpha < 12, 0, 255)).astype(np.uint8)
    out = np.dstack([arr[:, :, :3], out_alpha])
    Image.fromarray(out, "RGBA").save(dst, "PNG", optimize=True)
    print(f"{dst.name}: 透明背景 {int(bg.sum())} px")


def main() -> None:
    if len(sys.argv) < 2:
        raise SystemExit("缺少输入文件")
    backup = Path(sys.argv[1]).parent / "_alpha_backup"
    backup.mkdir(exist_ok=True)
    for arg in sys.argv[1:]:
        src = Path(arg)
        dst = backup / src.name
        if not dst.exists():
            dst.write_bytes(src.read_bytes())
        process(src, src)


if __name__ == "__main__":
    main()
