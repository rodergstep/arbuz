"""Clothes, hair, hats and things for the villagers (build_villager.py). Everything is written in the boy's
drawing units; `Tall` stretches it below the neck, so one set of patterns fits a girl and grown-ups."""
import math

import build_boy
import character_finish
import numpy as np
from character_kit import *  # noqa: F403
from mathutils import Vector
from mathutils.bvhtree import BVHTree

NECK = 690
character_finish.RIGID |= {"Hat": "head", "Glasses": "head", "Beard": "head", "Plait": "head", "Bag": "pelvis", "Basket": "hand_l"}


class Tall(Draw):
    """Below the neck: `high` times longer, `wide` times wider, `deep` times deeper than the boy."""

    def __init__(self, high, wide, deep):
        self.high, self.wide, self.deep = high, wide, deep
        super().__init__(NECK + (1520 - NECK) * high)

    def share(self, y):
        return float(smooth(655, 725, y))

    def p(self, x, y, f=0.0):
        k = self.share(y)
        yy = y if y <= NECK else NECK + (y - NECK) * self.high
        return super().p(x * (1 + (self.wide - 1) * k), yy, f * (1 + (self.deep - 1) * k))

    def raw(self, x, y, f, size):
        """Things standing on the ground (shoes): one size in every direction."""
        return super().p(x, self.ground - (1520 - y) * size, f * size)

    def back(self, tx):
        """The painter's coordinates turned back into the boy's drawing."""
        yy = tx.y
        tx.y = np.where(yy <= NECK, yy, NECK + (yy - NECK) / self.high)
        k = smooth(655, 725, tx.y)
        tx.x = tx.x / (1 + (self.wide - 1) * k)
        tx.f = tx.f / (1 + (self.deep - 1) * k)

    def rows(self, rows):
        return [(y, w * self.wide, f * self.deep, k * self.deep) for y, w, f, k in rows]

    def sizes(self, sizes):
        return [(w * self.wide, d * self.deep) for w, d in sizes]


def closed(name, d, rows, n=72, power=2.3, pleats=0, depth=0.0, caps=(False, False)):
    """A ring of cloth: rows (y, half width, front, back) in the boy's units; pleats grow towards the hem."""
    a = np.arange(n) / n * 2 * math.pi
    c, s = np.cos(a), np.sin(a)
    rings = []
    for i, (y, w, f, k) in enumerate(rows):
        t = i / (len(rows) - 1)
        grow = 1 + depth * t * np.sin(a * pleats + 0.6 * np.sin(a * 3)) if pleats else 1.0
        x = np.sign(c) * np.abs(c) ** (2 / power) * w * grow
        z = np.sign(s) * np.abs(s) ** (2 / power) * (f - k) / 2 * grow + (f + k) / 2
        rings.append(np.array([d.p(xi, y, zi) for xi, zi in zip(x, z)]))
    return loft(name, rings, caps)


def paint_as(ob, name, colour="888888", rough=0.8):
    ob.data.materials.clear()
    ob.data.materials.append(material(name, colour, rough))
    return ob


# --- clothes ------------------------------------------------------------------------------------

SLEEVE = [(56, 710, -8), (106, 736, -6), (147, 798, -5), (190, 880, -6), (232, 951, 1), (270, 1016, 9)]


def trunk(d, b, hem, flare=1.0, belly=1.0, short=False, mat="cloth_top", grow=0):
    """A shirt, jacket or coat with sleeves, down to `hem`."""
    rows = []
    for y, w, f, k in build_boy.SHIRT:
        if y <= 1030:
            fat = 1 + (belly - 1) * float(smooth(780, 940, y))
            rows.append((y, w * (1 + (fat - 1) * 0.6) + grow, f * fat + grow, k - grow))
    w, f, k = rows[-1][1:]
    for t in np.linspace(0.25, 1, 5):
        rows.append((1030 + (hem + 30 - 1030) * t, w * (1 + (flare - 1) * t) + 6 * t, f * (1 + (flare - 1) * t), k * (1 + (flare - 1) * t) - 6 * t))
    parts = [rows_tube(d, "trunk", d.rows(rows))]
    path = SLEEVE[:4] if short else SLEEVE
    sizes = [(44, 54), (55, 60), (59, 62), (60, 61), (55, 56), (52, 52)][: len(path)]
    for s in (1, -1):
        parts.append(tube("sleeve", [d.p(x * s, y, f) for x, y, f in path], d.sizes(sizes)))
    ob = melt("Top", parts, 6.5 * (1 + d.wide) / 2)
    well = tube("well", [d.p(0, 620, -9), d.p(0, 677, -9), d.p(0, 712, -9)], [(66, 60), (70, 64), (74, 70)], power=2.0)
    for v in well.data.vertices:
        v.co.z -= (-v.co.y / PX + 9) * 0.3 * PX
    carve(ob, well)
    cut(ob, d.p(0, hem), (0, 0, -1), lambda v: abs(v.x) < 215 * d.wide * PX and v.z < d.p(0, hem - 70)[2])
    folds(ob, [f for f in build_boy.SHIRT_FOLDS if max(f[0][1], f[1][1]) < min(hem, 1000) + 60], d)
    paint_as(ob, mat)
    modify(ob, "SOLIDIFY", thickness=6 * PX, offset=0, use_rim=True, use_rim_only=True)
    # The trunk itself, under the arms, stays with the ribs and hips.
    side = [(d.p(0, y)[2], abs(d.p(w * 1.05, y)[0])) for y, w, _, _ in rows if y > 820]
    ribs = lambda c: c.z < side[0][0] and abs(c.x) < np.interp(-c.z, [-z for z, _ in side], [x for _, x in side])  # noqa: E731
    dress(ob, b, legs=0.45 if hem > 1130 else 1.0, rounds=40 if hem > 1130 else 12, still=ribs)
    return ob


def collar(d, b, mat, high=13, deep=10, y=664, wide=76):
    a = np.linspace(0, 2 * math.pi, 64, endpoint=False)
    line = [d.p(math.cos(t) * wide, y + math.sin(t) * 14, -13 + math.sin(t) * (wide - 2)) for t in a]
    ob = paint_as(hoop("Collar", line, high, deep), mat)
    dress(ob, b, ["spine_03", "neck_01"])
    return ob


def cuffs(d, b, mat, high=13):
    for s in (1, -1):
        a = np.linspace(0, 2 * math.pi, 40, endpoint=False)
        p, q = d.p(238 * s, 962, 2), d.p(258 * s, 996, 6)
        axis = (q - p) / np.linalg.norm(q - p)
        fwd = np.array([0, -1.0, 0]) + axis * axis[1]
        fwd /= np.linalg.norm(fwd)
        side = np.cross(axis, fwd)
        rings = []
        for t, r in ((-1, 50), (-1, 57), (-0.6, 59), (0.6, 59), (1, 57), (1, 46)):
            rings.append(np.array([q + axis * t * high * d.wide * PX + (math.cos(v) * side + math.sin(v) * fwd) * r * d.wide * PX for v in a]))
        ob = paint_as(loft("Cuff", rings), mat)
        dress(ob, b, ["lowerarm_l" if s > 0 else "lowerarm_r"])


def trousers(d, b, mat="cloth_legs", rise=1010, belly=1.0, wide=1.0):
    ankle = 1520 - 74 * 1.25 / d.high if d.high > 1.2 else 1440
    fat = 1 + (belly - 1) * 0.8
    top = [(rise, 128 * fat, 104 * belly, -100)] if rise > 1000 else [(rise, *waist(belly, 8)), (1030, *waist(belly, 9))]
    parts = [rows_tube(d, "hips", d.rows([*top, (1060, 140 * fat, 108 * fat, -108), (1130, 142, 108, -114), (1172, 138, 100, -108), (1190, 132, 92, -100)]))]
    for s in (1, -1):
        rows = [(72, 1120, 58, 84), (71, 1180, 65, 84), (69, 1240, 63, 74), (67, 1300, 59, 64), (66, 1360, 56, 58), (66, ankle + 12, 56, 58)]
        parts.append(tube("leg", [d.p(x * s, y, -5) for x, y, _, _ in rows], d.sizes([(w * wide, k * wide) for _, _, w, k in rows])))
    ob = melt("Trousers", parts, 6.5 * (1 + d.wide) / 2, 4)
    cut(ob, d.p(0, rise + 14), (0, 0, 1))
    cut(ob, d.p(0, ankle), (0, 0, -1))
    creases = [f for f in build_boy.SHORTS_FOLDS if f[0][1] < 1200 and f[1][1] < 1200]
    for s in (1, -1):
        for y, x0, x1 in ((1270, 20, 104), (1296, 28, 108), (1398, 22, 104), (1416, 30, 100)):
            creases.append(((x0 * s, y, 58), (x1 * s, y - 14, 50), 11, 6))
            creases.append(((x0 * s, y - 8, -62), (x1 * s, y + 8, -56), 11, 5))
    folds(ob, creases, d)
    paint_as(ob, mat)
    modify(ob, "SOLIDIFY", thickness=6 * PX, offset=0, use_rim=True, use_rim_only=True)
    dress(ob, b, still=lambda c: True)
    return ob


def skirt(d, b, top, hem, half, mat="skirt", pleats=18, depth=0.05, legs=0.35, belly=1.0):
    rows = []
    x0, f0, k0 = waist(belly, 5)
    for t in np.linspace(0, 1, 16):
        g = 0.72 * math.sin(t * math.pi / 2) + 0.28 * t
        rows.append((top + (hem - top) * t, x0 + (half - x0) * g, f0 + (half * 0.9 - f0) * g, k0 - (half * 0.9 + k0) * g))
    y, w, f, k = rows[-1]
    rows += [(y + 3, w - 3, f - 3, k + 3), (y - 2, w - 9, f - 9, k + 9), (y - 60, w - 16, f - 16, k + 16)]
    ob = paint_as(closed("Skirt", d, rows, 108, 2.1, pleats, depth), mat)
    dress(ob, b, legs=legs, rounds=60, still=lambda c: True)
    return ob


def shoes(d, tall=0, mat="leather", heel=True):
    """Leather shoes, or boots `tall` units high."""
    size = 1.25 if d.high > 1.2 else 1.0
    for s in (1, -1):
        mid0 = 70 * d.wide
        rows = [(-84, 20, 1470, 0), (-80, 40, 1434, 0), (-66, 54, 1418, 1), (-40, 60, 1412, 2), (0, 62, 1412, 4), (32, 64, 1424, 6),
                (62, 67, 1444, 8), (95, 70, 1458, 9), (130, 66, 1464, 9), (152, 55, 1469, 8), (168, 40, 1475, 7), (177, 20, 1484, 6)]
        rings = []
        a = np.linspace(0, 2 * math.pi, 40, endpoint=False)
        c, q = np.cos(a), np.sin(a)
        for f, half, top, mid in rows:
            x = np.sign(c) * np.abs(c) ** 0.8 * half
            y = np.where(q > 0, 1496 - (1496 - top) * np.abs(q) ** 0.85, 1496 + 6 * np.abs(q))
            rings.append(np.array([d.raw((mid0 + (mid + xi) * size) * s, yi, f, size) for xi, yi in zip(x, y)]))
        paint_as(loft("Shoe", rings, (True, True)), mat, rough=0.45)
        # The shaft up round the ankle.
        up = []
        for y, half in ((1470, 52), (1440, 53), (1412, 51), (1404 - tall, 50 + tall * 0.06), (1400 - tall, 53 + tall * 0.06), (1396 - tall, 50 + tall * 0.06), (1410 - tall, 44 + tall * 0.06)):
            up.append(np.array([d.raw((mid0 + math.cos(t) * half * size) * s, y, -10 + math.sin(t) * half * 1.05, size) for t in a]))
        shaft = paint_as(loft("Sock", up), mat, rough=0.45)
        shaft.name = "Sock" if tall > 40 else "Shoe"
        f = 48 + np.sign(q) * np.abs(q) ** 0.85 * 138
        wide = 62 + 9 * smooth(-40, 90, f)
        x = 5 + 5 * smooth(-60, 90, f) + np.sign(c) * np.abs(c) ** 0.72 * wide
        rings = []
        for y, grow in ((1520, 0.96), (1516, 1.0), (1500, 1.0), (1495, 0.97)):
            rings.append(np.array([d.raw((mid0 + xi * grow * size) * s, y, 48 + (fi - 48) * grow, size) for xi, fi in zip(x, f)]))
        paint_as(loft("Sole", rings, (True, True)), "sole", "2A1C14", 0.7)


def bead(at, d, x, y, r, mat, b, flat=0.45, only=("spine_01", "spine_02", "spine_03", "pelvis")):
    """A button lying on cloth."""
    p, n = at(d, x, y, 1.0)
    if p is None:
        return
    side = np.cross(n, [0, 0, 1.0])
    side /= np.linalg.norm(side)
    up = np.cross(side, n)
    a = np.linspace(0, 2 * math.pi, 18, endpoint=False)
    rings = [np.array([p + (math.cos(t) * side + math.sin(t) * up) * r * k * PX + n * r * h * PX for t in a]) for k, h in ((1, -0.3), (1, flat * 1.2), (0.84, flat * 1.7), (0.6, flat * 1.2), (0.1, flat * 1.2))]
    ob = paint_as(loft("Button", rings, (False, True)), mat, rough=0.35)
    dress(ob, b, list(only), rounds=1)


def flat(at, d, outline, mat, b, lift=9.0, only=("spine_01", "spine_02", "spine_03", "pelvis", "clavicle_l", "clavicle_r"), step=9.0, thick=8.0):
    """A cut piece of cloth lying on another one: bib, lapel, pocket, badge."""
    ob = paint_as(patch("Patch", outline, at, d, 0.0, step), mat)
    # Lies smoothly over the folds, all of it pushed forward by the same amount.
    faces = [list(p.vertices) for p in ob.data.polygons]
    co = np.array([v.co for v in ob.data.vertices])
    even = relax(co, faces, np.ones(len(co)), 6)
    co[:, 1] = np.minimum(even[:, 1], co[:, 1]) - lift * PX
    ob.data.vertices.foreach_set("co", co.ravel())
    if thick:
        modify(ob, "SOLIDIFY", thickness=thick * PX, offset=0, use_rim=True)
    dress(ob, b, list(only), rounds=4)
    return ob


def sash(d, b, ob, high, low, mat, half=15, lift=3.0, shoulder=-1):
    """A strap across the body: over one shoulder (y high), under the other arm (y low)."""
    me = ob.data
    tree = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices for p in me.polygons])
    pts, nor = [], []
    for a in np.linspace(0, 2 * math.pi, 72, endpoint=False):
        y = (high + low) / 2 + (high - low) / 2 * math.cos(a) * shoulder
        o = Vector(d.p(0, y, -8))
        hit = tree.ray_cast(o, Vector((math.cos(a), -math.sin(a), 0)))
        p = np.array(hit[0])
        far = (112 + 70 * float(smooth(high, low, y))) * d.wide * PX
        flat_ = np.array([p[0] - o[0], p[1] - o[1], 0])
        if np.linalg.norm(flat_) > far:
            p = np.array(o) + flat_ / np.linalg.norm(flat_) * far
            top = tree.ray_cast(Vector((p[0], p[1], d.p(0, 560)[2])), Vector((0, 0, -1)))
            if y < 800 and top[0] is not None:
                p = np.array(top[0])
        pts.append(p)
        nor.append([math.cos(a), -math.sin(a), 0.25])
    pts = np.array(pts)
    for _ in range(5):
        pts = (np.roll(pts, 1, 0) + 2 * pts + np.roll(pts, -1, 0)) / 4
    nor = np.array(nor) / np.linalg.norm(nor, axis=1)[:, None]
    tang = np.roll(pts, -1, 0) - np.roll(pts, 1, 0)
    tang /= np.linalg.norm(tang, axis=1)[:, None]
    side = np.cross(tang, nor)
    rings = []
    for u, h in ((-1, 0), (-1, 4), (1, 4), (1, 0)):
        rings.append(pts + side * u * half * PX + nor * (lift + h) * PX)
    strap = paint_as(loft("Strap", rings), mat, rough=0.5)
    dress(strap, b, ["spine_01", "spine_02", "spine_03", "pelvis"], rounds=8)
    return strap


# --- hair ---------------------------------------------------------------------------------------


def hair_size(up=226, half=220, front=202, back=222):
    build_boy.HAIR = (np.array([0, 366, -14.0]), (half, up, front, back))


def under_cap(b, d, line_front=300, low=478, drop=70, off=9):
    """The scalp in the hair's colour, below the locks."""
    x, y, f = np.abs(b.co[:, 0]) / PX, d.ground - b.co[:, 2] / PX, -b.co[:, 1] / PX
    line = line_front + (low - line_front) * smooth(80, -110, f) + drop * smooth(150, 200, x) * smooth(-10, 60, f)
    keep = (b.is_head > 0.5) & (y < line) & ~((x > 186) & (y > 380) & (f > -75))
    cap = b.mesh("Cap", keep)
    modify(cap, "SMOOTH", iterations=3)
    n, co = np.zeros(len(cap.data.vertices) * 3), np.zeros(len(cap.data.vertices) * 3)
    cap.data.vertices.foreach_get("normal", n)
    cap.data.vertices.foreach_get("co", co)
    cap.data.vertices.foreach_set("co", co + n * off * PX)
    cap.name = "Hair"
    return paint_as(cap, "hair_cap")


def locks(ends, whorl, seed=5, bend=0.12, name="Hair", mat="hair"):
    rnd = np.random.default_rng(seed)
    old = build_boy.WHORL
    build_boy.WHORL = whorl
    obs = []
    for i, (e, w, lift, thick) in enumerate(ends):
        obs.append(build_boy.lock(e, w, lift + (0.014, -0.012, 0.0)[i % 3], thick, bend=rnd.uniform(-bend, bend)))
    build_boy.WHORL = old
    ob = join(name, obs)
    return paint_as(ob, mat, rough=0.45)


def short_hair(fringe=True, nape=535):
    t = build_boy.towards
    ends = []
    if fringe:
        for x, y, w in ((-132, 330, 56), (-54, 322, 58), (40, 318, 60), (118, 326, 56), (-172, 345, 40), (172, 335, 42), (-94, 308, 44), (-8, 300, 44), (80, 304, 44)):
            ends.append((t(x, y), w, 1.0, 22))
    for s in (1, -1):
        ends.append((t(206 * s, 420, 58), 36, 0.985, 18))
        ends.append((t(214 * s, 372, 30), 48, 1.0, 22))
        ends.append((t(224 * s, 392, -30), 46, 1.0, 22))
        for x, y, f in ((212, 452, -78), (190, 498, -120), (146, nape, -160), (96, nape + 20, -185), (40, nape + 28, -200)):
            ends.append((t(x * s, y, f), 47, 0.995, 22))
        for x, y, f in ((215, 330, -60), (196, 400, -130), (150, 450, -170), (90, 480, -190), (30, 490, -200)):
            ends.append((t(x * s, y, f), 56, 1.02, 20))
    return under_hat(locks(ends, t(14, 130, -40)), 0.08)


def swept_hair(whorl, sides=True):
    """Combed from the hairline to one spot (a bun, or a parting)."""
    t = build_boy.towards
    ends = []
    for x in np.linspace(-168, 168, 11):
        ends.append((t(x, 316 + 40 * (abs(x) / 168) ** 2.2), 36, 1.0, 17))
    for s in (1, -1):
        for x, y, f in ((206, 392, 52), (216, 402, 14), (222, 396, -34), (214, 440, -84), (190, 500, -126), (150, 480, -160), (96, 486, -186), (36, 488, -200)):
            ends.append((t(x * s, y, f), 44, 1.0, 18))
        for x, y, f in ((216, 330, 10), (212, 330, -70), (196, 420, -130), (120, 470, -186), (40, 500, -205)):
            ends.append((t(x * s, y, f), 50, 1.012, 17))
    return locks(ends, whorl, bend=0.05)


def bob(fringe=True):
    """Hair to the chin, over the ears, combed from a side parting."""
    t = build_boy.towards
    ends = []
    for x, y in ((-168, 352), (-136, 338), (-104, 326), (-72, 318), (-38, 314), (-4, 314), (32, 318), (66, 324), (102, 332), (136, 342), (168, 354)):
        ends.append((t(x, y), 40, 1.0, 18))
    for s in (1, -1):
        for x, y, f in ((196, 520, 72), (208, 540, 44), (214, 552, 10), (212, 560, -28), (204, 566, -66), (184, 572, -104), (150, 578, -144), (106, 582, -176), (56, 584, -196), (12, 584, -204)):
            ends.append((t(x * s, y, f), 46, 1.12, 22))
        for x, y, f in ((212, 440, 30), (216, 450, -40), (196, 460, -120), (130, 470, -180), (50, 480, -205)):
            ends.append((t(x * s, y, f), 60, 1.10, 20))
    ob = locks(ends, t(50, 175, 20), bend=0.05)
    return under_hat(ob, 0.14)


def under_hat(ob, share):
    """Flat on top, where a hat sits; full below it."""
    mid = Vector(build_boy.D.p(0, 366, -14))
    for v in ob.data.vertices:
        y = build_boy.D.ground - v.co.z / PX
        v.co = mid + (v.co - mid) * (1 - share * float(smooth(380, 315, y)))
    return ob


def bun(d, x, y, f, r):
    obs = []
    for k in range(9):
        a0 = k / 9 * 2 * math.pi
        path, nor = [], []
        for t in np.linspace(0, 1, 14):
            th = 0.35 + t * 1.75
            a = a0 + t * 1.9
            n = np.array([math.sin(th) * math.cos(a), math.sin(th) * math.sin(a), -math.cos(th)])  # x, up, forward
            path.append(d.p(x + n[0] * r, y - n[1] * r, f + n[2] * r * 0.9))
            nor.append([n[0], -n[2], n[1]])
        w = [max(0.6, r * 0.40 * math.sin(math.pi * min(1, 0.12 + 0.8 * t)) ** 0.6) * PX for t in np.linspace(0, 1, 14)]
        obs.append(loft("Lock", clump(path, w, [15 * PX] * 14, nor), (True, True)))
    core = tube("core", [d.p(x, y, f + k * r * 0.9) for k in (-0.92, -0.6, 0, 0.6, 0.92)], [(r * math.sqrt(1 - k * k) * 0.94,) * 2 for k in (0.92, 0.6, 0, 0.6, 0.92)], 24, 2.0, across=(0, 0, 1))
    paint_as(core, "hair_cap")
    core.name = "Hair"
    return paint_as(join("Hair", obs), "hair")


def plait(d, b, side):
    """Three strands, from behind the ear down over the chest."""
    line = np.array([(196, 498, -66), (206, 590, -30), (190, 660, 30), (160, 720, 78), (138, 790, 106), (128, 850, 114), (124, 900, 116)], float)
    t = np.linspace(0, len(line) - 1, 60)
    mid = np.array([[np.interp(k, range(len(line)), line[:, i]) for i in range(3)] for k in t])
    for _ in range(6):
        mid[1:-1] = (mid[:-2] + 2 * mid[1:-1] + mid[2:]) / 4
    obs = []
    for k in range(3):
        path, size = [], []
        for i, m in enumerate(mid):
            u = i / 59
            a = u * 2 * math.pi * 4.2 + k * 2 * math.pi / 3
            wide = 21 * (1 - 0.42 * u)
            path.append(d.p((m[0] + math.sin(a) * wide) * side, m[1], m[2] + math.sin(2 * a) * wide * 0.42 + 8))
            size.append((wide * 0.92, wide * 0.62))
        obs.append(tube("s", path, size, 14, 2.0))
    ob = paint_as(join("Plait", obs), "hair")
    a, c = mid[-1], mid[-1] + [0, 74, 4]
    tail = pod("Plait", d, [(a[0] * side, a[1] - 6, a[2] + 8), ((a[0] + 2) * side, a[1] + 34, a[2] + 12), (c[0] * side, c[1], c[2] + 4)], [(9, 9), (19, 14), (3, 3)], 14)
    paint_as(tail, "hair")
    bow = []
    for s in (1, -1):
        bow.append(pod("Plait", d, [((a[0] + 3 * s) * side, a[1] + 4, a[2] + 24), ((a[0] + 26 * s) * side, a[1] - 8, a[2] + 26), ((a[0] + 44 * s) * side, a[1] - 2, a[2] + 20)], [(5, 5), (17, 9), (13, 7)], 14))
        bow.append(pod("Plait", d, [((a[0] + 2 * s) * side, a[1] + 6, a[2] + 24), ((a[0] + 14 * s) * side, a[1] + 34, a[2] + 24), ((a[0] + 24 * s) * side, a[1] + 58, a[2] + 20)], [(5, 4), (10, 4), (11, 3)], 14))
    paint_as(join("Plait", bow), "ribbon")
    return ob


def beard(d, b, long=60, moustache=True, full=True):
    at = surface(d, b)
    obs = []
    rnd = np.random.default_rng(2)

    def tuft(x, y, dx, dy, w, thick, out=10):
        p, n = at(x, y, -5.0)
        n = n / np.linalg.norm(n)
        path, nor = [], []
        for t in np.linspace(0, 1, 9):
            path.append(p + np.array([dx * t, 0, -dy * t]) * PX + n * out * math.sin(math.pi * min(1, t * 0.8 + 0.1)) * PX + np.array([0, -1, 0]) * 6 * t * PX)
            nor.append(n)
        ws = [max(0.5, w * min(1, 0.55 + t * 1.6) * (1 - t**2.4)) * PX for t in np.linspace(0, 1, 9)]
        obs.append(loft("Lock", clump(path, ws, [thick * PX] * 9, nor, 6), (True, True)))

    if full:
        for row, (y0, k) in enumerate(((604, 1.0), (590, 0.95), (574, 0.8))):
            for x in np.linspace(-128, 128, 19):
                if row == 2 and abs(x) < 70:
                    continue
                y = y0 - 0.0052 * x * x * (1.0 + 0.25 * row) + 6
                tuft(x, y, x * 0.02 + rnd.uniform(-5, 5), long * k * (1 - 0.0000195 * x * x) + rnd.uniform(-9, 9), 15, 13, 14)
        for s in (1, -1):
            for x, y in ((146, 534), (158, 520), (152, 500), (168, 494), (160, 474), (176, 464), (170, 442), (184, 434), (180, 412), (190, 404)):
                tuft(x * s, y, rnd.uniform(-3, 5) * s, 54, 14, 11, 8)
    if moustache:
        for s in (1, -1):
            for x, y, dx, dy, w in ((10, 520, 52, 20, 12), (12, 528, 60, 14, 12), (8, 514, 40, 22, 10), (16, 534, 62, 4, 9)):
                tuft(x * s, y, dx * s, dy, w, 13, 13)
    return paint_as(join("Beard", obs), "beard")


# --- on the head --------------------------------------------------------------------------------


def lathe(d, rows, mat, name="Hat", n=64, wave=None, half=222, deep=216, mid=-14, tilt=0.0, caps=(False, True)):
    """rows: (size, y, shift forward). wave(angle, row) scales the ring."""
    a = np.arange(n) / n * 2 * math.pi
    rings = []
    for i, (k, y, shift) in enumerate(rows):
        g = k * (wave(a, i) if wave else 1.0)
        x, f = np.cos(a) * half * g, np.sin(a) * deep * g
        rings.append(np.array([d.p(xi, min(y + tilt * fi / deep, 660), mid + shift + fi) for xi, fi in zip(x, f)]))
    ob = loft(name, rings, caps)
    if n <= 64:
        modify(ob, "SUBSURF", levels=1, render_levels=1)
    return paint_as(ob, mat)


def peak(d, y, mat, long=86, wide=0.62, drop=26, half=222, deep=216, mid=-14):
    """The stiff brim over the eyes."""
    rings = []
    a = np.linspace(-wide, wide, 25)
    for lift in (0, 5):
        for t in (0, 0.35, 0.7, 0.93, 1.0):
            row = []
            for v in a:
                k = v / wide
                reach = long * t * math.sqrt(max(0, 1 - k * k * 0.98))
                ang = v * math.pi / 2 * 1.0
                x, f = math.sin(ang) * half * 0.99, math.cos(ang) * deep * 0.99
                row.append(d.p(x + math.sin(ang) * reach * 0.35, y + drop * t * t * (1 - 0.5 * k * k) + 9 * k * k - lift, mid + f + reach))
            rings.append(np.array(row))
    ring_ = rings[:5] + rings[:4:-1]
    return paint_as(loft("Hat", ring_ + [ring_[0]], closed=False), mat, rough=0.3)


def belt(d, b, y, belly, mat, high=22, deep=7, grow=9):
    """A sash round the waist; also tells the skirt where the waist is."""
    x, f, k = waist(belly, grow)
    a = np.linspace(0, 2 * math.pi, 72, endpoint=False)
    line = [d.p(np.sign(math.cos(v)) * abs(math.cos(v)) ** 0.87 * x, y, (f + k) / 2 + np.sign(math.sin(v)) * abs(math.sin(v)) ** 0.87 * (f - k) / 2) for v in a]
    band = paint_as(hoop("Belt", line, high, deep), mat)
    dress(band, b, ["spine_01", "spine_02", "pelvis"])


def waist(belly, grow=0.0):
    return 139 * (1 + (belly - 1) * 0.6) + grow, 117 * belly + grow, -105 - grow


def scarf(d, b, mat="scarf"):
    """A headscarf: a shell round the head, open at the face, knotted under the chin."""
    c, (hw, up, front, back) = np.array([0, 372, -14.0]), (230, 206, 204, 220)
    n = 72
    a = np.arange(n) / n * 2 * math.pi
    rim = []
    at = surface(d, b)
    for t in a:
        x = math.cos(t) * (176 if math.sin(t) > 0 else 168)
        y = 460 - math.sin(t) * (164 if math.sin(t) > 0 else 196)
        low = smooth(480, 650, y)
        f = 92 * (1 - low) + 96 * low if math.sin(t) < 0 else 92 + 84 * math.sin(t) ** 1.4
        if y < 600:
            f = max(f, -at(x, y)[0][1] / PX + 7)
        rim.append((x, y, f))
    rim = np.array(rim)
    rings = []
    pole = np.array([0, 0.18, -1.0]) / np.linalg.norm([0, 0.18, -1.0])
    for u in np.linspace(0.02, 1, 26):
        row = []
        for i, t in enumerate(a):
            q = rim[i]
            e = np.array([q[0], c[1] - q[1], q[2] - c[2]])
            e /= np.linalg.norm(e)
            ang = math.acos(np.clip(pole @ e, -1, 1))
            v = (math.sin((1 - u) * ang) * pole + math.sin(u * ang) * e) / math.sin(ang)
            size = np.array([hw, up if v[1] > 0 else 300, front if v[2] > 0 else back])
            r = 1 / math.sqrt(((v / size) ** 2).sum())
            p = c + np.array([v[0], -v[1], v[2]]) * r
            goal = q
            k = float(smooth(0.72, 1.0, u))
            p = p * (1 - k) + goal * k
            # Folds that run to the knot.
            down = float(smooth(420, 640, p[1]))
            ripple = (3.0 * math.sin(t * 9 + u * 3) + 2.0 * math.sin(t * 17)) * (0.25 + down) * math.sin(math.pi * min(1, u * 1.05))
            p = p + np.array([v[0], -v[1], v[2]]) * ripple
            row.append(d.p(*p))
        rings.append(np.array(row))
    # Nowhere closer than a little above the skin.
    tree = BVHTree.FromPolygons([Vector(v) for v in b.co], b.base.faces)
    mid = Vector(d.p(0, 440, 0))
    for r in rings:
        for i, v in enumerate(r):
            way = Vector(v) - mid
            far, o = 0.0, mid
            for _ in range(8):
                hit = tree.ray_cast(o, way.normalized())
                if hit[0] is None or d.ground - hit[0].z / PX > 636:
                    break
                if abs(hit[0].x) < 208 * PX:  # not her ears: they are left out under the scarf
                    far = (hit[0] - mid).length
                o = hit[0] + way.normalized() * 1e-5
            if 0 < way.length < far + 9 * PX and d.ground - v[2] / PX < 640:
                r[i] = np.array(mid + way.normalized() * (far + 9 * PX))
    # A rolled edge round the face.
    face = np.array([0, 460, 0.0])
    for k, f in ((1.0, 9), (0.975, 13), (0.95, 9), (0.95, -6), (0.985, -26)):
        rings.append(np.array([d.p(*(face + (q - face) * [k, k, 1] + [0, 0, f])) for q in rim]))
    ob = paint_as(loft("Hat", rings, (True, False)), mat)
    knot = [pod("Hat", d, [(-26, 664, 112), (0, 662, 124), (26, 666, 112)], [(18, 17), (24, 22), (17, 16)], 20, round_start=True)]
    for s in (1, -1):
        knot.append(pod("Hat", d, [(10 * s, 668, 116), (42 * s, 706, 116), (66 * s, 762, 112)], [(12, 10), (27, 9), (40, 5)], 20))
    paint_as(join("Hat", knot), mat)
    return ob


def wreath(d):
    """Poppies, cornflowers and daisies on a ring of leaves, with ribbons behind."""
    rnd = np.random.default_rng(4)

    def spot(a, up=0.0, out=0.0):
        y = 246 - 26 * math.sin(a) - up
        k = 1.0 + out
        return np.array([math.cos(a) * 208 * k, y, -20 + math.sin(a) * 200 * k])

    leaves, petals = [], {"poppy": [], "blue": [], "daisy": [], "gold": []}

    def blade(a, b_, n, w, thick, cup=6.0):
        path, nor = [], []
        for t in np.linspace(0, 1, 6):
            path.append(d.p(*(a + (b_ - a) * t + n * cup * math.sin(math.pi * t))))
            nor.append([n[0], -n[2], -n[1]])
        return loft("l", clump(path, [max(0.6, w * math.sin(math.pi * (0.12 + 0.8 * t)) ** 0.7) * PX for t in np.linspace(0, 1, 6)], [thick * PX] * 6, nor, 5), (True, True))

    for i in range(64):
        a = i / 64 * 2 * math.pi
        p = spot(a, rnd.uniform(-10, 12), 0.0)
        n = np.array([math.cos(a), -0.35, math.sin(a)])
        along = np.array([-math.sin(a), 0, math.cos(a)]) * rnd.choice((-1, 1)) * rnd.uniform(26, 42) + np.array([0, rnd.uniform(-24, 20), 0]) + n * rnd.uniform(0, 16)
        leaves.append(blade(p, p + along, n, 11, 4))
    order = ["poppy", "daisy", "blue"] * 6
    for i, kind in enumerate(order):
        a = (i + 0.5) / len(order) * 2 * math.pi
        n = np.array([math.cos(a), -0.42, math.sin(a)])
        n /= np.linalg.norm(n)
        p = spot(a, rnd.uniform(-5, 7), 0.05) + n * 8
        side = np.array([-math.sin(a), 0, math.cos(a)])
        up = np.cross(n, side)
        count, long, w = {"poppy": (5, 40, 25), "daisy": (11, 30, 7.5), "blue": (9, 27, 8.5)}[kind]
        for k in range(count):
            t = k / count * 2 * math.pi + rnd.uniform(-0.1, 0.1)
            way = side * math.cos(t) + up * math.sin(t)
            petals[kind].append(blade(p, p + way * long + n * (9 if kind != "daisy" else 3), n, w, 3, 3))
        heart = tube("h", [d.p(*(p + n * h)) for h in (0, 6, 11, 13)], [(9, 9), (10, 10), (7, 7), (1, 1)], 12, 2.0, across=(0.1, 0.2, 1))
        petals["gold" if kind != "poppy" else "blue"].append(heart)
    paint_as(join("Hat", leaves), "leaf")
    for kind, obs in petals.items():
        paint_as(join("Hat", obs), "petal_" + kind)
    for i, x in enumerate((-60, -30, 0, 30, 60)):
        path = [d.p(x + 6 * math.sin(t * 5 + i), 252 + t * 330, -218 - 26 * math.sin(t * 2.2) + 60 * t * t) for t in np.linspace(0, 1, 14)]
        rib = loft("Hat", clump(path, [12 * PX] * 14, [2.5 * PX] * 14, [[0, 1, 0.1]] * 14, 4), (True, True))
        paint_as(rib, "ribbon" if i % 2 == 0 else "ribbon_blue")


def glasses(d, EYE, r=58):
    f = EYE[2] + EYE[3] + 16
    obs = []
    for s in (1, -1):
        a = np.linspace(0, 2 * math.pi, 41)
        obs.append(cord("Glasses", [d.p((EYE[0] - 2 + math.cos(t) * r) * s, EYE[1] + 2 + math.sin(t) * r * 0.95, f - 0.0016 * (EYE[0] + math.cos(t) * r) ** 2) for t in a], 4.2, 8))
        obs.append(cord("Glasses", [d.p(x * s, y, k) for x, y, k in ((EYE[0] + r - 2, EYE[1] - 6, f - 36), (196, EYE[1] - 10, 96), (222, EYE[1] - 12, 20), (226, EYE[1] - 4, -26))], 3.6, 8))
    x0 = EYE[0] - 2 - r
    obs.append(cord("Glasses", [d.p(x, EYE[1] - 8 - 9 * (1 - (x / x0) ** 2), f + 1) for x in np.linspace(-x0 - 2, x0 + 2, 9)], 4.0, 8))
    return paint_as(join("Glasses", obs), "metal", rough=0.25)


def earrings(d, b):
    at = surface(d, b)
    for s in (1, -1):
        p, _ = at(218 * s, 484, 4.0)
        ball = pod("Glasses", d, [(p[0] / PX, 484, -p[1] / PX + 3), (p[0] / PX, 502, -p[1] / PX + 3)], [(8, 8), (8, 8)], 12, round_start=True)
        paint_as(ball, "metal", rough=0.25)


# --- in the hands -------------------------------------------------------------------------------


def block(name, d, mid, size, mat, round_=8):
    """A box with rounded edges; mid in drawing units, size (x, y, f) in units of the picture."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=d.p(*mid))
    ob = bpy.context.object
    ob.scale = (size[0] * PX, size[2] * PX, size[1] * PX)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    modify(ob, "BEVEL", width=round_ * PX, segments=3)
    bpy.ops.object.shade_smooth_by_angle()
    ob.name = name
    return paint_as(ob, mat)


def satchel(d, side):
    x = 186 * side
    block("Bag", d, (x, 1120, 6), (76, 176, 216), "leather_bag", 16)
    block("Bag", d, (x + 20 * side, 1092, 6), (60, 104, 224), "leather_bag", 12)
    for f in (-52, 64):
        block("Bag", d, (x + 48 * side / d.wide, 1112, f), (12, 74, 22), "sole", 4)
        block("Bag", d, (x + 53 * side / d.wide, 1128, f), (10, 20, 26), "metal", 3)
    for i, (f, up) in enumerate(((-34, 0), (6, 12), (44, 4))):
        block("Bag", d, (x - 6 * side + i * 6 * side, 1062 - up, f), (5, 84, 92), "paper", 1.5)


def basket(d, hand=(338, 1150, 40)):
    """A woven basket with red apples, hanging from the left hand."""
    top = d.p(*hand)
    top = np.array([top[0] / PX, d.ground - top[2] / PX - 26, -top[1] / PX - 4])
    base = Draw(d.ground)
    rim = top[1] + 150
    a = np.arange(56) / 56 * 2 * math.pi
    rings = []
    for y, r in ((108, 70), (108, 92), (90, 104), (60, 118), (30, 126), (8, 128), (0, 134), (-8, 134), (-12, 128), (-8, 120), (6, 116), (40, 108)):
        rings.append(np.array([base.p(top[0] + math.cos(t) * r * 0.86, rim + y, top[2] + math.sin(t) * r * 1.12) for t in a]))
    paint_as(loft("Basket", rings, (True, True)), "wicker")
    bow = [base.p(top[0], rim - math.sin(t) * 158 + 14, top[2] + math.cos(t) * 138) for t in np.linspace(0, math.pi, 30)]
    paint_as(cord("Basket", bow, 9, 10), "wicker")
    for x, f in ((-42, -62), (40, -50), (-36, 12), (42, 20), (-20, 78), (36, 82), (4, -18)):
        ball = [base.p(top[0] + x, rim - 14 + 42 * math.cos(t) * (1 - 0.16 * math.exp(-t * 5)), top[2] + f) for t in np.linspace(0.02, math.pi - 0.02, 12)]
        paint_as(loft("Basket", [ring(p, [PX, 0, 0], [0, PX, 0], 44 * math.sin(t), 44 * math.sin(t), 18, 2.0) for p, t in zip(ball, np.linspace(0.02, math.pi - 0.02, 12))], (True, True)), "apple", rough=0.3)


import bpy  # noqa: E402


def sash_half(d, b, ob, points, mat, half):
    """A dungaree strap: from the bib over the shoulder and down the back to the waist."""
    at = onto(ob)
    pts, nor = [], []
    for x, y in points:
        p, n = at(d, x, y, 6.0)
        pts.append(p)
        nor.append(n)
    x = points[-1][0]
    p, n = at(d, x, 0, 6.0, (0, 0, -1), d.p(x, 600, -14))
    pts.append(p)
    nor.append(n)
    for k, y in ((1.0, 712), (0.95, 760), (0.8, 850), (0.62, 950), (0.55, 1000)):
        p, n = at(d, x * k, y, 6.0, (0, -1, 0))
        pts.append(p)
        nor.append(n)
    pts, nor = np.array(pts), np.array(nor)
    t = np.linspace(0, len(pts) - 1, 40)
    fine = np.array([[np.interp(k, range(len(pts)), pts[:, i]) for i in range(3)] for k in t])
    way = np.array([[np.interp(k, range(len(pts)), nor[:, i]) for i in range(3)] for k in t])
    for _ in range(3):
        fine[1:-1] = (fine[:-2] + 2 * fine[1:-1] + fine[2:]) / 4
    way /= np.linalg.norm(way, axis=1)[:, None]
    tang = np.gradient(fine, axis=0)
    tang /= np.linalg.norm(tang, axis=1)[:, None]
    side = np.cross(tang, way)
    rings = [np.array([p + s * u * half * PX + n * h * PX for u, h in ((-1, -5), (-1, 3), (0, 4), (1, 3), (1, -5))]) for p, s, n in zip(fine, side, way)]
    strap = paint_as(loft("Strap", rings), mat)
    dress(strap, b, ["spine_01", "spine_02", "spine_03", "pelvis", "clavicle_l", "clavicle_r"], rounds=6)


def around_shirt(belly, y0, y1, grow):
    rows = [(y, w * (1 + (belly - 1) * 0.6 * float(smooth(780, 940, y))) + grow, f * (1 + (belly - 1) * float(smooth(780, 940, y))) + grow, k - grow) for y, w, f, k in build_boy.SHIRT if y0 <= y <= y1]
    return rows


def vest(d, b, shirt, belly):
    """A waistcoat: a shell over the shirt, open at the neck, without sleeves; buttons and a watch chain."""
    rows = around_shirt(belly, 700, 1080, 9)
    ob = rows_tube(d, "Vest", d.rows(rows), 96)
    cut(ob, d.p(0, 1072), (0, 0, -1))
    cut(ob, d.p(0, 704), (0, 0, 1))
    modify(ob, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")
    for s in (1, -1):  # arm holes and the V of the neck
        hole = tube("hole", [d.p(x * s, 806 - (x - 150) * 0.2, -6) for x in (106, 150, 260)], d.sizes([(66, 74)] * 3), 40, 2.0)
        carve_open(ob, hole)
    v = loft("v", [np.array([d.p(x, y, f) for x, y in ((-62, 640), (62, 640), (62, 700), (3, 870), (-3, 870), (-62, 700))]) for f in (20, 260)], (True, True))
    carve_open(ob, v)
    modify(ob, "SOLIDIFY", thickness=7 * PX, offset=0, use_rim=True)
    paint_as(ob, "vest")
    dress(ob, b, still=lambda c: True)
    at = onto(ob)
    for y in (900, 944, 988, 1032):
        bead(at, d, 0, y, 9, "metal", b)
    pts = []
    for t in np.linspace(0, 1, 18):
        p, _ = at(d, 6 + 84 * t, 946 + 10 * t + 34 * math.sin(math.pi * t), 5.0)
        if p is not None:
            pts.append(p)
    chain = paint_as(cord("Chain", pts, 3.6, 8), "metal")
    dress(chain, b, ["spine_01", "spine_02", "spine_03"], rounds=1)


def carve_open(ob, tool):
    """Cuts the tool's shape out of an open shell."""
    tree = BVHTree.FromPolygons([v.co for v in tool.data.vertices], [p.vertices for p in tool.data.polygons])
    way = Vector((0.13, 0.31, 0.94)).normalized()

    def inside(c):
        n, o = 0, Vector(c)
        while n < 40:
            hit = tree.ray_cast(o, way)
            if hit[0] is None:
                return n % 2 == 1
            o = hit[0] + way * 1e-5
            n += 1
        return False

    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if inside(v.co)], context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    bpy.data.objects.remove(tool)
    # Even edges: every rim point moves between its neighbours on the rim.
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    rim = {v: [e.other_vert(v) for e in v.link_edges if e.is_boundary] for v in bm.verts if v.is_boundary}
    for _ in range(14):
        new = {v: (v.co * 2 + n[0].co + n[1].co) / 4 for v, n in rim.items() if len(n) == 2}
        for v, co in new.items():
            v.co = co
    bm.to_mesh(ob.data)
    bm.free()


def apron(d, b, coat, belly):
    """A bib apron: a bib on the jacket, and a skirt of its own in front, tied behind."""
    at = onto(coat)
    flat(at, d, [(-74, 806), (74, 806), (86, 900), (120, 990), (-120, 990), (-86, 900)], "apron", b, 6.0)
    rings = []
    a = np.linspace(0.02 * math.pi, 0.98 * math.pi, 48)
    for t in np.linspace(0, 1, 10):
        y = 962 + 390 * t
        k = 166 * (1 + (belly - 1) * 0.35) + 44 * math.sin(t * math.pi / 2)
        g = (1 + 0.02 * t * np.sin(a * 13)) * (1 - 0.10 * np.abs(np.cos(a)) ** 6)
        rings.append(np.array([d.p(math.cos(v) * k * gi, y, math.sin(v) * k * 0.95 * gi - 6) for v, gi in zip(a, g)]))
    ob = paint_as(loft("Apron", rings, closed=False), "apron")
    modify(ob, "SOLIDIFY", thickness=5 * PX, offset=0, use_rim=True)
    dress(ob, b, legs=0.35, rounds=40, still=lambda c: True)
    line = np.linspace(0, 2 * math.pi, 72, endpoint=False)
    k = 170 * (1 + (belly - 1) * 0.35)
    band = paint_as(hoop("Belt", [d.p(math.cos(v) * k, 966, -4 + math.sin(v) * k * (0.94 if math.sin(v) > 0 else 0.80)) for v in line], 11, 5), "apron")
    dress(band, b, ["spine_01", "spine_02", "pelvis"])
    for s in (1, -1):
        bow = pod("Bow", d, [(4 * s, 966, -142), (36 * s, 948, -150), (56 * s, 962, -146)], [(8, 6), (24, 9), (15, 7)], 16)
        end = pod("Bow", d, [(4 * s, 968, -142), (20 * s, 1020, -152), (26 * s, 1066, -158)], [(7, 5), (13, 4), (14, 3)], 14)
        for part in (bow, end):
            dress(paint_as(part, "apron"), b, ["pelvis", "spine_01"], rounds=1)
