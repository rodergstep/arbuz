"""Closing the eyes and opening the mouth: how far every point of the face moves, from MakeHuman's CC0
expression targets, rescaled to our big eyes and small mouths. Kept on the mesh as the point
attributes `blink`, `blink_arc` and `talk`, which survive joining and thinning, and become shape keys at the end."""
import gzip
import math
import os

import bpy
import numpy as np
from character_kit import PX, loft, material, smooth, surface
from human_base import DATA
from mathutils import Vector
from mathutils.kdtree import KDTree

KEYS = ("blink", "talk", "blink_arc")


def _target(name):
    out = np.zeros((13380, 3))
    with gzip.open(os.path.join(DATA, "targets/expression/units/caucasian", name + ".target.gz"), "rt") as f:
        for line in f:
            if line.strip() and line[0] != "#":
                i, x, y, z = line.split()
                if int(i) < 13380:
                    out[int(i)] = [float(x) * 0.1, -float(z) * 0.1, float(y) * 0.1]
    return out


def learn(b, draw, EYE, close=(3.25, 6.2), lip=24, seam=555):
    """close: how much wider and higher our eye openings are; lip: how far the lower lip drops (drawing units)."""
    blink = _target("eye-left-closure") + _target("eye-right-closure")
    size = np.linalg.norm(blink, axis=1)
    move = blink * [close[0], close[0], close[1]]
    # Closed lids lie on the eyeball.
    goal = b.co + move
    for s in (1, -1):
        c = draw.p(EYE[0] * s, EYE[1], EYE[2])
        r = (EYE[3] + 8) * PX
        near = (size > 1e-5) & (np.sign(b.co[:, 0]) == s)
        d2 = (goal[:, 0] - c[0]) ** 2 + (goal[:, 2] - c[2]) ** 2
        ball = c[1] - np.sqrt(np.maximum(0, r * r - d2))
        lay = near & (d2 < r * r)
        share = smooth(0.0, 0.25, size / size.max())
        goal[lay, 1] = np.minimum(goal[lay, 1], b.co[lay, 1] + (ball - b.co[:, 1])[lay] * share[lay])
    # Halfway down, a lid on its straight way would cut through the ball: every point keeps the distance
    # from the middle of the eye that lies between its first and its last one (the game adds `blink_arc`
    # by 4 k (1 - k) at k of the way). The eyes give way too, see follow().
    arc = np.zeros_like(b.co)
    for s in (1, -1):
        c = draw.p(EYE[0] * s, EYE[1], EYE[2])
        near = (size > 1e-5) & (np.sign(b.co[:, 0]) == s)
        first, last = np.linalg.norm(b.co - c, axis=1), np.linalg.norm(goal - c, axis=1)
        for t in np.linspace(0.2, 0.8, 13):
            d = b.co + (goal - b.co) * t - c
            far = np.linalg.norm(d, axis=1)
            keep = first + (last - first) * t
            need = np.where(near & (d[:, 1] < 0), np.maximum(0, keep - far), 0) / (4 * t * (1 - t))
            push = d / np.maximum(far, 1e-6)[:, None] * need[:, None]
            more = need > np.linalg.norm(arc, axis=1)
            arc[more] = push[more]
    talk = _target("mouth-open")
    x, y = np.abs(b.co[:, 0]) / PX, draw.ground - b.co[:, 2] / PX
    low = (x < 12) & (np.abs(y - seam) < 40)
    drop = -talk[low, 2].min()
    talk = talk * (lip * PX / drop)
    print("face: lids move", int((size > 1e-5).sum()), "points, jaw", int((np.linalg.norm(talk, axis=1) > 1e-5).sum()))
    b.face_moves = {"blink": goal - b.co, "talk": talk, "blink_arc": arc}


def write(ob, values):
    for key, v in values.items():
        a = ob.data.attributes.get(key) or ob.data.attributes.new(key, "FLOAT_VECTOR", "POINT")
        a.data.foreach_set("vector", np.asarray(v, float).ravel())


def read(ob, key):
    a = ob.data.attributes.get(key)
    out = np.zeros(len(ob.data.vertices) * 3)
    if a:
        a.data.foreach_get("vector", out)
    return out.reshape(-1, 3)


def follow(skin):
    """Lashes go down with the edge of the upper lid. (Lip lines belong to the upper lip and stay.)
    The eyes sink a little behind the moving lids, so that the iris never shows through them."""
    me = skin.data
    blink, arc = read(skin, "blink"), read(skin, "blink_arc")
    size = np.linalg.norm(blink, axis=1)
    edge = np.where(size > 0.6 * size.max())[0]
    tree = KDTree(len(edge))
    for i in edge:
        tree.insert(me.vertices[i].co, int(i))
    tree.balance()
    for ob in [o for o in bpy.context.scene.objects if o.type == "MESH" and o.name.split(".")[0] == "Lash"]:
        rows, arcs = [], []
        for v in ob.data.vertices:
            hits = tree.find_n(ob.matrix_world @ v.co, 4)
            w = np.array([1 / (h[2] + 1e-4) for h in hits])
            ids = [h[1] for h in hits]
            rows.append((blink[ids] * w[:, None]).sum(0) / w.sum())
            arcs.append((arc[ids] * w[:, None]).sum(0) / w.sum())
        write(ob, {"blink": rows, "blink_arc": arcs})
    for ob in [o for o in bpy.context.scene.objects if o.type == "MESH" and o.name.split(".")[0] in ("Eye", "iris", "pupil")]:
        back = np.tile([0.0, PX, 0.0], (len(ob.data.vertices), 1))
        write(ob, {"blink": back * 5, "blink_arc": back * 11})


def shape_keys(ob):
    co = np.array([v.co for v in ob.data.vertices])
    moves = {k: read(ob, k) for k in KEYS}
    ob.shape_key_add(name="Basis")
    for k in KEYS:
        key = ob.shape_key_add(name=k)
        key.data.foreach_set("co", (co + moves[k]).ravel())
        key.value = 0


def mouth(draw, b, seam, wide, high=30, deep=46):
    """A dark bowl behind the closed lips, with a tongue: seen only while the mouth is open."""
    at = surface(draw, b)
    a = np.linspace(0, 2 * math.pi, 28, endpoint=False)
    rim = []
    for t in a:
        x, y = math.cos(t) * wide, seam + 13 + math.sin(t) * high
        rim.append(at(x, y)[0] + [0, 9 * PX, 0])
    rim = np.array(rim)
    middle = draw.p(0, seam + 13, 0)
    rings = []
    for k in np.linspace(0, 1, 6):
        size = math.sqrt(max(0.004, 1 - k * k))
        r = rim.copy()
        r[:, 0] = middle[0] + (rim[:, 0] - middle[0]) * size
        r[:, 2] = middle[2] + (rim[:, 2] - middle[2]) * size
        r[:, 1] = rim[:, 1] * (1 - k) + rim[:, 1].min() * k + k * deep * PX
        rings.append(r)
    bowl = loft("Mouth", rings, (False, True))
    if bowl.data.polygons[0].normal.dot(Vector(middle) - bowl.data.polygons[0].center) < 0:
        bowl.data.flip_normals()
    bowl.data.materials.append(material("mouth", "5A1A1E", 0.4))


def paint_mouth(tx, q, seam):
    tongue = smooth(seam + 9, seam + 17, tx.y[q] + 0.004 * tx.x[q] ** 2)
    tx.colour[q] = np.array([0.30, 0.07, 0.09]) + tongue[:, None] * np.array([0.52, 0.30, 0.30])
    tx.rough[q] = 0.35
