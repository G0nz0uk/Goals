"""Measures a screen of the original from a WinUAE capture (reference/ frames or captures).

    python measure_screen.py <capture.png> [min_pixels]

Converts the capture to Amiga pixels (320x256: x / 3, y / 2.8125 inside the window border) and
prints every flat-colour region larger than min_pixels as colour, OCS value and rectangle.
Run with the v1 venv (needs Pillow). Read-only.
"""
import sys
from collections import defaultdict
from PIL import Image

W, H = 320, 256


def amiga_grid(path):
    im = Image.open(path).convert('RGB')
    if im.size == (976, 782):           # whole WinUAE window: strip the title bar and border
        im = im.crop((8, 32, 968, 752))
    sx, sy = im.size[0] / W, im.size[1] / H
    px = im.load()
    return [[px[int(x * sx + sx / 2), int(y * sy + sy / 2)] for x in range(W)] for y in range(H)]


def regions(grid, min_pixels):
    seen = [[False] * W for _ in range(H)]
    out = []
    for y in range(H):
        for x in range(W):
            if seen[y][x]:
                continue
            colour = grid[y][x]
            stack = [(x, y)]
            seen[y][x] = True
            xs, ys = [], []
            while stack:
                a, b = stack.pop()
                xs.append(a)
                ys.append(b)
                for c, d in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                    if 0 <= c < W and 0 <= d < H and not seen[d][c] and grid[d][c] == colour:
                        seen[d][c] = True
                        stack.append((c, d))
            if len(xs) >= min_pixels:
                out.append((colour, min(xs), min(ys), max(xs) - min(xs) + 1, max(ys) - min(ys) + 1, len(xs)))
    return out


def ocs(c):
    return '$%x%x%x' % tuple(v // 17 for v in c)


def main():
    grid = amiga_grid(sys.argv[1])
    min_pixels = int(sys.argv[2]) if len(sys.argv) > 2 else 150
    for colour, x, y, w, h, n in sorted(regions(grid, min_pixels), key=lambda r: (r[2], r[1])):
        print(f'{ocs(colour)} {colour} x={x} y={y} w={w} h={h} ({n} px)')


if __name__ == '__main__':
    main()
