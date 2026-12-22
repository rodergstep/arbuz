"""What stands in the landscape round the village: the windmill and its turning sails, a rail fence for
the fields, boulders, a willow, and lighter trees and wheat for farther away. Used by build_village.py.
Metres, z up. The windmill's sails face -Y (south in the game)."""
import math
import random

from mathutils import Matrix, Vector

from river_things import leaf, log, stone, tone
from village_car import tubes_out

GREY = (0.70, 0.67, 0.62)  # Boards that have stood in the weather for fifty years.


def old(low=0.72, high=1.05, by=GREY):
    t = tone(low, high)
    return tuple(a * b for a, b in zip(t, by))


# --- the windmill ----------------------------------------------------------------------------------

BODY = (1.85, 1.62)  # Half its width at the floor and under the roof.
FLOOR, EAVES, RIDGE = 1.15, 6.3, 8.35
HUB = Vector((0, -2.35, 5.75))


def windmill(b):
    # A crib of crossed logs carries the post.
    for k in range(5):
        z = 0.10 + k * 0.23
        for s in (-1.35, 1.35):
            ends = ((-1.75, s, z), (1.75, s, z)) if k % 2 else ((s, -1.75, z), (s, 1.75, z))
            log(b, ends, 0.135, old(0.55, 0.75))
    stone(b, Vector((1.5, -1.6, 0.0)), 0.32, 3, "stone")
    stone(b, Vector((-1.6, 1.5, 0.0)), 0.36, 8, "stone")
    # Upright boards, each a little out of line.
    count = 13
    tall = EAVES - FLOOR
    for side in range(4):
        turn = Matrix.Rotation(math.tau * side / 4, 3, "Z")
        for k in range(count):
            u = (k + 0.5) / count * 2 - 1
            low, top = Vector((BODY[0] * u, -BODY[0], FLOOR)), Vector((BODY[1] * u, -BODY[1], EAVES))
            along = (top - low).normalized()
            rot = Matrix.Rotation(math.atan2(along.x, along.z), 3, "Y") @ Matrix.Rotation(-math.atan2(along.y, along.z), 3, "X")
            middle = (low + top) / 2 + Vector((0, random.uniform(-0.012, 0.012), random.uniform(-0.05, 0.02)))
            b.box(turn @ middle, (2 * BODY[0] / count * 0.965, 0.05, tall), "wood", turn @ rot, old(), 0.008)
        for z, half in ((FLOOR + 0.05, BODY[0] + 0.03), (EAVES - 0.05, BODY[1] + 0.03)):
            b.box(turn @ Vector((0, -half, z)), (half * 2 + 0.16, 0.13, 0.17), "wood", turn, old(0.6, 0.75), 0.015)
        for s in (-1, 1):
            low, top = turn @ Vector((s * BODY[0], -BODY[0], FLOOR)), turn @ Vector((s * BODY[1], -BODY[1], EAVES))
            b.tube([low, top], [0.085, 0.08], "wood", 8, old(0.6, 0.75))
    # Gables front and back, closed with boards cut to the slope.
    half = BODY[1] + 0.05
    for y in (-BODY[1], BODY[1]):
        for k in range(count):
            u = (k + 0.5) / count * 2 - 1
            high = (RIDGE - EAVES - 0.12) * (1 - abs(u))
            if high > 0.08:
                b.box((half * u, y, EAVES + high / 2), (2 * half / count * 0.965, 0.05, high), "wood", None, old(), 0.008, 2)
    # Roof of long split shingles in courses.
    rows = 8
    run, rise = BODY[1] + 0.42, RIDGE - EAVES + 0.42
    slope = math.atan2(rise, run)
    length = math.hypot(run, rise)
    for s in (-1, 1):
        for r in range(rows):
            t = (r + 0.5) / rows
            centre = Vector((s * run * (1 - t), 0, RIDGE - rise * (1 - t) + 0.05))
            y = -BODY[1] - 0.42 + random.uniform(0, 0.1)
            while y < BODY[1] + 0.36:
                w = random.uniform(0.17, 0.27)
                rot = Matrix.Rotation(s * (slope - 0.09), 3, "Y")
                at = centre + Vector((random.uniform(-0.015, 0.015), y + w / 2, random.uniform(-0.01, 0.015)))
                b.box(at, (length / rows * 1.42, w * 0.95, 0.032), "wood", rot, old(0.55, 0.95, (0.60, 0.56, 0.50)), 0.006, 0)
                y += w
    b.box((0, 0, RIDGE + 0.12), (0.26, BODY[1] * 2 + 0.95, 0.09), "wood", None, old(0.6, 0.7), 0.02)
    # The axle's head comes out under the gable.
    b.tube([(0, -1.2, HUB.z), (0, HUB.y - 0.12, HUB.z)], [0.17, 0.15], "wood", 12, old(0.55, 0.65), "log_end")
    b.box((0, -BODY[1] - 0.12, HUB.z), (0.62, 0.22, 0.62), "wood", None, old(0.6, 0.7), 0.02)
    # A small window, and the door with its stair on the east side.
    for w, h, y, mat, col in ((0.52, 0.62, 0.055, "wood", old(0.95, 1.05)), (0.38, 0.48, 0.09, "glass", (1, 1, 1))):
        b.box((0.0, -BODY[0] + 0.05 - y, 3.35), (w, 0.05, h), mat, None, col, 0.008)
    lean = Matrix.Rotation(math.atan2(BODY[0] - BODY[1], tall), 3, "Y")
    x = BODY[0] - 0.04
    b.box((x, 0.2, FLOOR + 1.05), (0.09, 0.95, 2.0), "wood", lean.inverted(), old(0.95, 1.1, (0.62, 0.47, 0.33)), 0.01)
    for z in (0.45, 1.65):
        b.box((x + 0.055, 0.2, FLOOR + z), (0.03, 0.85, 0.07), "iron", lean.inverted(), (1, 1, 1), 0.004)
    steps = 6
    for k in range(steps):
        t = (k + 0.5) / steps
        b.box((BODY[0] + 0.30 + (1 - t) * 1.45, 0.2, FLOOR * t + 0.02), (0.28, 1.0, 0.06), "wood", None, old(0.8, 1.0), 0.01)
    for y in (-0.32, 0.72):
        b.tube([(BODY[0] + 1.85, y, -0.1), (BODY[0] + 0.12, y, FLOOR + 0.02)], [0.055, 0.055], "wood", 6, old(0.6, 0.8))


def windmill_sails(b):
    """Four lattice sails round the hub at the origin, turning about Y. Their tips clear the ground."""
    long = 4.9
    for k in range(4):
        turn = Matrix.Rotation(math.tau * k / 4, 3, "Y")
        put = lambda x, y, z, turn=turn: turn @ Vector((x, y, z))
        b.tube([put(0, 0, 0.0), put(0, 0, long)], [0.10, 0.055], "wood", 8, old(0.65, 0.8), "log_end")
        for x in (0.42, 0.82):
            b.box(put(x, -0.02, 2.95), (0.05, 0.035, 3.7), "wood", turn, old(0.85, 1.05), 0.006)
        for n in range(11):
            z = 1.12 + n * 0.366
            b.box(put(0.38, -0.05, z), (0.98, 0.03, 0.055), "wood", turn, old(0.85, 1.1), 0.006)
        # Thin boards fill the inner half, as on a day with a good wind.
        for n in range(5):
            b.box(put(0.62, 0.0, 1.32 + n * 0.366), (0.36, 0.012, 0.31), "wood", turn, old(0.9, 1.15, (0.80, 0.74, 0.62)), 0.003, 0)
    b.tube([(0, 0.16, 0), (0, -0.20, 0)], [0.21, 0.17], "wood", 12, old(0.5, 0.6), "log_end")


# --- fences and stones --------------------------------------------------------------------------------


def rail_fence(b):
    """2.5 m of field fence along X: one post and two split rails that reach the next post."""
    log(b, [(-1.25, 0, -0.35), (-1.25 + random.uniform(-0.03, 0.03), 0.02, 1.08)], 0.065, old(0.7, 0.9), 0.14, 7)
    for z in (0.46, 0.86):
        path = [(-1.38, 0.06, z + 0.02), (0.0, 0.055 + random.uniform(-0.02, 0.02), z - 0.03), (1.38, 0.06, z + 0.03)]
        log(b, path, 0.042, old(0.8, 1.05), 0.14, 6)


def boulders(b):
    """Field stones the frost has pushed up, half in the turf."""
    for at, size, seed in (((0, 0, 0.02), 0.55, 1), ((0.72, 0.24, -0.03), 0.28, 5),
                           ((-0.52, -0.42, -0.04), 0.21, 9)):
        stone(b, Vector(at), size, seed, "stone")


def boulders_b(b):
    """One big erratic block and its splinters."""
    stone(b, Vector((0, 0, 0.0)), 0.78, 12, "stone")
    stone(b, Vector((0.95, -0.35, -0.10)), 0.34, 15, "stone")
    stone(b, Vector((-0.55, 0.75, -0.08)), 0.26, 17, "stone")
    stone(b, Vector((0.55, -0.80, -0.05)), 0.13, 19, "stone")


def outcrop_b(b):
    """A low rib of rock that runs along the slope, mostly under the turf."""
    tilt = Matrix.Rotation(0.42, 3, "X") @ Matrix.Rotation(-0.06, 3, "Y")
    for x, y, z, w, d, h in ((-1.5, 0.05, -0.05, 1.5, 0.9, 0.50), (-0.2, 0.0, 0.05, 1.7, 1.0, 0.60), (1.25, 0.12, -0.02, 1.4, 0.8, 0.46), (2.3, 0.2, -0.14, 0.8, 0.6, 0.36)):
        _slab(b, tilt @ Vector((x, y, z)), (w, d, h), tilt @ Matrix.Rotation(random.uniform(-0.2, 0.2), 3, "Z"))
    stone(b, Vector((-0.6, -0.95, -0.02)), 0.24, 21, "stone")


def outcrop_c(b):
    """A broken block that has slipped from its bed, leaning on another."""
    for x, y, z, w, d, h, tx, ty in ((0, 0.2, 0.15, 1.6, 1.3, 0.95, 0.12, 0.05), (0.95, -0.25, 0.02, 1.1, 0.9, 0.70, -0.25, 0.50), (-1.05, -0.1, -0.08, 0.9, 0.9, 0.45, 0.1, -0.35)):
        _slab(b, Vector((x, y, z)), (w, d, h), Matrix.Rotation(tx, 3, "X") @ Matrix.Rotation(ty, 3, "Y"))
    for k, (x, y, r) in enumerate(((0.2, -1.0, 0.22), (-0.6, -0.95, 0.15), (1.5, -0.8, 0.13))):
        stone(b, Vector((x, y, -0.02)), r, 24 + k, "stone")


def outcrop(b):
    """Bedrock breaking through the brow of a hill: tilted, cracked layers."""
    tilt = Matrix.Rotation(0.20, 3, "X") @ Matrix.Rotation(0.10, 3, "Y")
    for x, y, z, w, d, h in ((0, 0, 0.12, 2.5, 1.3, 0.42), (-0.35, 0.18, 0.48, 1.7, 1.0, 0.36), (0.85, 0.22, 0.42, 0.9, 0.8, 0.34),
                             (-0.6, 0.30, 0.80, 0.9, 0.7, 0.30), (-1.65, -0.25, 0.0, 0.8, 0.8, 0.34), (1.6, -0.35, -0.02, 0.7, 0.6, 0.30)):
        _slab(b, tilt @ Vector((x, y, z)), (w, d, h), tilt)
    stone(b, Vector((0.7, -0.95, 0.0)), 0.20, 4, "stone")
    stone(b, Vector((-0.9, -0.9, -0.02)), 0.15, 7, "stone")


def _slab(b, at, size, tilt):
    """One broken layer: a many-sided plate with rough, nearly upright edges."""
    n = 11
    grey = random.uniform(0.62, 0.88)
    turn = random.uniform(0, 1)
    reach = [random.uniform(0.80, 1.06) for _ in range(n)]
    rings = []
    for level, inset in ((-0.5, 0.94), (-0.12, 1.02), (0.30, 0.98), (0.5, 0.86)):
        ring = []
        for k in range(n):
            a = math.tau * (k + turn) / n
            r = reach[k] * inset * random.uniform(0.97, 1.03)
            p = Vector((math.cos(a) * r * size[0] / 2, math.sin(a) * r * size[1] / 2, size[2] * (level + random.uniform(-0.05, 0.05))))
            shade = grey * (0.72 + 0.28 * (level + 0.5))
            ring.append((at + tilt @ p, (shade, shade * 0.97, shade * 0.90), (a * size[0] / 2, level * size[2])))
        rings.append(ring)
    def flat(points):
        b.face([b.vert(p, c) for p, c, _ in points], [uv for _, _, uv in points], "stone", False)
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(n):
            q = (k + 1) % n
            flat((r0[k], r0[q], r1[q], r1[k]))
    flat([(p, c, (p.x, p.y)) for p, c, _ in rings[-1]])


# --- the yard --------------------------------------------------------------------------------------------


def boards(b, x0, x1, y, z0, z1, axis, paint=GREY, wide=0.24):
    """An upright board wall from x0 to x1 at y (axis 0), or turned along y at x = `y` (axis 1)."""
    count = max(1, round((x1 - x0) / wide))
    for k in range(count):
        u = x0 + (x1 - x0) * (k + 0.5) / count
        top = z1(u) if callable(z1) else z1
        at = (u, y, (z0 + top) / 2) if axis == 0 else (y, u, (z0 + top) / 2)
        size = ((x1 - x0) / count * 0.965, 0.05, top - z0) if axis == 0 else (0.05, (x1 - x0) / count * 0.965, top - z0)
        b.box(at, size, "wood", None, old(by=paint), 0.008, 2, 0.004)


def straw_roof(b, half, deep, eaves, ridge, over=0.42, thick=0.24):
    """Two thick straw slopes over a gabled house along X."""
    rows, cols = 9, 26
    for s in (-1, 1):
        grid, under = [], []
        for j in range(rows + 1):
            t = j / rows
            y, z = (deep + over) * (1 - t), eaves - 0.18 + (ridge - eaves + 0.18) * t
            course = (t * 3.2) % 1.0
            line = []
            for i in range(cols + 1):
                x = (half + over) * (2 * i / cols - 1)
                lift = thick + 0.05 * (1 - course) + random.uniform(-0.02, 0.02) - 0.08 * math.sin(math.pi * t)
                shade = 0.74 + 0.24 * course + random.uniform(-0.05, 0.05)
                line.append(b.vert((x, s * (y + 0.05), z + lift), (shade, shade * 0.99, shade * 0.95)))
            grid.append(line)
            under.append([b.vert(((half + over) * sx, s * y, z), (0.45, 0.43, 0.40)) for sx in (-1, 1)])
        slope = math.hypot(deep + over, ridge - eaves)
        for j in range(rows):
            for i in range(cols):
                ids = (grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i])
                uv = [(i * 0.24, slope * j / rows), (i * 0.24 + 0.24, slope * j / rows), (i * 0.24 + 0.24, slope * (j + 1) / rows), (i * 0.24, slope * (j + 1) / rows)]
                b.face(ids if s < 0 else ids[::-1], uv if s < 0 else uv[::-1], "thatch")
            for side, i in ((0, 0), (1, cols)):
                ids = (under[j][side], grid[j][i], grid[j + 1][i], under[j + 1][side])
                flip = (s < 0) == (side == 0)
                b.face(ids[::-1] if flip else ids, [(0, 0), (0, 0.3), (0.3, 0.3), (0.3, 0)], "thatch")
            ids = (under[j][0], under[j][1], under[j + 1][1], under[j + 1][0])
            b.face(ids[::-1] if s < 0 else ids, [(0, 0), (4, 0), (4, 0.3), (0, 0.3)], "thatch")
        for i in range(cols):
            x0, x1 = ((half + over) * (2 * q / cols - 1) for q in (i, i + 1))
            low = [b.vert((x, s * (deep + over - 0.04), eaves - 0.20 + random.uniform(-0.03, 0.02)), (0.56, 0.54, 0.50)) for x in (x0, x1)]
            ids = (low[0], low[1], grid[0][i + 1], grid[0][i])
            b.face(ids if s < 0 else ids[::-1], [(0, 0), (0.24, 0), (0.24, 0.3), (0, 0.3)], "thatch")
    path = [((half + over + 0.02) * (i / 8 - 1), 0, ridge + thick - 0.02 + random.uniform(-0.02, 0.02)) for i in range(17)]
    b.tube(path, [0.14] + [0.20] * 15 + [0.14], "thatch", 10, (0.82, 0.81, 0.78), None, 1.2, 0.12)


def barn(b):
    """A board barn with a straw roof and a double door in the long side, facing -Y."""
    half, deep, eaves, ridge = 2.7, 1.7, 2.15, 4.0
    for s in (-1, 1):
        if s < 0:
            boards(b, -half, -0.85, -deep, 0.05, eaves, 0)
            boards(b, 0.85, half, -deep, 0.05, eaves, 0)
        else:
            boards(b, -half, half, deep, 0.05, eaves, 0)
        boards(b, -deep, deep, s * half, 0.05, lambda y: eaves + (ridge - eaves) * (1 - abs(y) / deep) - 0.05, 1)
    for x in (-half, -0.9, 0.9, half):
        for y in (-deep, deep):
            b.box((x, y, eaves / 2), (0.16, 0.16, eaves + 0.1), "wood", None, old(0.55, 0.7), 0.015)
    for s, ajar in ((-1, 0.0), (1, 0.42)):
        turn = Matrix.Rotation(-s * ajar, 3, "Z")
        for k in range(4):
            b.box(Vector((s * 0.83, -deep - 0.03, 1.02)) + turn @ Vector((-s * (0.10 + k * 0.205), 0, 0)), (0.198, 0.045, 1.92), "wood", turn, old(by=(0.80, 0.62, 0.45)), 0.008)
        for z in (0.45, 1.60):
            b.box(Vector((s * 0.83, -deep - 0.07, z)) + turn @ Vector((-s * 0.41, 0, 0)), (0.78, 0.03, 0.11), "wood", turn, old(0.6, 0.8), 0.008)
    b.box((0, -deep + 0.25, 1.0), (1.7, 0.02, 1.95), "soot")
    for x, y, r in ((-2.5, -1.75, 0.2), (2.4, -1.8, 0.24), (2.75, 1.5, 0.22)):
        stone(b, Vector((x, y, 0.02)), r, int(r * 100), "stone")
    straw_roof(b, half, deep, eaves, ridge)


def shed(b):
    """A little lean-to for hens and hoes, open to -Y on one side."""
    top = lambda y: 1.75 - 0.42 * (y + 0.9) / 1.8
    boards(b, -1.1, 0.1, -0.9, 0.04, 1.72, 0)
    boards(b, -1.1, 1.1, 0.9, 0.04, 1.32, 0)
    for x in (-1.1, 1.1):
        boards(b, -0.9, 0.9, x, 0.04, top, 1)
    slope = Matrix.Rotation(-0.23, 3, "X")
    for k in range(12):
        b.box((-1.27 + k * 0.23, 0, 1.60 + random.uniform(-0.01, 0.01)), (0.222, 2.35, 0.035), "wood", slope, old(0.6, 0.95), 0.006)
    b.box((0.62, 0.6, 0.6), (0.9, 0.02, 1.1), "soot")
    # Hoe and rake lean by the opening.
    for x, lean in ((0.35, 0.10), (0.55, 0.16)):
        b.tube([(x, -1.02, 0.02), (x + lean, -0.92, 1.72)], [0.016, 0.014], "wood", 6, old(1.0, 1.15, (0.9, 0.78, 0.6)))
    log(b, [(-0.3, -1.35, 0.17), (-0.3, -1.35, 0.42)], 0.20, tone(0.7, 0.8), 0.12, 10)


def cellar(b):
    """An earth cellar (pohrib): a turf mound with a stone front and a plank door facing -Y."""
    rings, around = 9, 28
    rows = []
    for j in range(rings + 1):
        t = j / rings
        row = []
        for k in range(around):
            a = math.tau * k / around
            r = math.cos(t * math.pi / 2) ** 0.8
            x, y = math.cos(a) * 1.75 * r, 0.55 + math.sin(a) * 2.0 * r
            z = 1.62 * math.sin(t * math.pi / 2) - 0.12 + random.uniform(-0.03, 0.03)
            row.append((b.vert((x, max(y, -0.72), z), (0.85 + random.uniform(-0.1, 0.1),) * 3), (x, y + z)))
        rows.append(row)
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(around):
            q = (r0[k], r0[(k + 1) % around], r1[(k + 1) % around], r1[k])
            b.face([v[0] for v in q], [v[1] for v in q], "turf")
    for course in range(6):
        z = 0.12 + course * 0.24
        wide = 1.35 - 0.10 * course
        x = -wide
        while x < wide:
            w = random.uniform(0.26, 0.44)
            if abs(x + w / 2) > 0.52 or z > 1.36:
                b.box((x + w / 2, -0.82 + random.uniform(-0.02, 0.02), z), (w * 0.96, 0.26, 0.225), "stone", None, tone(0.75, 1.1), 0.03, None, 0.012)
            x += w
    b.box((0, -0.86, 1.36), (1.35, 0.24, 0.15), "wood", None, old(0.6, 0.8), 0.02)
    for k in range(4):
        b.box((-0.34 + k * 0.227, -0.80, 0.66), (0.22, 0.05, 1.28), "wood", None, old(by=(0.80, 0.62, 0.45)), 0.008)
    for z in (0.32, 1.02):
        b.box((0, -0.84, z), (0.86, 0.03, 0.09), "wood", None, old(0.6, 0.8), 0.006)


def woodpile(b):
    """Split firewood between two stakes, a few logs fallen in front, a block with a wedge cut."""
    row, z = 0, 0.09
    while z < 1.05:
        for k in range(14 - row % 2):
            x = -1.12 + (k + 0.5 * (row % 2)) * 0.167
            log(b, [(x, -0.26 + random.uniform(-0.04, 0.02), z), (x, 0.24 + random.uniform(-0.02, 0.04), z)], random.uniform(0.066, 0.088), tone(0.7, 1.05), 0.2, 7)
        row += 1
        z += 0.142
    for x in (-1.24, 1.24):
        log(b, [(x, 0, -0.1), (x * 1.02, 0, 1.25)], 0.045, old(0.7, 0.9), 0.1, 7)
    log(b, [(0.75, -0.85, 0.0), (0.75, -0.85, 0.36)], 0.21, tone(0.8, 0.95), 0.12, 11)
    for at, a in (((-0.3, -0.7), 0.4), ((0.1, -0.95), 1.3), ((-0.8, -0.62), -0.3)):
        way = Vector((math.cos(a), math.sin(a), 0)) * 0.24
        log(b, [Vector((*at, 0.07)) - way, Vector((*at, 0.07)) + way], 0.075, tone(0.85, 1.1), 0.2, 7)


def cabbage(b):
    for ring, (count, size, lift) in enumerate(((7, 0.27, 0.28), (6, 0.20, 0.85), (4, 0.13, 1.8))):
        for k in range(count):
            a = math.tau * (k + 0.5 * ring) / count + random.uniform(-0.12, 0.12)
            out = Vector((math.cos(a), math.sin(a), lift)).normalized()
            leaf(b, Vector((0, 0, 0.02 + 0.03 * ring)), out, size, 1.05, 0.30, 0.95 + 0.06 * ring, "cabbage")


def lily_pads(b):
    """Water-lily leaves lying on the water, and two white flowers."""
    for x, y, r in ((0, 0, 0.22), (0.42, 0.12, 0.18), (0.16, 0.42, 0.20), (-0.36, 0.26, 0.17), (-0.24, -0.34, 0.19), (0.38, -0.32, 0.15), (-0.62, -0.08, 0.14)):
        turn, tint = random.uniform(0, math.tau), random.random()
        ids = [b.vert((x, y, 0.012), (0.2, tint, 0.8), (0, 0, 1))]
        n = 14
        for k in range(n + 1):
            a = turn + 0.22 + (math.tau - 0.44) * k / n
            ids.append(b.vert((x + math.cos(a) * r, y + math.sin(a) * r, 0.016 + random.uniform(0, 0.008)), (0.32, tint, 1.0), (math.cos(a) * 0.1, math.sin(a) * 0.1, 1)))
        for k in range(n):
            b.face((ids[0], ids[k + 1], ids[k + 2]), [(0, 0)] * 3, "lily_leaf")
    for x, y in ((0.20, 0.06), (-0.32, 0.02)):
        for ring, (count, lift, size) in enumerate(((8, 0.35, 0.10), (7, 0.9, 0.09), (5, 2.0, 0.07))):
            for k in range(count):
                a = math.tau * (k + ring * 0.5) / count
                out = Vector((math.cos(a), math.sin(a), lift)).normalized()
                leaf(b, Vector((x, y, 0.03)), out, size, 0.5, 0.05, 1.0, "petal_white" if ring < 2 else "petal_yellow")


# --- lighter plants for farther away ---------------------------------------------------------------------


def wheat_far(b):
    for _ in range(26):
        a, r = random.uniform(0, math.tau), 0.55 * math.sqrt(random.random())
        root = Vector((math.cos(a) * r, math.sin(a) * r, 0))
        lean = Vector((random.uniform(-0.12, 0.16), random.uniform(-0.12, 0.12), 0))
        side = Vector((math.cos(a * 3), math.sin(a * 3), 0)) * 0.045
        tall, grain = random.uniform(0.85, 1.12), random.random()
        ids = []
        for u, w in ((0.0, 0.5), (0.68, 0.45), (0.80, 1.0), (1.0, 0.15)):
            p = root + lean * u * u + Vector((0, 0, tall * u))
            ids += [b.vert(p + side * w * s, (u, grain, 0.72 + 0.28 * u), Vector((0, 0, 1)) + side * s * 6) for s in (-1, 1)]
        for k in range(0, 6, 2):
            b.face((ids[k], ids[k + 1], ids[k + 3], ids[k + 2]), [(0, 0)] * 4, "wheat")


SHAPES = {
    "windmill": windmill,
    "windmill_sails": windmill_sails,
    "rail_fence": rail_fence,
    "boulders": boulders,
    "wheat_far": wheat_far,
    "outcrop": outcrop,
    "outcrop_b": outcrop_b,
    "outcrop_c": outcrop_c,
    "boulders_b": boulders_b,
    "village_barn": barn,
    "shed": shed,
    "cellar": cellar,
    "woodpile": woodpile,
    "cabbage": cabbage,
    "lily_pads": lily_pads,
}


def make(Builder, name):
    random.seed(len(name) * 11 + 5)
    b = Builder("".join(part.capitalize() for part in name.split("_")))
    SHAPES[name](b)
    tubes_out(b)
    b.build()
