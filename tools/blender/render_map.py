"""Renders the journey map (JourneyMap) to assets/ui/map: a play mat in a wooden tray, sewn from felt and
linen, and on it the game's own houses as toys. Every place is a picture of its own, twice: painted, and
in bare wood for as long as he hasn't got there.

Run tools/paint_ui_cloth.py first, then:
Blender --background --factory-startup --python tools/blender/render_map.py -- [board village bakery ...] [--draft]
1 unit = 100 screen pixels, rendered at 2x. The camera looks down at TILT, so a point (x, y) of the mat
stands at y * sin(TILT) on the picture. PLACES are picture positions: keep them equal to Journey.PLACES.
"""
import math
import os
import random
import re
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_ui as ui

MODELS = os.path.join(ui.ROOT, "assets", "models", "village")
SETS = os.path.join(ui.ROOT, "assets", "materials")
TILT = math.radians(43)
SIZE = (1180, 640)
SPRITE = (360, 300)
## How far above a place picture's lower edge its ground point lies.
FOOT = 100
## Where each place stands on the picture (its middle, on the ground).
PLACES = {"village": (178, 420), "bakery": (448, 500), "toys": (560, 262), "farm": (752, 500), "clock": (862, 280), "party": (1022, 462)}
WOOD_TINT = (1.0, 0.80, 0.58)


def tables():
    """The material tables of RealMaterials, so the toys have the game's colours."""
    text = open(os.path.join(ui.ROOT, "game", "art", "real_materials.gd"), encoding="utf-8").read()
    number = r"([\d.]+)"
    color = r"Color\(" + ", ".join([number] * 3) + r"\)"
    surfaces = {m[0]: (m[1], tuple(map(float, m[2:5])), float(m[5])) for m in re.findall(r'"(\w+)": \["(\w+)", ' + color + ", " + number, text)}
    coats = {m[0]: (tuple(map(float, m[1:4])), float(m[4]), float(m[5])) for m in re.findall(r'"(\w+)": \[' + color + ", " + number + ", " + number, text)}
    plants = {m[0]: tuple(map(float, m[4:7])) for m in re.findall(r'"(\w+)": \[' + color + ", " + color, text)}
    return surfaces, coats, plants


SURFACES, COATS, PLANTS = tables()
PLAIN = {
    "glass": (0.10, 0.16, 0.22), "pane": (0.30, 0.40, 0.46), "curtain": (0.86, 0.84, 0.78), "indoors": (0.95, 0.62, 0.30), "soot": (0.05, 0.045, 0.04),
    "clock_face": (0.95, 0.93, 0.86), "rope": (0.62, 0.50, 0.32), "rubber": (0.05, 0.05, 0.05), "iron": (0.22, 0.21, 0.20), "string": (0.86, 0.83, 0.76),
    "straw": (0.86, 0.66, 0.34), "flame": (1.0, 0.74, 0.30), "eye": (0.02, 0.015, 0.01),
}


def linear(c):
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in (min(x, 1.0) for x in c))


def paint(name):
    """The game's material `name`, for Cycles; bright and a little simpler, as on a toy."""
    key = "toy_" + name
    if key in bpy.data.materials:
        return bpy.data.materials[key]
    if name == "leaves":
        return leaves(key)
    if name in SURFACES:
        folder, tint, metres = SURFACES[name]
        mat = ui.material(key, rough=0.85, image=os.path.join(SETS, folder, "albedo.jpg"), tint=linear(tint))
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        uv, scale = nodes.new("ShaderNodeUVMap"), nodes.new("ShaderNodeMapping")
        scale.inputs["Scale"].default_value = (1 / metres,) * 3
        links.new(uv.outputs["UV"], scale.inputs["Vector"])
        for node in nodes:
            if node.type == "TEX_IMAGE":
                links.new(scale.outputs["Vector"], node.inputs["Vector"])
        return mat
    if name in COATS:
        color, rough, metal = COATS[name]
        # Metal has nothing to mirror here: half of it is plain colour.
        return ui.material(key, linear(color), max(rough, 0.3), metal * 0.5)
    mat = ui.material(key, linear(PLANTS.get(name) or PLAIN.get(name, (0.8, 0.8, 0.8))), 0.8)
    if name not in PLANTS and name not in PLAIN:
        # What is painted in its vertex colours.
        node = mat.node_tree.nodes.new("ShaderNodeVertexColor")
        node.layer_name = "Color"
        mat.node_tree.links.new(node.outputs["Color"], mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    if name in ("indoors", "flame"):
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Emission Color"].default_value = (1.0, 0.62, 0.28, 1)
        bsdf.inputs["Emission Strength"].default_value = 0.6
    return mat


def leaves(key):
    mat = ui.material(key, rough=0.8, image=os.path.join(SETS, "leaves", "albedo.png"), tint=(2.4, 2.6, 1.6))
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    links.new(next(n for n in nodes if n.type == "TEX_IMAGE").outputs["Alpha"], nodes["Principled BSDF"].inputs["Alpha"])
    return mat


def bare_wood():
    """Light, unpainted wood: a toy that waits for its colours."""
    if "bare" in bpy.data.materials:
        return bpy.data.materials["bare"]
    mat = ui.material("bare", rough=0.75, image=os.path.join(ui.WOOD, "albedo.jpg"), tint=(1.0, 0.84, 0.64))
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    tex = next(n for n in nodes if n.type == "TEX_IMAGE")
    coords, scale = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeMapping")
    scale.inputs["Scale"].default_value = (0.25, 0.25, 0.25)
    links.new(coords.outputs["Object"], scale.inputs["Vector"])
    links.new(scale.outputs["Vector"], tex.inputs["Vector"])
    tex.projection, tex.projection_blend = "BOX", 0.3
    pale = nodes.new("ShaderNodeMix")
    pale.data_type = "RGBA"
    pale.inputs[0].default_value = 0.55
    bsdf = nodes["Principled BSDF"]
    links.new(bsdf.inputs["Base Color"].links[0].from_socket, pale.inputs[6])
    pale.inputs[7].default_value = (0.72, 0.55, 0.36, 1)
    links.new(pale.outputs[2], bsdf.inputs["Base Color"])
    return mat


def toy(name, x, y, scale, turn=0.0, z=0.0, bare=False):
    """A model of the game on the mat; (x, y) in units of the mat, turn in degrees."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, name + ".glb"))
    root = bpy.data.objects.new("toy", None)
    bpy.context.collection.objects.link(root)
    for obj in set(bpy.data.objects) - before - {root}:
        if obj.parent is None:
            obj.parent = root
        if obj.type == "MESH":
            for i, old in enumerate(list(obj.data.materials)):
                obj.data.materials[i] = bare_wood() if bare else paint(re.sub(r"\.\d+$", "", old.name))
    root.location, root.scale = (x, y, z), (scale,) * 3
    root.rotation_euler = (0, 0, math.radians(turn))
    return root


def tilted(width, height, draft, at=(0.0, 0.0)):
    """The camera over the mat: the picture's middle looks at the ground point `at`."""
    cam = ui.setup(width * 2, height * 2, 0.62, 2.5, 12 if draft else 72)
    cam.data.type, cam.data.ortho_scale = "ORTHO", max(width, height) / 100
    cam.location = (at[0], at[1] - 20 * math.cos(TILT), 20 * math.sin(TILT))
    cam.rotation_euler = (math.pi / 2 - TILT, 0, 0)
    cam.data.clip_end = 100
    # A higher sun than for the flat pieces: short shadows, that stay near their toy.
    bpy.data.objects["sun"].rotation_euler = Vector((0.42, -0.34, -1.0)).to_track_quat("-Z", "Y").to_euler()
    if draft:
        bpy.context.scene.render.resolution_percentage = 50


def ground(px, py):
    """The mat's point under a picture position."""
    return (px - SIZE[0] / 2) / 100, (SIZE[1] / 2 - py) / 100 / math.sin(TILT)


def smooth(points, steps=10):
    """A closed soft outline through the points (Catmull-Rom)."""
    out, n = [], len(points)
    for i in range(n):
        p0, p1, p2, p3 = (points[(i + k) % n] for k in (-1, 0, 1, 2))
        for s in range(steps):
            t = s / steps
            out.append(tuple(0.5 * (2 * p1[a] + (p2[a] - p0[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t * t + (3 * p1[a] - p0[a] - 3 * p2[a] + p3[a]) * t ** 3) for a in (0, 1)))
    return out


def felt(name, color):
    mat = ui.material(name, linear(color), 0.95)
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    noise, bump, coords = nodes.new("ShaderNodeTexNoise"), nodes.new("ShaderNodeBump"), nodes.new("ShaderNodeTexCoord")
    noise.inputs["Scale"].default_value, noise.inputs["Detail"].default_value = 26, 8
    bump.inputs["Strength"].default_value, bump.inputs["Distance"].default_value = 0.35, 0.03
    links.new(coords.outputs["Object"], noise.inputs["Vector"])
    links.new(noise.outputs["Fac"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], nodes["Principled BSDF"].inputs["Normal"])
    ramp = nodes.new("ShaderNodeMix")
    ramp.data_type = "RGBA"
    links.new(noise.outputs["Fac"], ramp.inputs[0])
    base = linear(color)
    ramp.inputs[6].default_value = (*[c * 0.72 for c in base], 1)
    ramp.inputs[7].default_value = (*[min(c * 1.25, 1) for c in base], 1)
    links.new(ramp.outputs[2], nodes["Principled BSDF"].inputs["Base Color"])
    return mat


def land(outline_px, z0, z1, mat, thread=None):
    """A felt patch with rounded edges, sewn on along its rim."""
    outline = smooth([ground(*p) for p in outline_px])
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(outline, outline[1:] + outline[:1])) < 0:
        outline.reverse()
    ui.prism("land", outline, z0, z1, mat, 0.03)
    if thread is None:
        return
    n = len(outline)
    walked, next_at = 0.0, 0.0
    for i in range(n):
        a, b = outline[i], outline[(i + 1) % n]
        step = math.dist(a, b)
        while next_at <= walked + step:
            t = (next_at - walked) / max(step, 1e-6)
            dx, dy = (b[0] - a[0]) / max(step, 1e-6), (b[1] - a[1]) / max(step, 1e-6)
            # Inside the rim: left of the way round.
            x, y = a[0] + dx * step * t - dy * 0.10, a[1] + dy * step * t + dx * 0.10
            stitch(x, y, math.atan2(dy, dx), z1, thread)
            next_at += 0.17
        walked += step


def stitch(x, y, angle, z, mat, long=0.10, wide=0.026):
    obj = ui.box("stitch", (-long / 2, -wide / 2, -0.01), (long / 2, wide / 2, 0.018), mat, 0.008)
    obj.location = (x, y, z)
    obj.rotation_euler = (0, 0, angle)


UKRAINE = [(40, 340), (110, 300), (210, 306), (290, 350), (300, 430), (262, 510), (268, 580), (190, 612), (90, 600), (36, 540)]
ENGLAND = [(392, 400), (420, 300), (440, 190), (520, 130), (640, 150), (740, 110), (880, 130), (1000, 110), (1110, 170), (1142, 300), (1146, 440), (1130, 560), (1040, 606), (900, 590), (760, 610), (620, 590), (480, 612), (350, 590), (330, 500)]


def board(draft):
    tilted(*SIZE, draft)
    # The tray fills the picture: its far beam to the upper edge, its near one to the lower.
    far = (SIZE[1] / 200 - 0.02 - 0.34 * math.cos(TILT)) / math.sin(TILT)
    near = -(SIZE[1] / 200 - 0.04) / math.sin(TILT)
    sea = ui.cloth("linen", 0.3)
    ui.box("sea", (-5.8, near + 0.25, -0.1), (5.8, far - 0.1, 0.0), sea, 0, lambda c: (c.x * 0.4, c.y * 0.4))
    cream = ui.material("cream_thread", (0.88, 0.80, 0.62), 0.7)
    pale = ui.material("wave_thread", (0.42, 0.66, 0.86), 0.7)
    dark = ui.material("green_thread", linear((0.20, 0.36, 0.14)), 0.8)
    shore = felt("shore", (0.90, 0.80, 0.58))
    grass, meadow = felt("grass", (0.50, 0.66, 0.30)), felt("meadow", (0.60, 0.73, 0.36))
    for outline, middle in ((UKRAINE, (166, 456)), (ENGLAND, (740, 370))):
        wide = [(p[0] + 13 * (1 if p[0] > middle[0] else -1), p[1] + 13 * (1 if p[1] > middle[1] else -1)) for p in outline]
        land(wide, 0.0, 0.05, shore)
        land(outline, 0.05, 0.12, grass, cream)
    land([(60, 540), (120, 520), (200, 530), (240, 560), (180, 594), (90, 584)], 0.12, 0.15, felt("leaf_bed", (0.36, 0.52, 0.22)))
    land([(660, 470), (760, 440), (870, 470), (880, 550), (770, 580), (660, 556)], 0.12, 0.15, meadow, dark)
    land([(940, 420), (1030, 390), (1110, 430), (1106, 520), (1020, 552), (940, 510)], 0.12, 0.15, felt("square", (0.80, 0.74, 0.64)), cream)
    land([(480, 200), (570, 176), (650, 210), (650, 280), (560, 306), (476, 270)], 0.12, 0.15, meadow, dark)
    land([(800, 200), (880, 180), (950, 220), (944, 300), (860, 326), (790, 290)], 0.12, 0.15, felt("square2", (0.80, 0.74, 0.64)), cream)
    rng = random.Random(7)
    for px, py in [(60, 70), (250, 60), (150, 130), (330, 130), (60, 200), (250, 226), (390, 80), (345, 250), (320, 330), (640, 70), (860, 60), (1060, 60), (150, 240), (500, 64)]:
        x, y = ground(px, py)
        for k in range(3):
            stitch(x + 0.16 * k, y + 0.05 * (k % 2), 0.5 if k % 2 == 0 else -0.5, 0.0, pale, 0.17, 0.03)
    trees = [(58, 392), (250, 362), (222, 330), (392, 392), (446, 300), (690, 200), (740, 170), (712, 250), (990, 170), (1040, 200), (1090, 260), (1110, 340), (706, 322), (668, 296), (556, 578), (990, 578), (1100, 560), (350, 540)]
    for px, py in trees:
        x, y = ground(px, py)
        toy(rng.choice(["tree_a", "tree_b"]), x, y, 0.105 + rng.random() * 0.03, rng.random() * 360, 0.12)
    for k in range(12):
        x, y = ground(92 + 24 * (k % 6) + 12 * (k // 6), 556 + 20 * (k // 6))
        for name, outline, low, high, color in (("ray", ui.star(9, 0.115, 0.07), 0.15, 0.20, (0.98, 0.72, 0.05)), ("heart", ui.star(12, 0.05, 0.05), 0.20, 0.23, (0.32, 0.18, 0.08))):
            flower = ui.prism(name, outline, low, high, ui.material(name, linear(color), 0.9), 0.012)
            flower.location = (x, y, 0)
    toy("haystack", *ground(586, 556), 0.12, 0, 0.15)
    for name, px, py, turn in (("sheep", 820, 582, 220), ("cow", 690, 584, 140)):
        toy(name, *ground(px, py), 0.17, turn, 0.15)
    toy("boat", *ground(330, 210), 0.22, 60, 0.02)
    toy("ferry", *ground(318, 520), 0.15, 82, 0.13)
    toy("lighthouse", *ground(446, 200), 0.075, 0, 0.12)
    ui.frame(-5.88, near, 5.88, far, 0.30, 0, 0.34, ui.wood(), 0.07)


def build(place, bare):
    """The toys of a place round (0, 0)."""
    if place == "village":
        toy("hata", 0, 0, 0.23, 194, 0, bare)
        toy("well", 0.92, -0.5, 0.19, 160, 0, bare)
    elif place == "bakery":
        toy("bakery", 0, 0, 0.215, 190, 0, bare)
    elif place == "toys":
        toy("toy_shop", 0, 0, 0.215, 170, 0, bare)
    elif place == "farm":
        toy("barn", 0, 0, 0.215, 200, 0, bare)
    elif place == "clock":
        toy("clock_tower", 0, 0, 0.165, 194, 0, bare)
        toy("bench", 0.6, -0.2, 0.2, 180, 0, bare)
    elif place == "party":
        toy("cake", 0, -0.08, 0.86, 0, 0, bare)
        for k, (name, x, y) in enumerate((("red", -0.66, 0.2), ("blue", 0.62, 0.28), ("yellow", -0.40, 0.5), ("green", 0.36, 0.56))):
            toy("balloon_" + name, x, y, 0.52, 40 * k, 0, bare)


def sprite(place, bare, draft):
    tilted(*SPRITE, draft, (0.0, (SPRITE[1] / 2 - FOOT) / 100 / math.sin(TILT)))
    build(place, bare)
    bpy.ops.mesh.primitive_plane_add(size=20)
    bpy.context.object.is_shadow_catcher = True


def clear_haze(name):
    """The unseen ground under a toy darkens the whole picture a little: takes that away again, so the
    picture has no edges and only the shadow is left."""
    path = os.path.join(ui.ROOT, "assets", "ui", "map", name + ".png")
    image = bpy.data.images.load(path, check_existing=False)
    pixels = np.empty(len(image.pixels), dtype=np.float32)
    image.pixels.foreach_get(pixels)
    alpha = pixels.reshape(image.size[1], image.size[0], 4)[..., 3]
    haze = max(alpha[0].max(), alpha[-1].max(), alpha[:, 0].max(), alpha[:, -1].max())
    if haze < 0.5:
        alpha[:] = np.clip((alpha - haze) / (1 - haze), 0, 1)
        image.pixels.foreach_set(pixels)
        image.filepath_raw, image.file_format = path, "PNG"
        image.save()
    print("HAZE", name, round(float(haze), 3))


def button(draft):
    """The button in the corner: the map, unfolded a little, with a road and a star on it."""
    ui.setup(272, 272, 0.55, 2.3, 24 if draft else 96)
    cam = bpy.context.scene.camera
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2.72
    cam.location = (0, -20 * math.cos(math.radians(66)), 20 * math.sin(math.radians(66)))
    cam.rotation_euler = (math.radians(24), 0, 0)
    paper = ui.cloth("cream", 0.4)
    xs = [-1.2, -0.4, 0.4, 1.2]
    zs = [0.0, 0.30, 0.0, 0.30]

    def fold(x):
        k = min(int((x + 1.2) / 0.8), 2)
        t = (x - xs[k]) / 0.8
        return zs[k] + (zs[k + 1] - zs[k]) * t

    def sheet(name, outline, lift, mat):
        # Cut at the folds, so every piece lies on one leaf of the map.
        for k in range(3):
            part = clip(clip(outline, xs[k], 1), xs[k + 1], -1)
            if len(part) >= 3:
                n = len(part)
                verts = [(x, y, fold(min(max(x, xs[k] + 1e-4), xs[k + 1] - 1e-4)) + lift + d) for d in (0, 0.03) for x, y in part]
                faces = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
                obj = ui.solid(name, verts, faces, mat, 0, lambda c: (c.x * 0.4, c.y * 0.4))
                for poly in obj.data.polygons:
                    poly.use_smooth = False

    sheet("rim", [(-1.2, -0.92), (1.2, -0.92), (1.2, 0.92), (-1.2, 0.92)], 0, paper)
    sheet("sea", [(-1.08, -0.80), (1.08, -0.80), (1.08, 0.80), (-1.08, 0.80)], 0.03, ui.cloth("linen", 0.4))
    sheet("isle", smooth([(-0.98, -0.5), (-0.5, -0.66), (0.2, -0.5), (0.8, -0.66), (1.0, 0.0), (0.7, 0.6), (0.0, 0.42), (-0.6, 0.62), (-0.96, 0.2)]), 0.06, felt("grass", (0.50, 0.68, 0.30)))
    red = ui.material("road", linear((0.80, 0.10, 0.10)), 0.7)
    for x, y, a in ((-0.74, -0.30, 0.3), (-0.48, -0.20, 0.5), (-0.20, -0.02, 0.6), (0.06, 0.08, 0.1), (0.30, 0.04, -0.3)):
        c, s = math.cos(a), math.sin(a)
        sheet("road", [(x + c * u - s * v, y + s * u + c * v) for u, v in ((-0.09, -0.035), (0.09, -0.035), (0.09, 0.035), (-0.09, 0.035))], 0.09, red)
    star = ui.prism("star", ui.star(5, 0.34, 0.165), 0, 0.09, ui.material("gold", (1.0, 0.62, 0.10), 0.3, 0.5), 0.035)
    star.location = (0.68, 0.10, 0.30)


def clip(points, edge, side):
    """The part of a polygon on one side (1: right, -1: left) of the line x = edge."""
    out = []
    for i, a in enumerate(points):
        b = points[(i + 1) % len(points)]
        ina, inb = (a[0] - edge) * side >= 0, (b[0] - edge) * side >= 0
        if ina:
            out.append(a)
        if ina != inb:
            t = (edge - a[0]) / (b[0] - a[0])
            out.append((edge, a[1] + (b[1] - a[1]) * t))
    return out


if __name__ == "__main__":
    words = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    rough = "--draft" in words
    names = [w for w in words if not w.startswith("--")] or ["board", "button", *PLACES]
    for one in names:
        for wooden in (False, True) if one in PLACES else (False,):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            if one == "board":
                board(rough)
            elif one == "button":
                button(rough)
            else:
                sprite(one, wooden, rough)
            ui.render("map/" + one + ("_wood" if wooden else ""))
            if one in PLACES:
                clear_haze(one + ("_wood" if wooden else ""))
