"""Toys he plays with in the world: a wooden swing. Used by build_village.py. Its frame ("swing") stands on
z = 0 and faces -Y; what hangs from it ("swing_seat") has its origin in the middle of the beam, so the game
swings it by turning it (game/interaction/swing.gd knows the same HIGH and LONG)."""
import math
import random

from mathutils import Matrix, Vector

from village_car import tubes_out

## The beam's height, and from there down to the top of the seat.
HIGH = 2.5
LONG = 1.98
## Half the way between the ropes, and half the beam.
ROPES = 0.36
WIDE = 1.16


def tone(low=0.84, high=1.04):
    t = random.uniform(low, high)
    return (t, t * 0.97, t * 0.93)


def swing(b):
    """Two pairs of peeled logs, a beam in their forks, boards that hold them apart."""
    b.tube([(-WIDE - 0.24, 0, HIGH), (0, 0, HIGH + 0.015), (WIDE + 0.24, 0, HIGH)], [0.085, 0.080, 0.078], "wood", 16, tone(), "log_end", 0.55, 0.10)
    for s in (-1, 1):
        for y in (-1, 1):
            foot, top = Vector((s * (WIDE + 0.10), y * 0.80, -0.12)), Vector((s * WIDE, -y * 0.13, HIGH + 0.20))
            middle = (foot + top) / 2 + Vector((random.uniform(-0.012, 0.012), 0, 0))
            b.tube([foot, middle, top], [0.076, 0.068, 0.058], "wood", 14, tone(), "log_end", 0.5, 0.12)
        b.box((s * (WIDE + 0.075), 0, 0.72), (0.05, 1.16, 0.12), "wood", None, tone(), 0.012, 1, 0.004)
        # A rope lashing where the logs cross.
        turns = [(s * WIDE + math.cos(i * 0.7) * 0.105, math.sin(i * 0.7) * 0.115, HIGH - 0.075 + 0.0021 * i) for i in range(72)]
        b.tube(turns, [0.013] * len(turns), "rope", 6)


def swing_seat(b):
    """Two ropes with a red board: it hangs below the origin."""
    for s in (-1, 1):
        x = s * ROPES
        for k in range(5):
            ring = [(x - 0.028 + 0.014 * k, math.cos(math.tau * i / 16) * 0.098, 0.004 + math.sin(math.tau * i / 16) * 0.098) for i in range(17)]
            b.tube(ring, [0.012] * 17, "rope", 6)
        b.tube([(x, 0, -0.08), (x, 0, -1.0), (x, 0, -LONG - 0.055)], [0.016] * 3, "rope", 8)
        b.tube([(x, 0, -LONG - 0.045), (x, 0, -LONG - 0.095)], [0.034, 0.026], "rope", 10, (0.9, 0.9, 0.9), "rope")
    b.box((0, 0, -LONG - 0.022), (0.92, 0.30, 0.044), "boards_red", Matrix.Identity(3), (1, 1, 1), 0.012, 0, 0.002)


SHAPES = {"swing": swing, "swing_seat": swing_seat}


def make(Builder, name):
    b = Builder(name.title().replace("_", ""))
    SHAPES[name](b)
    tubes_out(b)
    b.build(recalc=True)
