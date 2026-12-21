"""Compares a rendered front view with the drawing: overlay picture and widths in numbers.
usage: python compare_outline.py drawing.png front.png out.png"""
import sys

import numpy as np
from PIL import Image, ImageDraw

drawing, render, out = sys.argv[1:4]
a = np.array(Image.open(drawing).convert("RGB")).astype(int)
want = np.abs(a - a[4, 4]).max(2) > 14
# Pale cloth looks like the background: everything the background can't reach is the figure.
gap = Image.fromarray(np.where(want, 0, 255).astype(np.uint8)).copy()
ImageDraw.floodfill(gap, (0, 0), 128)
want = np.array(gap) != 128
r = Image.open(render).convert("RGBA").resize((1200, 1600))
have = np.array(r)[:, :, 3] > 110
print(f"overlap {100 * (want & have).sum() / (want | have).sum():.1f}%  area {100 * have.sum() / want.sum() - 100:+.1f}%")
for name, m in (("drawing", want), ("model", have)):
    y, x = np.where(m)
    print(f"{name:8} top {y.min()} bottom {y.max()} left {x.min()} right {x.max()} high {y.max() - y.min()} wide {x.max() - x.min()}")
worst = []
for y in range(110, 1520, 30):
    w, h = np.where(want[y])[0], np.where(have[y])[0]
    if len(w) and len(h):
        worst.append((y, w.min() - 600, h.min() - 600, w.max() - 600, h.max() - 600))
print("  y: left want/have, right want/have, width off")
for y, a0, b0, a1, b1 in worst:
    off = 100 * ((b1 - b0) / (a1 - a0) - 1)
    print(f"{y:5} {a0:5}/{b0:5} {a1:5}/{b1:5} {off:+6.1f}% {'<<' if abs(off) > 5 else ''}")
pic = np.full((*want.shape, 3), 235, np.uint8)
pic[want & have] = (150, 160, 170)
pic[want & ~have] = (60, 110, 240)
pic[~want & have] = (240, 90, 60)
Image.fromarray(pic).save(out)
