#!/usr/bin/env python3
"""Turn downloaded CC0 scans into the game's shared material sets (developer tool).

First fetch the sources with tools/fetch_cc0.py (ids in SETS and LEAVES), then, with any Python that has
Pillow and numpy:  python3 -I tools/prepare_textures.py [set ...]

Writes assets/materials/<set>/{albedo,normal,orm}.jpg and the leaf atlas, plus Godot import settings
(VRAM compression, mipmaps, normal maps flagged). Existing .import files are left alone.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "build" / "downloads"
OUT = ROOT / "assets" / "materials"

# name: (Poly Haven id, albedo/normal size, colour treatment)
SETS = {
    "meadow": ("leafy_grass", 2048, "meadow"),
    "road_dust": ("dirt_floor", 2048, "road"),
    "road_stones": ("brown_mud_dry", 1024, "road"),
    "whitewash": ("clay_plaster", 1024, "whitewash"),
    "thatch": ("reed_roof_04", 2048, "thatch"),
    "wood": ("brown_planks_03", 1024, "wood"),
    "bark": ("bark_brown_02", 1024, "bark"),
    "brick": ("red_brick_03", 2048, "brick"),
    "slate": ("roof_slates_03", 2048, "slate"),
    "asphalt": ("asphalt_04", 1024, "asphalt"),
    "paving": ("concrete_pavement", 2048, "paving"),
    "ashlar": ("sandstone_blocks_05", 1024, "ashlar"),
}
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="{source}"

[params]

compress/mode=2
compress/high_quality={hq}
compress/normal_map={normal}
mipmaps/generate=true
roughness/mode=0
process/fix_alpha_border={alpha}
detect_3d/compress_to=0
"""


def load(path, size=None):
    image = Image.open(path).convert("RGB")
    if size and image.size != (size, size):
        image = image.resize((size, size), Image.LANCZOS)
    return np.asarray(image, np.float32) / 255.0


def save(array, path, normal=False, alpha=False):
    path.parent.mkdir(parents=True, exist_ok=True)
    image = Image.fromarray((np.clip(array, 0, 1) * 255 + 0.5).astype(np.uint8))
    image.save(path, **({} if path.suffix == ".png" else {"quality": 90, "subsampling": 0}))
    settings = path.with_name(path.name + ".import")
    if not settings.exists():
        settings.write_text(IMPORT.format(
            source="res://" + str(path.relative_to(ROOT)), normal=1 if normal else 2,
            hq="false", alpha="true" if alpha else "false"))



def cloth():
    """Plain cotton twill, drawn here (no scan): 16 threads each way on a tile that repeats."""
    n, threads = 512, 16
    y, x = np.mgrid[0:n, 0:n] / n * threads
    over = ((np.floor(x) + np.floor(y)) % 3) < 2  # the warp lies over two, under one
    warp = 1 - (2 * (x % 1) - 1) ** 2
    weft = 1 - (2 * (y % 1) - 1) ** 2
    along = np.where(over, 0.75 + 0.25 * np.sin(np.pi * (y % 1)), 0.75 + 0.25 * np.sin(np.pi * (x % 1)))
    height = np.where(over, warp, weft * 0.85) * along
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 3.0
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 3.0
    normal = np.dstack([-dx, dy, np.ones_like(dx)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    folder = OUT / "cloth"
    save(np.repeat((0.82 + 0.18 * height)[..., None], 3, 2), folder / "albedo.jpg")
    save(normal * 0.5 + 0.5, folder / "normal.jpg", normal=True)
    save(np.dstack([0.6 + 0.4 * height, np.full_like(height, 0.88), np.zeros_like(height)]), folder / "orm.jpg")


def luma(a):
    return a @ np.array([0.3, 0.59, 0.11], np.float32)


def flatten(a, keep=0.35, radius=0.12):
    """Take out big light and dark patches, which show up as tiling."""
    blur = Image.fromarray((luma(a) * 255).astype(np.uint8))
    n = blur.width
    tiled = Image.new("L", (n * 3, n * 3))
    for x in range(3):
        for y in range(3):
            tiled.paste(blur, (x * n, y * n))
    small = tiled.resize((384, 384)).filter(ImageFilter.GaussianBlur(128 * radius)).resize((n * 3, n * 3), Image.BICUBIC)
    low = np.asarray(small.crop((n, n, 2 * n, 2 * n)), np.float32) / 255.0
    return a * ((low.mean() / np.maximum(low, 0.02)) ** (1 - keep))[..., None]


def tone(a, how):
    grey = luma(a)[..., None]
    if how == "meadow":
        a = flatten(a)
        green = np.clip((a[..., 1:2] - a[..., 0:1]) * 6 + 0.45, 0, 1)
        a = a * green + (luma(a)[..., None] * np.array([0.80, 0.98, 0.46])) * (1 - green)
        return a * np.array([0.88, 0.92, 0.66])
    if how == "road":
        return flatten(a, 0.25)
    if how == "whitewash":
        return np.clip(0.80 + (grey - grey.mean()) * 1.4, 0, 1) * np.array([1.0, 0.985, 0.95])
    if how == "thatch":
        return flatten(a, 0.5) * np.array([1.12, 1.0, 0.80])
    if how == "wood":
        return (a * 0.6 + grey * 0.4) * np.array([1.18, 1.0, 0.80]) * 1.1
    if how == "bark":
        return (flatten(a, 0.3) * 0.55 + grey * 0.45) * np.array([1.02, 0.95, 0.84])
    if how == "brick":
        return flatten(a, 0.5) * np.array([1.16, 0.98, 0.86])
    if how == "slate":
        return (flatten(a, 0.4) * 0.6 + grey * 0.4) * np.array([0.88, 0.94, 1.06])
    if how == "asphalt":
        return flatten(grey * np.array([0.52, 0.525, 0.54]), 0.4)
    if how == "paving":
        return flatten(a, 0.2) * np.array([1.38, 1.36, 1.30])
    if how == "ashlar":
        return flatten(a, 0.5) * 0.92
    return a


def cut_top(a, top, blend=0.12):
    """Drop the ridge strip at the top of the thatch scan and make what is left tile vertically."""
    n = a.shape[0]
    a = a[int(n * top):]
    b = int(a.shape[0] * blend)
    ramp = np.linspace(0, 1, b, dtype=np.float32)[:, None, None]
    head, body = a[:b], a[b:].copy()
    body[-b:] = body[-b:] * (1 - ramp) + head * ramp
    image = Image.fromarray((np.clip(body, 0, 1) * 255).astype(np.uint8)).resize((n, n), Image.LANCZOS)
    return np.asarray(image, np.float32) / 255.0


def make_set(name):
    source, size, how = SETS[name]
    folder = SRC / source
    maps = {role: load(folder / f"{source}_{role}_2k.jpg") for role in ("diff", "nor_gl", "arm")}
    if how in ("thatch", "slate"):
        maps = {role: cut_top(a, 0.09) for role, a in maps.items()}
    for role, file, px in (("diff", "albedo", size), ("nor_gl", "normal", size), ("arm", "orm", 1024)):
        a = tone(maps[role], how) if role == "diff" else maps[role]
        image = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((px, px), Image.LANCZOS)
        save(np.asarray(image, np.float32) / 255.0, OUT / name / f"{file}.jpg", normal=role == "nor_gl")
    print("set", name)


# Leaf outlines in the scan, as fractions of the sheet: x0, y0, x1, y1 (stalk at the bottom).
LEAVES = [(0.0, 0.0, 0.155, 0.415), (0.155, 0.0, 0.345, 0.405), (0.505, 0.03, 0.64, 0.375),
          (0.665, 0.0, 0.83, 0.425), (0.0, 0.615, 0.19, 1.0), (0.2, 0.57, 0.365, 1.0), (0.405, 0.595, 0.575, 1.0)]


def leaf_atlas(tile=512, seed=4):
    """Four twigs of scanned leaves (2 x 2): albedo with alpha, and normals turned with each leaf."""
    folder = SRC / "island_leaves"
    colour = Image.open(folder / "island_tree_01_leaves_diff_2k.png").convert("RGB")
    alpha = Image.open(folder / "island_tree_01_leaves_alpha_2k.png").convert("L")
    normal = Image.open(folder / "island_tree_01_leaves_nor_gl_2k.png").convert("RGB")
    n = colour.width
    rng = np.random.default_rng(seed)
    leaves = []
    for box in LEAVES:
        crop = tuple(int(v * n) for v in box)
        leaves.append((colour.crop(crop), alpha.crop(crop).filter(ImageFilter.MinFilter(9)), normal.crop(crop)))
    big = tile * 2
    sheet = np.zeros((big * 2, big * 2, 4), np.float32)
    bumps = np.zeros((big * 2, big * 2, 3), np.float32) + np.array([0.5, 0.5, 1.0], np.float32)
    for t in range(4):
        base = np.zeros((big, big, 3), np.float32) + np.array([0.16, 0.24, 0.06], np.float32)
        cover = np.zeros((big, big), np.float32)
        bump = np.zeros((big, big, 3), np.float32) + np.array([0.5, 0.5, 1.0], np.float32)
        # A forked twig from the bottom middle; leaves alternate along each fork.
        spots = []
        for fork in range(5):
            lean = (fork - 2) * 0.34 + rng.uniform(-0.1, 0.1)
            reach = rng.uniform(0.60, 0.80) * (1 - 0.13 * abs(fork - 2))
            for k in range(7):
                u = (k + 1) / 7
                bend = lean * (0.6 + 0.6 * u)
                spots.append((0.5 + math.sin(bend) * reach * u, 0.94 - math.cos(bend) * reach * u,
                              bend + (0.75 if k % 2 else -0.75) * (1 - 0.6 * u) + rng.uniform(-0.25, 0.25), u))
        rng.shuffle(spots)
        for x, y, angle, u in spots:
            c, m, b = leaves[rng.integers(len(leaves))]
            height = big * rng.uniform(0.21, 0.29)
            scale = height / c.height
            wide = (max(2, int(c.width * scale)), int(height))
            pad = int(height * 1.15)
            turned = []
            for part, fill in ((c, 0), (m, 0), (b, (128, 128, 255))):
                canvas = Image.new(part.mode, (pad * 2, pad * 2), fill)
                canvas.paste(part.resize(wide, Image.LANCZOS), (pad - wide[0] // 2, pad - wide[1]))
                turned.append(np.asarray(canvas.rotate(-math.degrees(angle), Image.BICUBIC), np.float32) / 255.0)
            c2, m2, b2 = turned
            nx, ny = b2[..., 0] - 0.5, b2[..., 1] - 0.5
            ca, sa = math.cos(-angle), math.sin(-angle)
            b2 = np.stack([nx * ca - ny * sa + 0.5, nx * sa + ny * ca + 0.5, b2[..., 2]], -1)
            x0, y0 = int(x * big) - pad, int(y * big) - pad
            sx0, sy0 = max(0, -x0), max(0, -y0)
            sx1, sy1 = min(pad * 2, big - x0), min(pad * 2, big - y0)
            if sx1 <= sx0 or sy1 <= sy0:
                continue
            at = (slice(y0 + sy0, y0 + sy1), slice(x0 + sx0, x0 + sx1))
            cut = (slice(sy0, sy1), slice(sx0, sx1))
            a = m2[cut]
            leaf = luma(c2[cut])[..., None] * np.array([0.88, 1.16, 0.42]) * 0.75 + c2[cut] * 0.25
            leaf = leaf * rng.uniform(0.82, 1.22) * np.array([rng.uniform(0.9, 1.12), 1.0, rng.uniform(0.8, 1.1)])
            # Leaves underneath sit in the shade of the ones on top.
            shade = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(14)), np.float32) / 255
            base[at] *= (1 - 0.35 * shade * (1 - a))[..., None]
            base[at] = base[at] * (1 - a[..., None]) + leaf * a[..., None]
            bump[at] = bump[at] * (1 - a[..., None]) + b2[cut] * a[..., None]
            cover[at] = np.maximum(cover[at], a)
        where = (slice((t // 2) * big, (t // 2 + 1) * big), slice((t % 2) * big, (t % 2 + 1) * big))
        sheet[where] = np.dstack([base, cover])
        bumps[where] = bump
    px = (tile * 2, tile * 2)
    rgba = Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8), "RGBA").resize(px, Image.LANCZOS)
    save(np.asarray(rgba, np.float32) / 255, OUT / "leaves" / "albedo.png", alpha=True)
    flat = Image.fromarray((np.clip(bumps, 0, 1) * 255).astype(np.uint8)).resize(px, Image.LANCZOS)
    save(np.asarray(flat, np.float32) / 255, OUT / "leaves" / "normal.png", normal=True)
    print("set leaves")


if __name__ == "__main__":
    for wanted in sys.argv[1:] or [*SETS, "leaves"]:
        leaf_atlas() if wanted == "leaves" else make_set(wanted)
