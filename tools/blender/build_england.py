"""Builds the English town's realistic models (docs/architecture-map.md) and exports them to
assets/models/village, like build_village.py, whose Builder it uses. Fronts face +Y, metres, z up.

  Blender --background --factory-startup --python tools/blender/build_england.py -- [name ...] [--preview]
"""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_village as bv  # noqa: E402
from build_village import Builder, fbm  # noqa: E402
import village_car as vc  # noqa: E402

ONE = (1.0, 1.0, 1.0)
FONT = os.path.join(bv.ROOT, "assets", "fonts", "nunito", "Nunito.ttf")


def grey(k):
    return (k, k, k)


def lathe(b, profile, material, at=(0, 0, 0), n=24, tone=None):
    """A turned shape: profile is [(radius, height)] from bottom to top. Sharp corners: repeat the point."""
    rows, run = [], 0.0
    for i, (r, z) in enumerate(profile):
        if i:
            run += math.dist(profile[i - 1], (r, z))
        ring = [b.vert((at[0] + math.cos(math.tau * k / n) * r, at[1] + math.sin(math.tau * k / n) * r, at[2] + z), tone(z) if tone else ONE) for k in range(n)]
        rows.append((ring, run, max(r, 0.05)))
    for i in range(len(rows) - 1):
        if profile[i] == profile[i + 1]:
            continue
        (r0, v0, w0), (r1, v1, w1) = rows[i], rows[i + 1]
        around = math.tau * max(w0, w1)
        for k in range(n):
            m = (k + 1) % n
            b.face((r0[k], r0[m], r1[m], r1[k]), [(k / n * around, v0), ((k + 1) / n * around, v0), ((k + 1) / n * around, v1), (k / n * around, v1)], material)


def quad(b, points, material, uvs=None, col=ONE, smooth=False):
    p = [Vector(q) for q in points]
    if uvs is None:
        side, up = (p[1] - p[0]).length, (p[3] - p[0]).length
        uvs = [(0, 0), (side, 0), (side, up), (0, up)]
    cols = col if isinstance(col, list) else [col] * len(p)
    b.face([b.vert(q, c) for q, c in zip(p, cols)], uvs, material, smooth)


def weather(x, z):
    """Rain splash darkens the foot of a wall, and nothing is one even tone."""
    k = 0.90 + 0.13 * fbm((x * 0.7, z * 0.7, 3.0)) - 0.24 * max(0.0, 1 - z / 0.7)
    return (k, k * 0.985, k * 0.965)


def wall(b, turn, off, x0, x1, z0, z1, holes, material, reveal=0.14, top=None):
    """An upright wall seen from +Y (then turned), cut by holes [(x0, x1, z0, z1)] with deep reveals.
    top(x) gives a sloping upper edge (a gable)."""
    def at(x, z, back=0.0):
        return turn @ Vector((x, off - back, z))

    xs = {x0, x1} | {v for h in holes for v in h[:2]}
    zs = {z0, z1} | {v for h in holes for v in h[2:]}
    for values, low, high in ((xs, x0, x1), (zs, z0, z1)):
        k = low
        while k < high:
            if all(abs(k - v) > 0.25 for v in values):
                values.add(k)
            k += 0.7
    xs, zs = sorted(xs), sorted(zs)
    for i in range(len(xs) - 1):
        for j in range(len(zs) - 1):
            mx, mz = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2
            if any(h[0] < mx < h[1] and h[2] < mz < h[3] for h in holes):
                continue
            corners = [(xs[i + 1], zs[j]), (xs[i], zs[j]), (xs[i], zs[j + 1]), (xs[i + 1], zs[j + 1])]
            quad(b, [at(*c) for c in corners], material, [(-c[0], c[1]) for c in corners], [weather(*c) for c in corners])
    if top:
        steps = 8
        for i in range(steps):
            a, c = x0 + (x1 - x0) * i / steps, x0 + (x1 - x0) * (i + 1) / steps
            corners = [(c, z1), (a, z1), (a, top(a)), (c, top(c))]
            quad(b, [at(*q) for q in corners], material, [(-q[0], q[1]) for q in corners], [weather(*q) for q in corners])
    for hx0, hx1, hz0, hz1 in holes:
        for (ax, az), (cx, cz) in (((hx0, hz0), (hx1, hz0)), ((hx1, hz0), (hx1, hz1)), ((hx1, hz1), (hx0, hz1)), ((hx0, hz1), (hx0, hz0))):
            length = math.dist((ax, az), (cx, cz))
            quad(b, [at(ax, az), at(cx, cz), at(cx, cz, reveal), at(ax, az, reveal)], material, [(0, 0), (length, 0), (length, reveal), (0, reveal)], grey(0.72))


def sash(b, turn, off, x, z, w, h, sill="sandstone", bars=1):
    """A white sash window in a hole of w by h, its middle at x and foot at z, with a stone sill and lintel."""
    def part(cx, y, cz, sx, sy, sz, material, bevel=0.006, col=ONE):
        b.box(turn @ Vector((cx, off + y, cz)), (sx, sy, sz), material, turn, bevel=bevel, col=col)

    mid = z + h / 2
    part(x, -0.135, mid, w, 0.01, h, "glass", 0.001)
    for s in (-1, 1):
        part(x + s * (w / 2 - 0.035), -0.09, mid, 0.07, 0.09, h, "gloss_white")
        part(x + s * w * 0.31, -0.122, mid, w * 0.28, 0.006, h - 0.1, "curtain", 0.001)
    for cz in (z + 0.035, z + h - 0.035):
        part(x, -0.09, cz, w, 0.09, 0.07, "gloss_white")
    part(x, -0.095, mid, w, 0.06, 0.05, "gloss_white")
    for k in range(bars):
        part(x + w * ((k + 1) / (bars + 1) - 0.5), -0.105, mid, 0.025, 0.03, h, "gloss_white", 0.003)
    if sill:
        part(x, 0.03, z - 0.05, w + 0.24, 0.20, 0.10, sill, 0.015, grey(0.96))
        part(x, 0.012, z + h + 0.09, w + 0.30, 0.05, 0.18, sill, 0.012, grey(0.92))


def slope(b, x0, x1, low, high, material="slate", rows=9, cols=8):
    """One side of a pitched roof from the point low (y, z) up to high, laid slate over slate."""
    run = math.dist(low, high)
    lift = Vector((0, high[1] - low[1], low[0] - high[0])).normalized()
    if lift.z < 0:
        lift = -lift
    grid = []
    for j in range(rows + 1):
        t = j / rows
        line = []
        for i in range(cols + 1):
            x = x0 + (x1 - x0) * i / cols
            sag = -0.035 * math.sin(math.pi * i / cols) * math.sin(math.pi * t) + 0.012 * fbm((x, t * 3, 1.0))
            p = Vector((x, low[0] + (high[0] - low[0]) * t, low[1] + (high[1] - low[1]) * t)) + lift * sag
            k = 0.86 + 0.16 * fbm((x * 0.8, t * 2.5, 5.0)) - 0.12 * (1 - t) ** 3
            line.append((b.vert(p, (k, k, k)), (x, run * t)))
        grid.append(line)
    for j in range(rows):
        for i in range(cols):
            ring = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
            if low[0] > high[0]:
                ring = ring[::-1]
            b.face([r[0] for r in ring], [r[1] for r in ring], material)


def chimney(b, x, y, z, high, pots=2):
    b.box((x, y, z + high / 2), (0.46 + 0.26 * pots, 0.52, high), "brick", bevel=0.01, along=2)
    b.box((x, y, z + high - 0.16), (0.56 + 0.26 * pots, 0.62, 0.09), "brick", bevel=0.008, along=2, col=grey(0.85))
    b.box((x, y, z + high + 0.03), (0.60 + 0.26 * pots, 0.66, 0.07), "sandstone", bevel=0.02)
    for k in range(pots):
        px = x + (k - (pots - 1) / 2) * 0.32
        lathe(b, [(0.10, 0), (0.115, 0.05), (0.09, 0.10), (0.085, 0.34), (0.11, 0.38), (0.11, 0.42), (0.075, 0.42), (0.07, 0.30)], "terracotta", (px, y, z + high + 0.06), 14)
        lathe(b, [(0.0, 0), (0.08, 0)], "soot", (px, y, z + high + 0.37), 10)


def letters(root, text, middle, size, material, depth=0.018):
    """A word in raised letters facing +Y."""
    curve = bpy.data.curves.new(text, "FONT")
    curve.font = bpy.data.fonts.load(FONT)
    curve.body, curve.size, curve.extrude = text, size, depth
    curve.align_x, curve.align_y, curve.space_character = "CENTER", "CENTER", 1.12
    curve.resolution_u = 3
    ob = bpy.data.objects.new("Letters", curve)
    bpy.context.collection.objects.link(ob)
    mesh = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    mesh.transform(Matrix.Translation(Vector(middle)) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "X"))
    mesh.materials.clear()
    mesh.materials.append(bpy.data.materials.get(material) or bpy.data.materials.new(material))
    for p in mesh.polygons:
        p.material_index = 0
    colour = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    for c in colour.data:
        c.color = (1, 1, 1, 1)
    if not mesh.uv_layers:
        mesh.uv_layers.new(name="UVMap")
    out = bpy.data.objects.new("Letters", mesh)
    bpy.context.collection.objects.link(out)
    out.parent = root


def loaf(b, at, long, wide, turn=0.0, cuts=3, tone=1.0):
    """A baked loaf: a plump rounded shape with pale slashes on top."""
    n, m = 14, 9
    c, s = math.cos(turn), math.sin(turn)
    rows = []
    for i in range(m + 1):
        t = i / m
        x = (t - 0.5) * long
        r = wide / 2 * max(0.0, 1 - abs(2 * t - 1) ** 2.6) ** 0.5
        ring = []
        for k in range(n):
            a = math.tau * k / n
            y, z = math.cos(a) * r, max(math.sin(a) * r * 0.92, -r * 0.45) + r * 0.45
            high = max(0.0, math.sin(a))
            slash = max(0.0, 1 - abs(((t * (cuts + 1) + math.cos(a) * 0.35) % 1.0) - 0.5) * 9) * (high > 0.55)
            brown = 0.72 + 0.32 * high + 0.05 * fbm((x * 9, y * 9, z * 9))
            col = (tone * (brown * (1 - slash) + 1.25 * slash), tone * (brown * 0.94 * (1 - slash) + 1.35 * slash), tone * (brown * 0.85 * (1 - slash) + 1.7 * slash))
            ring.append(b.vert((at[0] + x * c - y * s, at[1] + x * s + y * c, at[2] + z), col))
        rows.append(ring)
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            q = (k + 1) % n
            b.face((r0[k], r1[k], r1[q], r0[q]), [(0, 0)] * 4, "crust")


def bun(b, at, r, tone=1.0, material="crust"):
    lathe(b, [(r * 0.8, 0), (r, r * 0.25), (r * 0.93, r * 0.6), (r * 0.62, r * 0.92), (0.0, r * 1.02)], material, at, 12, lambda z: grey(tone * (0.8 + 0.3 * z / r)))


def cake(b, at, r, icing):
    lathe(b, [(r * 1.5, 0), (r * 1.5, 0.012), (0.03, 0.02), (0.025, 0.12), (r * 1.35, 0.13), (r * 1.35, 0.142)], "gloss_white", at, 20)
    top = 0.142
    lathe(b, [(r, 0), (r, r * 0.95), (r * 0.94, r * 1.08), (0, r * 1.1)], icing, (at[0], at[1], at[2] + top), 20)
    for k in range(9):
        a = math.tau * k / 9
        bun(b, (at[0] + math.cos(a) * r * 0.78, at[1] + math.sin(a) * r * 0.78, at[2] + top + r * 1.05), r * 0.15, 1.0, "gloss_red" if icing != "gloss_red" else "gloss_white")


def awning(b, x0, x1, y, top, out, drop, cloth):
    """A striped canvas awning with a scalloped edge on an iron frame."""
    stripes = max(6, round((x1 - x0) / 0.30))
    w = (x1 - x0) / stripes
    for i in range(stripes):
        a, c = x0 + w * i, x0 + w * (i + 1)
        material = cloth if i % 2 == 0 else "awning_white"
        last = None
        for j in range(7):
            t = j / 6
            sag = -0.05 * math.sin(math.pi * t)
            p = (y + out * t, top - drop * t + sag)
            if last:
                for flip in (False, True):
                    pts = [(a, *last), (c, *last), (c, *p), (a, *p)]
                    shade = grey(1.0 if not flip else 0.62)
                    quad(b, pts[::-1] if not flip else [(q[0], q[1], q[2] - 0.006) for q in pts], material, col=shade, smooth=True)
            last = p
        low = [(a + w * k / 6, last[0] + 0.004, last[1] - 0.13 - 0.07 * math.sin(math.pi * k / 6)) for k in range(7)]
        high = [(q[0], last[0], last[1]) for q in low]
        for k in range(6):
            quad(b, [low[k + 1], low[k], high[k], high[k + 1]], material)
            quad(b, [low[k], low[k + 1], high[k + 1], high[k]], material, col=grey(0.6))
    for x in (x0 + 0.03, x1 - 0.03):
        b.tube([(x, y, top - drop - 0.25), (x, y + out * 0.96, top - drop - 0.01)], [0.014, 0.014], "iron", 7)
    b.tube([(x0, y + out, top - drop - 0.012), (x1, y + out, top - drop - 0.012)], [0.016, 0.016], "iron", 7)


# Outside the shop: 6 m wide, 5 m deep, eaves at 3.95 m.
W, D, EAVES, RIDGE = 3.0, 2.5, 3.95, 6.15


def shop(name, paint, cloth, word, goods):
    """An English village shop: brick under a slate roof, a painted shopfront with things to look at in
    the window, a striped awning, a hanging sign, two dormers and chimneys. The door stands at x = 1.4."""
    random.seed(11)
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    own_door = word != "BAKERY"  # the bakery's is the door that asks for a word
    door = (0.60, 2.20, 0.0, 2.42) if not own_door else (0.88, 1.92, 0.06, 2.30)
    window = (-2.45, 0.10, 0.78, 2.32)
    b = Builder("Walls")
    turns = [Matrix.Rotation(math.pi / 2 * k, 3, "Z") for k in range(4)]
    wall(b, turns[0], D, -W, W, 0, EAVES + 0.1, [door, window], "brick", 0.30)
    side_hole = (-0.45, 0.45, 1.05, 2.45)
    gable = lambda x: EAVES + 0.1 + (RIDGE - EAVES - 0.1) * (1 - abs(x) / D)
    for turn in (turns[1], turns[3]):
        wall(b, turn, W, -D, D, 0, EAVES + 0.1, [side_hole], "brick", top=gable)
        sash(b, turn, W, 0, 1.05, 0.9, 1.4)
    backs = [(-1.95, -1.05, 1.05, 2.45), (1.05, 1.95, 1.05, 2.45)]
    wall(b, turns[2], D, -W, W, 0, EAVES + 0.1, backs, "brick")
    for h in backs:
        sash(b, turns[2], D, (h[0] + h[1]) / 2, 1.05, 0.9, 1.4)
    # A stone plinth round the foot, and stone blocks up the corners.
    for turn, off, half in ((turns[2], D, W), (turns[1], W, D), (turns[3], W, D)):
        b.box(turn @ Vector((0, off + 0.02, 0.11)), (half * 2 + 0.10, 0.07, 0.30), "sandstone", turn, bevel=0.02, col=grey(0.88))
    for sx in (-1, 1):
        for sy in (-1, 1):
            z = 0.26 if sy < 0 else 0.02
            k = 0
            while z < EAVES - 0.1:
                h = 0.27
                lx, ly = (0.36, 0.22) if k % 2 else (0.22, 0.36)
                b.box((sx * (W + 0.018 - lx / 2), sy * (D + 0.018 - ly / 2), z + h / 2), (lx, ly, h - 0.012), "sandstone", bevel=0.012, col=grey(random.uniform(0.86, 1.04)))
                z += h
                k += 1
    b.build(root)

    f = Builder("Shopfront")
    y = D + 0.05
    wide = (-2.72, 2.42)
    # Pilasters, the panelled board under the window, the sign board and its cornice.
    for x in (wide[0] + 0.11, 0.35 if not own_door else 0.49, wide[1] - 0.11 if not own_door else 2.31):
        f.box((x, y, 1.25), (0.20, 0.14, 2.5), paint, bevel=0.012)
        f.box((x, y + 0.03, 0.16), (0.25, 0.16, 0.32), paint, bevel=0.015)
        f.box((x, y + 0.03, 2.40), (0.25, 0.16, 0.10), paint, bevel=0.015)
        f.box((x, y + 0.075, 1.30), (0.09, 0.02, 1.65), paint, bevel=0.008)
    f.box((-1.17, y - 0.02, 0.38), (2.70, 0.10, 0.76), paint, bevel=0.01)
    for k in range(4):
        f.box((-2.14 + k * 0.645, y + 0.032, 0.40), (0.52, 0.025, 0.44), paint, bevel=0.012)
        f.box((-2.14 + k * 0.645, y + 0.047, 0.40), (0.40, 0.02, 0.32), paint, bevel=0.010)
    f.box((-1.17, y + 0.03, 0.80), (2.76, 0.24, 0.06), paint, bevel=0.015)
    f.box((-0.15, y, 2.90), (5.30, 0.12, 0.62), paint, bevel=0.012)
    for z, out, h in ((3.24, 0.20, 0.07), (3.31, 0.30, 0.06), (3.37, 0.24, 0.05), (2.57, 0.16, 0.05)):
        f.box((-0.15, y + out / 2 - 0.05, z), (5.44 + out * 0.6, out + 0.06, h), "gloss_white" if z > 3 else paint, bevel=0.012)
    f.box((-0.15, y + 0.17, 3.42), (5.62, 0.40, 0.03), "lead", bevel=0.008)
    # Window: slender posts, a row of small panes on top, clear glass.
    gy = D - 0.10
    x0, x1, z0, z1 = window
    for k in range(4):
        f.box((x0 + (x1 - x0) * k / 3, gy, (z0 + z1) / 2), (0.055, 0.08, z1 - z0), "gloss_white", bevel=0.012)
    for z in (z0 + 0.03, 1.93, z1 - 0.03):
        f.box(((x0 + x1) / 2, gy, z), (x1 - x0, 0.07, 0.055), "gloss_white", bevel=0.012)
    for k in range(9):
        f.box((x0 + (x1 - x0) * (k + 0.5) / 9 + (x1 - x0) / 18, gy, 2.12), (0.022, 0.04, 0.36), "gloss_white", bevel=0.004)
    quad(f, [(x1, gy + 0.005, z0), (x0, gy + 0.005, z0), (x0, gy + 0.005, z1), (x1, gy + 0.005, z1)], "pane")
    if own_door:
        dy = D - 0.17
        dx, half = 1.40, 0.52
        for s in (-1, 1):
            f.box((dx + s * (half - 0.055), dy, 1.13), (0.11, 0.055, 2.14), paint, bevel=0.008)
        for z, h in ((0.20, 0.26), (0.98, 0.14), (2.14, 0.12)):
            f.box((dx, dy, z), (half * 2, 0.055, h), paint, bevel=0.008)
        f.box((dx, dy - 0.005, 0.62), (0.84, 0.03, 0.62), paint, bevel=0.01)
        quad(f, [(dx + 0.44, dy, 1.05), (dx - 0.44, dy, 1.05), (dx - 0.44, dy, 2.08), (dx + 0.44, dy, 2.08)], "pane")
        f.box((dx, dy, 1.56), (0.03, 0.045, 1.04), paint, bevel=0.005)
        lathe(f, [(0.0, 0.0), (0.03, 0.01), (0.034, 0.035), (0.0, 0.06)], "brass", (dx - 0.40, dy + 0.05, 1.02), 12)
        f.box((dx, D + 0.10, 0.03), (1.4, 0.55, 0.12), "sandstone", bevel=0.03)
    f.build(root)
    letters(root, word, (-0.15, y + 0.075, 2.90), 0.46, "gilt")

    # Inside: warm walls, a counter board and the goods, near the glass where he can see them.
    i = Builder("Inside")
    bx0, bx1, back = -2.62, 2.45, 1.25
    quad(i, [(bx1, back, 0.0), (bx0, back, 0.0), (bx0, back, 2.5), (bx1, back, 2.5)], "indoors")
    for x, s in ((bx0, 1), (bx1, -1)):
        pts = [(x, back, 0.0), (x, D - 0.3, 0.0), (x, D - 0.3, 2.5), (x, back, 2.5)]
        quad(i, pts[::-1] if s > 0 else pts, "indoors", col=grey(0.8))
    quad(i, [(bx1, D - 0.3, 2.5), (bx0, D - 0.3, 2.5), (bx0, back, 2.5), (bx1, back, 2.5)][::-1], "indoors", col=grey(0.9))
    quad(i, [(bx0, D - 0.3, 0.02), (bx1, D - 0.3, 0.02), (bx1, back, 0.02), (bx0, back, 0.02)][::-1], "wood", col=grey(0.8))
    i.box((-1.17, D - 0.62, 0.80), (2.55, 0.62, 0.05), "wood", bevel=0.01, col=grey(1.15))
    for z in (1.32, 1.80):
        i.box((-1.17, back + 0.17, z), (2.6, 0.30, 0.04), "wood", bevel=0.008, col=grey(1.1))
    goods(i, D - 0.62, back + 0.17)
    i.build(root)

    r = Builder("Roof")
    over, out = 0.16, 0.30
    fall = (RIDGE - EAVES) / D
    low = (D + out, EAVES + 0.12 - out * fall)
    high = (0.0, RIDGE + 0.14)
    slope(r, -W - over, W + over, low, high, rows=8, cols=10)
    slope(r, -W - over, W + over, (-low[0], low[1]), high, rows=8, cols=10)
    r.tube([(-W - over, 0, RIDGE + 0.12), (0, 0, RIDGE + 0.105), (W + over, 0, RIDGE + 0.12)], [0.09, 0.09, 0.09], "terracotta", 10, grey(0.8), "terracotta")
    for sx in (-1, 1):
        for sy in (-1, 1):
            a = Vector((sx * (W + over - 0.02), sy * low[0], low[1] - 0.09))
            c = Vector((sx * (W + over - 0.02), 0, RIDGE + 0.03))
            mid, along = (a + c) / 2, (c - a)
            tilt = Matrix.Rotation(math.atan2(along.z, along.y), 3, "X")
            r.box(mid, (0.05, along.length, 0.17), "gloss_white", tilt, bevel=0.008)
    for sy in (-1, 1):
        r.box((0, sy * (D + 0.13), low[1] - 0.04), (W * 2 + 0.2, 0.30, 0.03), "gloss_white", bevel=0.005, col=grey(0.8))
        r.tube([(-W - over, sy * (low[0] + 0.03), low[1] - 0.02), (W + over, sy * (low[0] + 0.03), low[1] - 0.05)], [0.06, 0.06], "iron_black", 10)
    r.tube([(W - 0.12, D + 0.33, EAVES - 0.22), (W - 0.12, D + 0.12, EAVES - 0.45), (W - 0.12, D + 0.10, 0.4), (W - 0.12, D + 0.18, 0.2)], [0.045] * 4, "iron_black", 10)
    # Dormers: two little windowed houses on the front slope.
    for x in (-1.45, 1.45):
        fy = 1.72
        foot = RIDGE + 0.14 - fall * fy
        w, h = 0.52, 0.98
        for s in (-1, 1):
            r.box((x + s * (w - 0.05), fy - 0.02, foot + h / 2), (0.12, 0.10, h), "gloss_white", bevel=0.01)
            pts = [(x + s * w, fy, foot - 0.1), (x + s * w, fy - 1.1, foot + 1.0 * fall * 1.1), (x + s * w, fy - 1.1, foot + h), (x + s * w, fy, foot + h)]
            quad(r, pts if s < 0 else pts[::-1], "slate", col=grey(0.8))
        r.box((x, fy - 0.02, foot + 0.05), (w * 2 + 0.12, 0.16, 0.08), "gloss_white", bevel=0.01)
        r.box((x, fy - 0.02, foot + h - 0.05), (w * 2, 0.10, 0.10), "gloss_white", bevel=0.01)
        r.box((x, fy - 0.03, foot + h / 2), (w * 2 - 0.1, 0.02, h), "glass", bevel=0.002)
        r.box((x, fy - 0.01, foot + h * 0.52), (w * 2 - 0.1, 0.06, 0.045), "gloss_white", bevel=0.006)
        r.box((x, fy - 0.01, foot + h / 2), (0.03, 0.05, h), "gloss_white", bevel=0.004)
        peak = foot + h + 0.42
        quad(r, [(x + w, fy, foot + h), (x - w, fy, foot + h), (x, fy, peak)], "gloss_white", [(0, 0), (1, 0), (0.5, 0.5)])
        for s in (-1, 1):
            edge, ridge = (x + s * (w + 0.12), foot + h - 0.10), (x, peak + 0.05)
            pts = [(edge[0], fy + 0.12, edge[1]), (ridge[0], fy + 0.12, ridge[1]), (ridge[0], fy - 1.75, ridge[1]), (edge[0], fy - 1.45, edge[1])]
            quad(r, pts if s > 0 else pts[::-1], "slate", [(0, 0), (0, 0.7), (1.8, 0.7), (1.5, 0)])
            a, c = Vector((edge[0], fy + 0.13, edge[1] - 0.03)), Vector((ridge[0], fy + 0.13, ridge[1] - 0.03))
            along = c - a
            r.box((a + c) / 2, (along.length + 0.04, 0.03, 0.09), "gloss_white", Matrix.Rotation(-math.atan2(along.z, along.x), 3, "Y"), bevel=0.006)
        r.tube([(x, fy + 0.12, peak + 0.06), (x, fy - 1.75, peak + 0.06)], [0.05, 0.05], "terracotta", 8, grey(0.8), "terracotta")
    chimney(r, W - 0.45, -0.25, RIDGE - 0.55, 1.45)
    chimney(r, -W + 0.45, -0.25, RIDGE - 0.55, 1.30)
    r.build(root)

    a = Builder("Awning")
    awning(a, -2.70, 2.42, y + 0.06, 2.62, 1.05, 0.42, cloth)
    # The hanging sign on its iron bracket shows, without words, what the shop sells.
    sx = 2.78
    a.tube([(sx, D, 3.42), (sx, D + 0.95, 3.42)], [0.016, 0.014], "iron_black", 8)
    a.tube([(sx, D, 3.05), (sx, D + 0.25, 3.12), (sx, D + 0.5, 3.40)], [0.012] * 3, "iron_black", 8)
    for o in (0.42, 0.80):
        a.tube([(sx, D + o, 3.42), (sx, D + o, 3.28)], [0.006, 0.006], "iron_black", 6)
    a.box((sx, D + 0.61, 2.98), (0.05, 0.62, 0.60), paint, bevel=0.015)
    for s in (-1, 1):
        a.box((sx + s * 0.027, D + 0.61, 2.98), (0.008, 0.52, 0.50), "gloss_cream", bevel=0.003)
        turn = Matrix.Rotation(-s * math.pi / 2, 3, "Z")
        picture(a, word, Vector((sx + s * 0.034, D + 0.61, 2.98)), turn)
    a.build(root)


def picture(b, word, at, turn):
    """The flat picture on the hanging sign: a loaf, a steaming cup or a ball."""
    def disc(cx, cz, rx, rz, material, lift):
        ring = [at + turn @ Vector((cx + math.cos(math.tau * k / 20) * rx, lift, cz + math.sin(math.tau * k / 20) * rz)) for k in range(20)]
        b.face([b.vert(p) for p in ring[::-1]], [(0, 0)] * 20, material, False)

    if word == "BAKERY":
        disc(0, -0.02, 0.21, 0.12, "crust", 0.002)
        for k in (-1, 0, 1):
            b.box(at + turn @ Vector((k * 0.10, 0.006, 0.02)), (0.022, 0.006, 0.11), "gloss_cream", turn @ Matrix.Rotation(0.5, 3, "Y"), bevel=0.002)
    else:
        disc(-0.02, -0.16, 0.19, 0.03, "gloss_green", 0.002)
        disc(-0.02, -0.06, 0.13, 0.10, "gloss_green", 0.003)
        b.box(at + turn @ Vector((-0.02, 0.005, 0.02)), (0.26, 0.006, 0.05), "gloss_green", turn, bevel=0.002)
        disc(0.14, -0.03, 0.05, 0.05, "gloss_green", 0.002)
        disc(0.14, -0.03, 0.028, 0.028, "gloss_cream", 0.004)
        for k in (-1, 1):
            path = [at + turn @ Vector((-0.02 + k * 0.05 + 0.02 * math.sin(t * 5), 0.006, 0.08 + t * 0.12)) for t in (0, 0.35, 0.7, 1.0)]
            b.tube(path, [0.007] * 4, "gloss_green", 5)


def bread_goods(b, near, far):
    x = -2.25
    k = 0
    while x < 0.0:
        if k % 3 == 2:
            for j in range(3):
                bun(b, (x + (j % 2) * 0.13, near + 0.16 - j * 0.13, 0.83), 0.075, random.uniform(0.9, 1.1))
        else:
            loaf(b, (x + 0.05, near + 0.05, 0.83), 0.44, 0.20, math.radians(80 + random.uniform(-14, 14)), 3, random.uniform(0.9, 1.1))
        x += 0.34
        k += 1
    for z in (1.34, 1.82):
        x = -2.3
        while x < -0.05:
            loaf(b, (x, far, z), 0.30, 0.19, random.uniform(-0.2, 0.2), 2, random.uniform(0.85, 1.1))
            x += 0.36


def cake_goods(b, near, far):
    for k, icing in enumerate(("gloss_white", "gloss_red", "gloss_cream", "gloss_white")):
        cake(b, (-2.15 + k * 0.62, near + 0.02, 0.83), 0.15, icing)
    for z in (1.34, 1.82):
        for k in range(8):
            at = (-2.25 + k * 0.30, far, z)
            lathe(b, [(0.03, 0), (0.05, 0.015), (0.065, 0.06), (0.068, 0.10), (0.06, 0.10), (0.05, 0.03)], ("gloss_white", "gloss_green", "gloss_red")[(k + int(z * 3)) % 3], at, 14)


def shop_door():
    """The bakery's own door, hung by the game (PasswordDoor): hinge at x = 0, 1.6 m wide, front +Y."""
    root = bpy.data.objects.new("ShopDoor", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Leaf")
    w, h = 1.6, 2.4
    for x in (-0.07, -w + 0.07):
        b.box((x, 0, h / 2), (0.14, 0.07, h), "gloss_blue", bevel=0.01)
    for z, t in ((0.14, 0.28), (1.02, 0.15), (h - 0.08, 0.16)):
        b.box((-w / 2, 0, z), (w - 0.02, 0.07, t), "gloss_blue", bevel=0.01)
    b.box((-w / 2, 0, 0.62), (0.12, 0.065, 0.8), "gloss_blue", bevel=0.01)
    for x in (-w * 0.29, -w * 0.71):
        b.box((x, 0, 0.62), (0.70, 0.03, 0.72), "gloss_blue", bevel=0.004)
        b.box((x, 0.012, 0.62), (0.44, 0.035, 0.46), "gloss_blue", bevel=0.012)
    b.box((-w / 2, -0.004, 1.66), (w - 0.26, 0.012, 1.18), "glass", bevel=0.002)
    for x in (-w / 2, -w * 0.29, -w * 0.71):
        b.box((x, 0, 1.66), (0.03, 0.05, 1.18), "gloss_blue", bevel=0.006)
    b.box((-w / 2, 0, 1.70), (w - 0.26, 0.05, 0.03), "gloss_blue", bevel=0.006)
    b.box((-w + 0.09, 0.045, 1.05), (0.06, 0.015, 0.26), "brass", bevel=0.006)
    lathe(b, [(0.0, 0.0), (0.022, 0.0), (0.022, 0.03), (0.045, 0.045), (0.05, 0.07), (0.035, 0.095), (0.0, 0.10)], "brass", (0, 0, 0), 16)
    # The knob was turned standing up: lay it on its side.
    count = 7 * 16
    for k in range(len(b.verts) - count, len(b.verts)):
        x, y, z = b.verts[k]
        b.verts[k] = (-w + 0.09 + x, 0.05 + z, 1.10 + y)
    b.box((-w / 2, 0.045, 0.32), (0.62, 0.012, 0.05), "brass", bevel=0.004)
    b.build(root)


def post_box():
    """The red pillar box: fluted cap, a slot under a hood, a door with a white collection plate."""
    root = bpy.data.objects.new("PostBox", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Pillar")
    lathe(b, [(0.27, 0.0), (0.27, 0.0), (0.27, 0.20), (0.262, 0.215)], "iron_black", n=32)
    lathe(b, [(0.262, 0.215), (0.245, 0.225), (0.235, 0.24), (0.235, 0.24), (0.235, 1.28), (0.235, 1.28), (0.255, 1.30), (0.262, 1.33), (0.262, 1.36), (0.285, 1.385),
              (0.29, 1.41), (0.29, 1.44), (0.28, 1.46), (0.20, 1.505), (0.10, 1.53), (0.0, 1.538)], "gloss_red", n=32)
    def bent(x0, x1, z0, z1, r, material, thick):
        n = 10
        for lift, flip in ((r + thick, False),):
            pts = [(math.sin(x0 + (x1 - x0) * k / n) * lift, math.cos(x0 + (x1 - x0) * k / n) * lift) for k in range(n + 1)]
            for (ax, ay), (cx, cy) in zip(pts, pts[1:]):
                quad(b, [(cx, cy, z0), (ax, ay, z0), (ax, ay, z1), (cx, cy, z1)], material, smooth=True)
                for z, up in ((z1, 1), (z0, -1)):
                    s = r / lift
                    ring = [(ax, ay, z), (cx, cy, z), (cx * s, cy * s, z), (ax * s, ay * s, z)]
                    quad(b, ring[::-1] if up > 0 else ring, material)
            for (px, py), way in ((pts[0], -1), (pts[-1], 1)):
                s = r / lift
                ring = [(px, py, z0), (px * s, py * s, z0), (px * s, py * s, z1), (px, py, z1)]
                quad(b, ring if way > 0 else ring[::-1], material)
    bent(-0.62, 0.62, 0.34, 1.02, 0.235, "gloss_red", 0.012)
    bent(-0.36, 0.36, 0.66, 0.92, 0.247, "gloss_white", 0.006)
    bent(-0.62, 0.62, 1.10, 1.17, 0.235, "soot", 0.003)
    bent(-0.70, 0.70, 1.17, 1.20, 0.235, "gloss_red", 0.045)
    bent(-0.70, 0.70, 1.07, 1.10, 0.235, "gloss_red", 0.02)
    bent(0.50, 0.56, 0.60, 0.68, 0.247, "brass", 0.012)
    b.build(root)


def phone_box():
    """The red telephone box: three by eight panes, a domed roof, lit signs."""
    root = bpy.data.objects.new("PhoneBox", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Kiosk")
    s = 0.45
    b.box((0, 0, 0.06), (0.98, 0.98, 0.12), "sandstone", bevel=0.02, col=grey(0.8))
    b.box((0, 0, 0.17), (0.94, 0.94, 0.12), "gloss_red", bevel=0.015)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box((sx * (s - 0.045), sy * (s - 0.045), 1.18), (0.09, 0.09, 2.0), "gloss_red", bevel=0.012)
    for k in range(4):
        turn = Matrix.Rotation(math.pi / 2 * k, 3, "Z")
        def part(x, y, z, sx, sy, sz, material, bevel=0.005):
            b.box(turn @ Vector((x, y, z)), (sx, sy, sz), material, turn, bevel=bevel)
        part(0, s - 0.03, 0.40, 0.72, 0.045, 0.36, "gloss_red")
        part(0, s - 0.008, 0.40, 0.56, 0.02, 0.22, "gloss_red", 0.008)
        part(0, s - 0.03, 2.10, 0.74, 0.045, 0.10, "gloss_red")
        for x in (-0.335, 0.335):
            part(x, s - 0.025, 1.32, 0.05, 0.05, 1.5, "gloss_red")
        for x in (-0.19, 0.19):
            part(x, s - 0.03, 1.32, 0.024, 0.03, 1.5, "gloss_red", 0.004)
        for j in range(1, 8):
            part(0, s - 0.03, 0.58 + 1.48 * j / 8, 0.66, 0.03, 0.024, "gloss_red", 0.004)
        pts = [turn @ Vector(p) for p in ((0.33, s - 0.035, 0.58), (-0.33, s - 0.035, 0.58), (-0.33, s - 0.035, 2.06), (0.33, s - 0.035, 2.06))]
        quad(b, pts, "pane")
        part(0, s + 0.005, 2.24, 0.96, 0.06, 0.20, "gloss_red", 0.012)
        part(0, s + 0.035, 2.24, 0.66, 0.02, 0.12, "lamp_sign", 0.004)
    # The dome: a square that swells into a shallow vault, with a curved gable on each side.
    n = 12
    grid = []
    for i in range(n + 1):
        row = []
        for j in range(n + 1):
            u, v = 2 * i / n - 1, 2 * j / n - 1
            z = 2.36 + 0.22 * (1 - max(abs(u), abs(v)) ** 2.4) + 0.10 * math.cos(u * math.pi / 2) * (abs(v) > 0.99) * 0
            row.append(b.vert((u * 0.47, v * 0.47, z)))
        grid.append(row)
    for i in range(n):
        for j in range(n):
            b.face((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]), [(0, 0)] * 4, "gloss_red")
    b.box((0, 0, 2.355), (0.99, 0.99, 0.045), "gloss_red", bevel=0.015)
    # The telephone inside.
    b.box((0, -0.30, 1.30), (0.42, 0.10, 0.62), "iron_black", bevel=0.015)
    b.box((0, -0.22, 0.98), (0.50, 0.22, 0.04), "iron_black", bevel=0.01)
    b.tube([(-0.13, -0.22, 1.52), (-0.16, -0.18, 1.42), (-0.16, -0.18, 1.28), (-0.13, -0.22, 1.18)], [0.03, 0.018, 0.018, 0.03], "iron_black", 8, cap="iron_black")
    b.build(root)


def lamp():
    """A Victorian street lamp, 3.6 m: fluted post, ladder bar, a four-sided lantern."""
    root = bpy.data.objects.new("Lamp", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Post")
    lathe(b, [(0.19, 0), (0.19, 0.08), (0.17, 0.12), (0.15, 0.16), (0.14, 0.42), (0.17, 0.46), (0.17, 0.50), (0.10, 0.60), (0.085, 0.80), (0.11, 0.84), (0.11, 0.88), (0.07, 0.94),
              (0.055, 2.55), (0.085, 2.60), (0.085, 2.64), (0.05, 2.70), (0.045, 2.84), (0.10, 2.90), (0.12, 2.93)], "iron_black", n=20)
    b.tube([(-0.30, 0, 2.42), (0.30, 0, 2.42)], [0.016, 0.016], "iron_black", 8)
    for s in (-1, 1):
        lathe(b, [(0.0, 0), (0.028, 0.012), (0.03, 0.03), (0.0, 0.05)], "iron_black", (s * 0.30, 0, 2.395), 10)
    low, high, z0, z1 = 0.115, 0.20, 2.95, 3.40
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for (ax, ay), (cx, cy) in zip(corners, corners[1:] + corners[:1]):
        quad(b, [(ax * low, ay * low, z0), (cx * low, cy * low, z0), (cx * high, cy * high, z1), (ax * high, ay * high, z1)], "lantern")
        b.tube([(ax * low, ay * low, z0), (ax * high, ay * high, z1)], [0.013, 0.013], "iron_black", 6)
        b.tube([(ax * high, ay * high, z1), (cx * high, cy * high, z1)], [0.018, 0.018], "iron_black", 6)
        b.tube([(ax * low, ay * low, z0), (cx * low, cy * low, z0)], [0.016, 0.016], "iron_black", 6)
        peak = 3.62
        quad(b, [(ax * 0.24, ay * 0.24, z1), (cx * 0.24, cy * 0.24, z1), (cx * 0.05, cy * 0.05, peak), (ax * 0.05, ay * 0.05, peak)], "iron_black")
        quad(b, [(cx * 0.24, cy * 0.24, z1), (ax * 0.24, ay * 0.24, z1), (0, 0, z1 + 0.01)], "iron_black", [(0, 0), (1, 0), (0, 1)])
    lathe(b, [(0.07, 0), (0.07, 0.05), (0.03, 0.09), (0.035, 0.12), (0.0, 0.18)], "iron_black", (0, 0, 3.60), 12)
    b.build(root)


def planter():
    """A stone trough full of tulips and leaves, 2 m long."""
    root = bpy.data.objects.new("Planter", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Trough")
    b.box((0, 0, 0.05), (1.96, 0.50, 0.10), "sandstone", bevel=0.02, col=grey(0.85))
    for sy in (-1, 1):
        b.box((0, sy * 0.25, 0.27), (2.0, 0.09, 0.40), "sandstone", bevel=0.03, jitter=0.004)
    for sx in (-1, 1):
        b.box((sx * 0.955, 0, 0.27), (0.09, 0.45, 0.40), "sandstone", bevel=0.03, jitter=0.004)
    b.box((0, 0, 0.36), (1.84, 0.42, 0.06), "soil", bevel=0.01, jitter=0.01)
    b.build(root)
    f = Builder("Flowers")
    kinds = ("petal_red", "petal_yellow", "petal_pink")
    for k in range(34):
        x, y = -0.86 + 1.72 * (k + random.random()) / 34, random.uniform(-0.16, 0.16)
        h = random.uniform(0.24, 0.36)
        lean = (random.uniform(-0.05, 0.05), random.uniform(-0.05, 0.05))
        top = Vector((x + lean[0], y + lean[1], 0.38 + h))
        phase = random.random()
        f.tube([(x, y, 0.36), (x + lean[0] * 0.4, y + lean[1] * 0.4, 0.38 + h * 0.6), top], [0.007, 0.006, 0.005], "stem", 5, [(0.0, phase, 0.8), (0.5, phase, 1), (0.9, phase, 1)])
        kind = kinds[int((x + 0.86) / 0.36) % 3] if random.random() < 0.8 else random.choice(kinds)
        for p in range(6):
            a = math.tau * p / 6 + phase
            r = 0.034 if p % 2 else 0.040
            out, side = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
            rows = [(0.35, 0.010, 0.0), (1.0, 0.028, 0.030), (0.95, 0.026, 0.062), (0.55, 0.004, 0.095)]
            ids = []
            for reach, half, up in rows:
                c = top + out * r * reach + Vector((0, 0, up))
                shade = 0.7 + 0.35 * up / 0.095
                normal = (out + Vector((0, 0, 0.2))).normalized()
                ids.append([f.vert(c - side * half, (0.9, phase, shade), normal), f.vert(c + side * half, (0.9, phase, shade), normal)])
            for lower, upper in zip(ids, ids[1:]):
                f.face((lower[0], lower[1], upper[1], upper[0]), [(0, 0)] * 4, kind)
        for _ in range(3):
            a = random.random() * math.tau
            out = Vector((math.cos(a), math.sin(a), 0))
            side = Vector((-out.y, out.x, 0)) * random.uniform(0.014, 0.022)
            tall = random.uniform(0.15, 0.27)
            pts = [Vector((x, y, 0.37)), Vector((x, y, 0.37)) + out * 0.04 + Vector((0, 0, tall * 0.6)), Vector((x, y, 0.37)) + out * 0.11 + Vector((0, 0, tall))]
            normal = (out * 0.5 + Vector((0, 0, 1))).normalized()
            ids = [[f.vert(q - side * w, (t, phase, 0.6 + 0.4 * t), normal), f.vert(q + side * w, (t, phase, 0.6 + 0.4 * t), normal)] for q, w, t in zip(pts, (0.8, 1.0, 0.1), (0.0, 0.5, 0.9))]
            for lower, upper in zip(ids, ids[1:]):
                f.face((lower[0], lower[1], upper[1], upper[0]), [(0, 0)] * 4, "broadleaf")
    f.build(root)


def bus():
    """The red double-decker: 7.8 m long, rounded corners, two rows of windows, an open platform look at
    the back, destination blinds. The front faces +Y."""
    root = bpy.data.objects.new("Bus", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Body")
    hw, hl, r = 1.18, 3.88, 0.34
    # The outline, anticlockwise from the back right corner: (x, y, is the stretch after it a window?)
    ring = []
    stations = [-3.34, -3.24, -2.34, -2.24, -1.34, -1.24, -0.34, -0.24, 0.66, 0.76, 1.66, 1.76, 2.66, 2.80, 3.40]
    for y in stations:
        ring.append((hw, y, stations.index(y) % 2 == 1))
    corner = lambda cx, cy, a0: [(cx + math.cos(a0 + math.pi / 2 * k / 5) * r, cy + math.sin(a0 + math.pi / 2 * k / 5) * r, False) for k in range(1, 5)]
    ring += corner(hw - r, hl - r, 0)
    ring += [(0.80, hl, True), (0.05, hl, False), (-0.05, hl, True), (-0.80, hl, False)]
    ring += corner(-hw + r, hl - r, math.pi / 2)
    ring += [(-hw, stations[k], k % 2 == 0 and k > 0) for k in range(len(stations) - 1, -1, -1)]
    ring += corner(-hw + r, -hl + r, math.pi)
    ring += [(-0.75, -hl, False), (-0.55, -hl, True), (0.55, -hl, False), (0.75, -hl, False)]
    ring += corner(hw - r, -hl + r, math.pi * 1.5)
    # height, how far in, colour above it, windows above it?
    rows = [(0.34, 0.03, "gloss_red", False), (0.42, 0.0, "gloss_red", False), (1.24, 0.0, "gloss_red", False), (1.30, 0.0, "gloss_red", True), (2.02, 0.0, "gloss_red", False),
            (2.17, 0.0, "gloss_cream", False), (2.29, 0.0, "gloss_red", False), (2.62, 0.0, "gloss_red", True), (3.32, 0.015, "gloss_red", False), (3.46, 0.03, "gloss_red", False),
            (3.62, 0.10, "gloss_red", False), (3.76, 0.24, "gloss_red", False), (3.86, 0.48, "gloss_red", False), (3.91, 0.85, "gloss_red", False)]
    n = len(ring)

    def at(i, j, back=0.0):
        x, y, _ = ring[i % n]
        z, inset = rows[j][0], rows[j][1] + back
        return Vector((x * (1 - inset / hw), y * (1 - inset / hl), z))

    skin = [[b.vert(at(i, j)) for i in range(n)] for j in range(len(rows))]
    for j in range(len(rows) - 1):
        for i in range(n):
            m = (i + 1) % n
            if rows[j][3] and ring[i][2]:
                outer = [at(i, j), at(m, j), at(m, j + 1), at(i, j + 1)]
                inner = [at(i, j, 0.035), at(m, j, 0.035), at(m, j + 1, 0.035), at(i, j + 1, 0.035)]
                quad(b, inner, "glass")
                for k in range(4):
                    q = (k + 1) % 4
                    quad(b, [outer[k], outer[q], inner[q], inner[k]], "rubber")
                # The upper part of each window slides open.
                along = (inner[1] - inner[0])
                if along.length > 0.7:
                    turn = Matrix.Rotation(math.atan2(along.y, along.x), 3, "Z")
                    mid = (inner[0] + inner[1]) / 2
                    b.box((mid.x, mid.y, rows[j + 1][0] - 0.20), (along.length, 0.035, 0.03), "tin", turn, bevel=0.004)
                continue
            b.face((skin[j][i], skin[j][m], skin[j + 1][m], skin[j + 1][i]), [(0, 0)] * 4, rows[j][2])
    b.face(skin[-1], [(0, 0)] * n, "gloss_red")
    b.face([b.vert(at(i, 0)) for i in range(n)][::-1], [(0, 0)] * n, "soot", False)
    b.box((0, 0, 0.30), (2.0, 6.6, 0.25), "soot", bevel=0.02)
    # Front: grille, headlamps, bumper, blinds; the driver's door line and mirrors.
    f = hl
    b.box((0.0, f + 0.02, 0.86), (0.62, 0.09, 0.80), "tin", bevel=0.03)
    for k in range(9):
        b.box((-0.24 + 0.06 * k, f + 0.07, 0.86), (0.022, 0.03, 0.70), "chrome", bevel=0.004)
    for sx in (-1, 1):
        vc.lathe(b, (sx * 0.66, f - 0.03, 0.80), (0, 1, 0), [(0.15, 0.0), (0.155, 0.06), (0.14, 0.085), (0.135, 0.08)], "chrome", 20)
        vc.lathe(b, (sx * 0.66, f - 0.03, 0.80), (0, 1, 0), [(0.135, 0.075), (0.08, 0.10), (0.0, 0.11)], "headlamp", 20)
        vc.lathe(b, (sx * 0.92, f - 0.10, 1.06), (0, 1, 0), [(0.05, 0.0), (0.05, 0.05), (0.0, 0.06)], "lamp_amber", 12)
        b.tube([(sx * 1.12, f - 0.30, 1.95), (sx * 1.34, f + 0.02, 2.0), (sx * 1.36, f + 0.04, 1.86)], [0.012] * 3, "iron_black", 6)
        b.box((sx * 1.36, f + 0.05, 1.72), (0.15, 0.03, 0.26), "iron_black", bevel=0.012)
        for z in (0.62, 0.98):
            vc.lathe(b, (sx * 0.98, -f + 0.04, z), (0, -1, 0), [(0.06, 0.0), (0.06, 0.03), (0.0, 0.045)], "lamp_red", 12)
    b.box((0, f + 0.02, 0.42), (2.0, 0.10, 0.12), "gloss_white", bevel=0.03)
    b.box((0, -f - 0.01, 0.42), (2.0, 0.08, 0.12), "gloss_white", bevel=0.03)
    b.box((0, f - 0.015, 2.46), (1.50, 0.08, 0.27), "soot", bevel=0.01)
    b.box((0, -f + 0.02, 2.46), (0.9, 0.06, 0.24), "soot", bevel=0.01)
    b.box((-0.35, -f - 0.005, 1.25), (0.012, 0.012, 1.7), "soot", bevel=0.002)
    for x in (-0.72, 0.72):
        b.tube([(x * 0.98, -f - 0.05, 1.0), (x * 0.98, -f - 0.05, 1.9)], [0.016, 0.016], "chrome", 6)
    # Doors with tall glass on the near side of the road (British buses load on the left).
    b.box((-hw - 0.004, 3.08, 1.18), (0.02, 0.86, 1.62), "rubber", bevel=0.004)
    for k in (-1, 1):
        b.box((-hw - 0.012, 3.08 + k * 0.205, 1.20), (0.02, 0.36, 1.46), "glass", bevel=0.01)
    for sx in (-1, 1):
        for y in (-2.32, 2.10):
            ring2 = [Vector((sx * (hw + 0.004), y + math.cos(math.pi * k / 16) * 0.60, 0.46 + math.sin(math.pi * k / 16) * 0.60)) for k in range(17)]
            ring2 = [Vector((sx * (hw + 0.004), y + 0.60, 0.30))] + ring2 + [Vector((sx * (hw + 0.004), y - 0.60, 0.30))]
            b.face([b.vert(p) for p in (ring2 if sx > 0 else ring2[::-1])], [(0, 0)] * len(ring2), "soot", False)
            b.tube([p + Vector((sx * 0.01, 0, 0)) for p in ring2], [0.022] * len(ring2), "gloss_red", 6)
            at0, out, R, W = (sx * (hw - 0.09), y, 0.48), (sx, 0, 0), 0.48, 0.13
            tyre = [(0.60, -1.0), (0.90, -1.0), (0.985, -0.8), (1.0, -0.55), (1.0, 0.55), (0.985, 0.8), (0.90, 1.0), (0.66, 0.98), (0.60, 0.85)]
            vc.lathe(b, at0, out, [(q * R, d * W) for q, d in tyre], "rubber", 28)
            hub = [(0.60, 0.85), (0.57, 0.55), (0.40, 0.35), (0.26, 0.42), (0.24, 0.80), (0.17, 0.95), (0.0, 1.0)]
            vc.lathe(b, at0, out, [(q * R, d * W) for q, d in hub], "gloss_red", 24)
    b.build(root)
    letters(root, "15 HARBOUR", (0, f + 0.028, 2.46), 0.20, "gloss_cream", 0.004)
    # An advertisement panel between the decks, as on every old London bus.
    c = Builder("Signs")
    for sx in (-1, 1):
        c.box((sx * (hw + 0.006), -0.2, 2.455), (0.014, 4.6, 0.26), "gloss_cream", bevel=0.004)
        for k in range(5):
            bun_at = Vector((sx * (hw + 0.014), -1.9 + k * 0.85, 2.45))
            picture(c, "BAKERY", bun_at, Matrix.Rotation(-sx * math.pi / 2, 3, "Z") @ Matrix.Scale(0.55, 3))
    c.build(root)


def cafe_table():
    """A round café table with a cup and a cake, two bentwood chairs and a striped parasol."""
    root = bpy.data.objects.new("CafeTable", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Table")
    lathe(b, [(0.26, 0), (0.26, 0.025), (0.05, 0.05), (0.035, 0.10), (0.03, 0.66), (0.10, 0.70)], "iron_black", n=18)
    lathe(b, [(0.0, 0.70), (0.42, 0.70), (0.43, 0.715), (0.42, 0.73), (0.0, 0.732)], "gloss_white", n=28)
    b.tube([(0, 0, 0.7), (0, 0, 2.55)], [0.02, 0.018], "varnish", 8)
    n = 16
    for k in range(n):
        a0, a1 = math.tau * k / n, math.tau * (k + 1) / n
        material = "awning_green" if k % 2 else "awning_white"
        rows = [(0.02, 2.56), (0.45, 2.42), (0.88, 2.20), (1.22, 1.97), (1.23, 1.83)]
        for (r0, z0), (r1, z1) in zip(rows, rows[1:]):
            pts = [(math.cos(a0) * r1, math.sin(a0) * r1, z1), (math.cos(a1) * r1, math.sin(a1) * r1, z1), (math.cos(a1) * r0, math.sin(a1) * r0, z0), (math.cos(a0) * r0, math.sin(a0) * r0, z0)]
            quad(b, pts, material)
            quad(b, [(q[0] * 0.995, q[1] * 0.995, q[2] - 0.005) for q in pts[::-1]], material, col=grey(0.6))
        if k % 2 == 0:
            b.tube([(0, 0, 2.05), (math.cos(a0) * 0.8, math.sin(a0) * 0.8, 2.22)], [0.008, 0.008], "varnish", 5)
    lathe(b, [(0.0, 2.55), (0.03, 2.57), (0.0, 2.63)], "varnish", n=10)
    cake(b, (-0.16, 0.12, 0.732), 0.085, "gloss_red")
    lathe(b, [(0.075, 0), (0.08, 0.012), (0.02, 0.014), (0.03, 0.02), (0.045, 0.07), (0.04, 0.07), (0.0, 0.055)], "gloss_white", (0.20, 0.12, 0.732), 16)
    for sx in (-1, 1):
        cx = sx * 0.72
        lathe(b, [(0.0, 0.44), (0.19, 0.44), (0.20, 0.455), (0.19, 0.475), (0.0, 0.47)], "varnish", (cx, 0, 0), 20)
        for k in range(4):
            a = math.pi / 4 + math.pi / 2 * k
            b.tube([(cx + math.cos(a) * 0.15, math.sin(a) * 0.15, 0.45), (cx + math.cos(a) * 0.20, math.sin(a) * 0.20, 0.0)], [0.014, 0.011], "varnish", 7)
        for out, top in ((0.18, 0.90), (0.10, 0.80)):
            path = [(cx + sx * (0.17 + 0.05 * math.sin(math.pi * t)), -out * math.cos(math.pi * t), 0.46 + (top - 0.46) * math.sin(math.pi * t) ** 0.6) for t in [k / 10 for k in range(11)]]
            b.tube(path, [0.013] * 11, "varnish", 7)
    b.build(root)


def kerb():
    """One kerb stone, 0.9 m long (along x), a hand's breadth wide."""
    root = bpy.data.objects.new("Kerb", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Stone")
    b.box((0, 0, 0.0), (0.892, 0.16, 0.12), "granite", bevel=0.022, jitter=0.002)
    b.build(root)


def quay():
    """Two metres of harbour wall: big coping stones over a wall that goes down into the water (+Y)."""
    root = bpy.data.objects.new("Quay", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Stone")
    for k in (-0.5, 0.5):
        b.box((k, -0.35, 0.0), (0.985, 0.80, 0.26), "granite", bevel=0.035, jitter=0.006, col=grey(0.95 + 0.1 * k))
    quad(b, [(1, 0, -1.6), (-1, 0, -1.6), (-1, 0, -0.1), (1, 0, -0.1)], "ashlar", col=[grey(0.4), grey(0.4), grey(0.95), grey(0.95)])
    b.build(root)


def bollard():
    """A mooring bollard for the ferry's rope."""
    root = bpy.data.objects.new("Bollard", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Iron")
    lathe(b, [(0.24, 0), (0.24, 0.05), (0.15, 0.09), (0.13, 0.14), (0.125, 0.36), (0.16, 0.42), (0.21, 0.46), (0.215, 0.51), (0.18, 0.56), (0.0, 0.59)], "iron_black", n=20)
    b.build(root)


MODELS = {
    "bus": bus,
    "cafe_table": cafe_table,
    "kerb": kerb,
    "quay": quay,
    "bollard": bollard,
    "bakery": lambda: shop("Bakery", "gloss_blue", "awning_yellow", "BAKERY", bread_goods),
    "cafe": lambda: shop("Cafe", "gloss_green", "awning_green", "CAFE", cake_goods),
    "shop_door": shop_door,
    "post_box": post_box,
    "phone_box": phone_box,
    "lamp": lamp,
    "planter": planter,
}


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for model in [a for a in args if not a.startswith("--")] or list(MODELS):
        bv.reset()
        MODELS[model]()
        bv.export(model)
        if "--preview" in args:
            bv.preview(model)
