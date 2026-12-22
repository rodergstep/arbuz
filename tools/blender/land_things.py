"""What stands in the landscape round the village: the windmill and its turning sails, a rail fence for
the fields, boulders, a willow, and lighter trees and wheat for farther away. Used by build_village.py.
Metres, z up. The windmill's sails face -Y (south in the game)."""
import math
import random

from mathutils import Matrix, Vector

from river_things import log, stone, tone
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
}


def make(Builder, name):
    random.seed(len(name) * 11 + 5)
    b = Builder("".join(part.capitalize() for part in name.split("_")))
    SHAPES[name](b)
    tubes_out(b)
    b.build()
