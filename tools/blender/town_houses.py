"""Houses that stand joined in rows along the English town's streets: each has its own width, height, wall,
door and roof line, and walls that go on 1.2 m into the ground, so that a row can climb a hill. Used by
build_england.py, whose parts they are made of. Metres, z up, fronts face +Y."""
import math
import random

import bpy
from mathutils import Matrix, Vector

DEEP = 2.2
FOOT = -1.2


# name: width, eaves, how far the roof rises, wall, door, ground floor window, roof, chimneys (x, pots)
HOUSES = {
    "town_a": (4.0, 4.4, 1.7, "brick", "gloss_green", "bay", "side", ((-1.6, 2),)),
    "town_b": (3.4, 4.9, 1.9, "whitewash", "gloss_blue", "sash", "front", ((1.1, 1),)),
    "town_c": (4.6, 4.3, 2.0, "ashlar", "gloss_red", "sash", "dormers", ((-1.9, 3),)),
    "town_d": (3.8, 6.1, 1.5, "stucco", "gloss_blue", "bay", "side", ((1.5, 3),)),
    "town_e": (3.6, 3.65, 1.7, "whitewash", "gloss_red", "sash", "side", ((-1.4, 1),)),
    "town_f": (4.4, 5.1, 1.9, "brick_dark", "gloss_cream", "bay", "dormers", ((1.8, 2),)),
}


def turned(part, mark, angle):
    """Turns everything a builder got since `mark` round the house's middle."""
    rot = Matrix.Rotation(angle, 3, "Z")
    for i in range(mark, len(part.verts)):
        part.verts[i] = tuple(rot @ Vector(part.verts[i]))
        if part.normals[i] is not None:
            part.normals[i] = tuple(rot @ Vector(part.normals[i]))


def dormer(kit, b, r, x, eaves, rise):
    """A little window house in the roof, its front 0.5 m behind the wall."""
    y, foot = DEEP - 0.55, eaves + rise * 0.55 / DEEP
    high = 1.0
    b.box((x, y - 0.55, foot + high / 2), (0.98, 1.1, high), "gloss_white", bevel=0.01)
    kit.sash(b, Matrix.Identity(3), y + 0.14, x, foot + 0.12, 0.62, 0.78, None, 1)
    for s in (-1, 1):
        r.box((x + s * 0.30, y - 0.55, foot + high + 0.18), (0.74, 1.35, 0.05), "slate", Matrix.Rotation(s * 0.55, 3, "Y"), bevel=0.01, along=1)
    points = [(x + 0.5, y, foot + high), (x - 0.5, y, foot + high), (x, y, foot + high + 0.32)]
    b.face([b.vert(p, (0.9, 0.9, 0.88), Vector((0, 1, 0))) for p in points], [(p[0], p[2]) for p in points], "gloss_white")


def town_house(kit, name):
    wide, eaves, rise, walls, paint, below, top, chimneys = HOUSES[name]
    random.seed(sum(map(ord, name)))
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    b, r = kit.Builder("Walls"), kit.Builder("Roof")
    front, back = Matrix.Identity(3), Matrix.Rotation(math.pi, 3, "Z")
    w = wide / 2
    ridge = eaves + rise
    hole = lambda p: (p[0] - p[2] / 2, p[0] + p[2] / 2, p[1], p[1] + p[3])
    door = -w + 0.85
    middle = (door + 0.5 + w) / 2 + 0.05
    low = eaves < 4
    over = (2.62, 0.82) if low else (2.92, 1.15)
    panes = [(x, over[0], 0.80, over[1]) for x in (-w * 0.48, w * 0.48)]
    if eaves > 5.8:
        panes += [(x, 4.62, 0.80, 0.95) for x in (-w * 0.48, w * 0.48)]
    if below == "sash":
        panes.append((middle, 0.92, min(1.15, w * 0.62), 1.22))
    behind = [(x, z, 0.80, 1.05) for x in (-w * 0.48, w * 0.48) for z in (0.95, over[0])]
    slope = lambda x: eaves + 0.1 + (rise - 0.1) * (1 - abs(x) / DEEP)
    peak = lambda x: eaves + 0.1 + (rise - 0.1) * (1 - abs(x) / w)
    gable = top == "front"
    kit.wall(b, front, DEEP, -w, w, 0, eaves + 0.1, [hole(p) for p in panes] + [(door - 0.5, door + 0.5, 0.12, 2.45)], walls, top=peak if gable else None)
    kit.wall(b, back, DEEP, -w, w, 0, eaves + 0.1, [hole(p) for p in behind], walls, top=peak if gable else None)
    for k in (1, 3):
        side = Matrix.Rotation(math.pi / 2 * k, 3, "Z")
        kit.wall(b, side, w, -DEEP, DEEP, FOOT, eaves + 0.1, [], walls, top=None if gable else slope)
    # The foundation shows where the hill falls away.
    for turn in (front, back):
        kit.wall(b, turn, DEEP + 0.03, -w, w, FOOT, 0.24, [], "sandstone")
    for p in panes:
        kit.sash(b, front, DEEP, *p)
    for p in behind:
        kit.sash(b, back, DEEP, *p)
    if gable:
        kit.sash(b, front, DEEP + 0.13, 0, eaves + 0.25, 0.5, 0.66, "sandstone", 0)
    kit.front_door(b, door, DEEP, paint, not low)
    if below == "bay":
        kit.bay(b, middle + 0.02, DEEP, walls)
    if not low:
        b.box((0, DEEP + 0.012, 2.62 if below != "bay" else 2.70), (wide, 0.045, 0.09), "sandstone", bevel=0.012, col=kit.grey(0.92))
    if gable:
        kit.roof(r, DEEP, w, eaves, ridge, 0.10, 0.20)
        turned(r, 0, math.pi / 2)
    else:
        kit.roof(r, w, DEEP, eaves, ridge, 0.26, 0.02)
    if top == "dormers":
        for x in (-w * 0.45, w * 0.45):
            dormer(kit, b, r, x, eaves, rise)
    for x, pots in chimneys:
        y = 0.0 if not gable else -1.2
        base = ridge - (0.5 if not gable else 0.5 + rise * abs(x) / w)
        kit.chimney(r, x, y, base, 1.35 + (0.5 + ridge - 0.5 - base if gable else 0), pots)
    kit.downpipe(r, w - 0.12, DEEP, eaves)
    b.build(root)
    r.build(root)


def shed(kit, name, paint):
    """A garden shed or a beach hut, 2 x 1.8 m: upright boards, a felt roof, a plank door."""
    random.seed(4)
    b = kit.Builder(name)
    w, d, eaves, ridge = 1.0, 0.9, 1.75, 2.45
    for k in range(4):
        turn = Matrix.Rotation(math.pi / 2 * k, 3, "Z")
        half, off = (w, d) if k % 2 == 0 else (d, w)
        count = round(half * 2 / 0.2)
        for i in range(count):
            u = -half + (i + 0.5) * half * 2 / count
            high = eaves + ((ridge - eaves) * (1 - abs(u) / half) if k % 2 == 0 else 0)
            b.box(turn @ Vector((u, off - 0.02, high / 2 - 0.15)), (half * 2 / count - 0.012, 0.05, high + 0.30), paint, turn, kit.grey(random.uniform(0.85, 1.05)), 0.008, 2)
    b.box((0, d + 0.02, 0.92), (0.76, 0.05, 1.62), "gloss_white", bevel=0.01)
    for k in range(4):
        b.box((-0.27 + k * 0.18, d + 0.045, 0.92), (0.165, 0.03, 1.50), paint, None, kit.grey(0.8), 0.006, 2)
    b.tube([(0.24, d + 0.07, 0.86), (0.24, d + 0.11, 0.92), (0.24, d + 0.07, 0.98)], [0.012] * 3, "iron_black", 6)
    for s in (-1, 1):
        slant = math.atan2(ridge - eaves, w)
        long = math.hypot(w, ridge - eaves) + 0.18
        b.box((s * w * 0.55, 0, (eaves + ridge) / 2 + 0.03), (long, d * 2 + 0.34, 0.05), "slate", Matrix.Rotation(s * slant, 3, "Y"), bevel=0.01, along=1)
        b.box((s * w * 0.55, d + 0.17, (eaves + ridge) / 2 - 0.01), (long, 0.04, 0.13), "gloss_white", Matrix.Rotation(s * slant, 3, "Y"), bevel=0.008)
    b.build()


def steps(kit):
    """One stone step, 1.7 m wide: worn in the middle by feet."""
    random.seed(2)
    b = kit.Builder("Step")
    x = -0.85
    for w in (0.78, 0.36, 0.56):
        b.box((x + w / 2, 0, -0.10), (w - 0.012, 0.385, 0.24), "sandstone", None, kit.grey(random.uniform(0.84, 1.0)), 0.025, 0, 0.006)
        x += w
    b.build()


def veg_bed(kit, bv):
    """A raised bed, 2 x 1 m, with a row of cabbages and two rows of leeks."""
    random.seed(9)
    b = kit.Builder("VegBed")
    for s in (-1, 1):
        b.box((0, s * 0.5, 0.08), (2.04, 0.05, 0.26), "wood", None, kit.grey(0.9), 0.01)
        b.box((s * 1.0, 0, 0.08), (0.05, 1.0, 0.26), "wood", None, kit.grey(0.8), 0.01)
    b.box((0, 0, 0.06), (1.94, 0.96, 0.22), "soil", bevel=0.03, jitter=0.01)
    for k in range(5):
        at = Vector((-0.78 + k * 0.39, 0.22, 0.17))
        bv.petals(b, at, Vector((0.05, 0.1, 1)), 6, 0.19, 0.17, 0.35, "cabbage", 2)
        bv.petals(b, at + Vector((0, 0, 0.03)), Vector((0, 0, 1)), 5, 0.10, 0.12, 1.1, "cabbage", 2)
    for row in (-0.12, -0.34):
        for k in range(9):
            at = Vector((-0.84 + k * 0.21, row + random.uniform(-0.02, 0.02), 0.16))
            for _ in range(5):
                a = random.uniform(0, math.tau)
                bv.blade(b, at, Vector((math.cos(a), math.sin(a), 0)) * random.uniform(0.2, 0.7), random.uniform(0.24, 0.38), 0.034, random.random(), 2)
    b.build()
