"""Draws the flat patterns the UI renders use (paper with cross-stitch bands, the album's linen cover).

Run before tools/blender/render_ui.py: audio_gen/.venv-chatterbox/bin/python -I tools/paint_ui_cloth.py
Writes build/art/ui/{paper,cover,page,linen,sky,question,ukraine,england}.png and matching *_height.png. All drawn here, no outside sources.
"""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "build", "art", "ui")
RED, INK = (176, 32, 38), (44, 36, 40)


def motif():
    """One 12-cross repeat, 13 rows: a filled diamond with a dark heart, half diamonds between."""
    rows = []
    for y in range(-6, 7):
        row = ""
        for x in range(-6, 6):
            near, far = abs(x) + abs(y), 6 - abs(x) + abs(y)
            if abs(y) == 6 or near in (3, 4):
                row += "r"
            elif near <= 1 or (far <= 1 and abs(y) < 5):
                row += "k"
            else:
                row += "."
        rows.append(row)
    return rows


MOTIF = motif()


def fibres(h, w, rng, long=9.0, short=0.8):
    n = gaussian_filter(rng.standard_normal((h, w)), (short, long)) + gaussian_filter(rng.standard_normal((h, w)), (long, short))
    return n / n.std()


def band(rgb, height, x, y, width, cell):
    """Cross-stitch: every cross is two threads with a light top and a dark edge."""
    columns = int(width // cell)
    x += int(width - columns * cell) // 2
    t = np.linspace(-1, 1, cell)
    gx, gy = np.meshgrid(t, t)
    a = np.clip(1 - np.abs(gx - gy) / 0.62, 0, 1) * (np.maximum(abs(gx), abs(gy)) < 0.94)
    b = np.clip(1 - np.abs(gx + gy) / 0.62, 0, 1) * (np.maximum(abs(gx), abs(gy)) < 0.94)
    thread = np.maximum(a * 0.85, b)
    for row, line in enumerate(MOTIF):
        for col in range(columns):
            kind = line[(col - columns // 2 + 6) % 12]
            if kind == ".":
                continue
            ys, xs = slice(y + row * cell, y + (row + 1) * cell), slice(x + col * cell, x + (col + 1) * cell)
            cover = np.clip(thread * 3, 0, 1)[..., None]
            ink = np.array(RED if kind == "r" else INK) * (0.72 + 0.4 * thread[..., None])
            rgb[ys, xs] = rgb[ys, xs] * (1 - cover) + ink * cover
            height[ys, xs] += thread * 0.5


QUESTION = [
    "...rrrrr...",
    "..rrrrrrr..",
    ".rrr...rrr.",
    ".rr.....rr.",
    "........rr.",
    ".......rrr.",
    "......rrr..",
    ".....rrr...",
    "....rrr....",
    "....rr.....",
    "...........",
    "....rr.....",
    "....rr.....",
]


def stitches(rgb, height, x, y, cell, rows, inks):
    """Free cross-stitch: rows of letters, each letter an ink (a dot is bare cloth)."""
    t = np.linspace(-1, 1, cell)
    gx, gy = np.meshgrid(t, t)
    square = np.maximum(abs(gx), abs(gy)) < 0.94
    thread = np.maximum(np.clip(1 - np.abs(gx - gy) / 0.62, 0, 1) * 0.85, np.clip(1 - np.abs(gx + gy) / 0.62, 0, 1)) * square
    for row, line in enumerate(rows):
        for col, kind in enumerate(line):
            if kind == ".":
                continue
            ys, xs = slice(y + row * cell, y + (row + 1) * cell), slice(x + col * cell, x + (col + 1) * cell)
            cover = np.clip(thread * 3, 0, 1)[..., None]
            rgb[ys, xs] = rgb[ys, xs] * (1 - cover) + np.array(inks[kind]) * (0.72 + 0.4 * thread[..., None]) * cover
            height[ys, xs] += thread * 0.5


def cloth(h, w, color, rng, thread=6):
    """Plain woven linen of one colour."""
    yy, xx = np.mgrid[0:h, 0:w]
    a, b = np.pi / (thread / 2), np.pi / thread
    weave = 0.5 + 0.25 * np.sin(xx * a) * np.sign(np.sin(yy * b)) + 0.25 * np.sin(yy * a) * np.sign(np.sin(xx * b))
    rgb = np.ones((h, w, 3)) * color * (0.86 + 0.2 * weave + 0.05 * fibres(h, w, rng, 14, 0.7))[..., None]
    return rgb, 0.25 + weave * 0.12


def save(name, rgb, height):
    Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).save(os.path.join(OUT, name + ".png"))
    Image.fromarray((np.clip(height, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, name + "_height.png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    rng = np.random.default_rng(4)
    # Paper, 2 px per screen pixel (card 1160 x 610); the bands sit above and below the words.
    h, w = 1220, 2320
    grain = fibres(h, w, rng)
    blot = gaussian_filter(rng.standard_normal((h, w)), 90)
    blot /= blot.std()
    rgb = np.ones((h, w, 3)) * (252, 243, 224) + (grain * 2.2 + blot * 2.6)[..., None] * (1, 1.05, 1.3)
    height = 0.3 + grain * 0.03
    for y in (100, 1220 - 100 - 13 * 6):
        band(rgb, height, 1556, y, 676, 6)
    save("paper", rgb, height)
    # Linen cover, 800 x 1040.
    h, w = 1040, 800
    yy, xx = np.mgrid[0:h, 0:w]
    weave = 0.5 + 0.25 * np.sin(xx * np.pi / 3) * np.sign(np.sin(yy * np.pi / 6)) + 0.25 * np.sin(yy * np.pi / 3) * np.sign(np.sin(xx * np.pi / 6))
    grain = fibres(h, w, rng, 14, 0.7)
    rgb = np.ones((h, w, 3)) * (44, 104, 172) * (0.86 + 0.2 * weave + 0.05 * grain)[..., None]
    height = 0.25 + weave * 0.12
    cream = np.array((247, 236, 212)) * (0.88 + 0.16 * weave[760:960] + 0.03 * grain[760:960])[..., None]
    rgb[760:960] = cream
    band(rgb, height, 0, 775, 800, 13)
    save("cover", rgb, height)
    # One page of the open album, 1000 x 1160, with a band at its foot.
    h, w = 1160, 1000
    grain = fibres(h, w, rng)
    blot = gaussian_filter(rng.standard_normal((h, w)), 90)
    rgb = np.ones((h, w, 3)) * (252, 243, 224) + (grain * 2.2 + blot / blot.std() * 2.6)[..., None] * (1, 1.05, 1.3)
    height = 0.3 + grain * 0.03
    band(rgb, height, 90, 1040, 820, 6)
    save("page", rgb, height)
    save("linen", *cloth(512, 512, (44, 104, 172), rng))
    save("cream", *cloth(512, 512, (240, 228, 202), rng))
    save("gold", *cloth(512, 512, (238, 178, 62), rng))
    # A door card, 760 x 920: cream linen, a band above and below, a stitched question mark.
    rgb, height = cloth(920, 760, (247, 236, 212), rng)
    for y in (70, 920 - 70 - 13 * 9):
        band(rgb, height, 60, y, 640, 9)
    stitches(rgb, height, (760 - 11 * 32) // 2, (920 - 13 * 32) // 2, 32, QUESTION, {"r": (30, 84, 150)})
    save("question", rgb, height)
    # The countries in an embroidery hoop, 512 x 512: every cross in the flag's colours.
    n = 42
    ua = [("b" if y < n // 2 else "y") * n for y in range(n)]
    en = ["".join("r" if abs(x - (n - 1) / 2) < 4 or abs(y - (n - 1) / 2) < 4 else "w" for x in range(n)) for y in range(n)]
    inks = {"b": (40, 104, 200), "y": (250, 204, 40), "r": (196, 30, 44), "w": (250, 246, 236)}
    for name, rows in (("ukraine", ua), ("england", en)):
        rgb, height = cloth(512, 512, (240, 228, 202), rng)
        for row, line in enumerate(rows):
            for col, kind in enumerate(line):
                rgb[4 + row * 12 : 16 + row * 12, 4 + col * 12 : 16 + col * 12] *= np.array(inks[kind]) * 0.92 / np.array((240, 228, 202))
        stitches(rgb, height, 4, 4, 12, rows, inks)
        save(name, rgb, height)


main()
