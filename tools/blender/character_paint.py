"""Paints the characters' 2K maps (colour, normal, roughness). Every texel knows its place on the body
(baked), so patterns are written in drawing units: x, y as in the front drawings, f forward."""
import math

import bpy
import numpy as np
from character_kit import PX, smooth

SIZE = 2048
COLOUR_EXT = "png"


def rgb(h):
    c = np.array([int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)])
    return c


def noise(p, seed=0):
    """Smooth 3D value noise, -1..1. p: (n, 3)."""
    base = np.floor(p).astype(np.int64)
    t = p - base
    t = t * t * (3 - 2 * t)
    out = np.zeros(len(p))
    for i in range(8):
        o = np.array([i & 1, i >> 1 & 1, i >> 2 & 1])
        c = base + o
        h = (c[:, 0] * 374761393 + c[:, 1] * 668265263 + c[:, 2] * 2147483647 + seed * 982451653) & 0xFFFFFFFF
        h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
        v = ((h ^ (h >> 16)) & 0xFFFF) / 32767.5 - 1
        w = np.prod(np.where(o, t, 1 - t), axis=1)
        out += v * w
    return out


def cloud(p, seed=0, octaves=3):
    return sum(noise(p * 2**k, seed + k) * 0.55**k for k in range(octaves)) / sum(0.55**k for k in range(octaves))


def mix(a, b, t):
    t = np.asarray(t)[..., None] if np.ndim(t) else t
    return a + (b - a) * t


class Texels:
    """The covered texels of one atlas with everything a pattern may need."""

    def __init__(self, maps):
        self.mask = maps["pos"][:, :, 3] > 0.5
        m = self.mask
        p = maps["pos"][m][:, :3].astype(float)
        self.p = p / PX
        self.n = maps["nor"][m][:, :3].astype(float) * 2 - 1
        self.u, self.v = maps["own"][m][:, 0].astype(float), maps["own"][m][:, 1].astype(float)
        self.rnd = maps["own"][m][:, 2].astype(float)
        self.id = np.rint(maps["ids"][m][:, 0] * 64).astype(int)
        self.colour = np.zeros((len(p), 3))
        self.high = np.zeros(len(p))
        self.rough = np.full(len(p), 0.7)

    def place(self, ground):
        self.x, self.y, self.f = self.p[:, 0], ground - self.p[:, 2], -self.p[:, 1]


KINDS = {  # what to bake: source, factor, addition
    "pos": ("Position", 0.25, 0.5), "nor": ("Normal", 0.5, 0.5), "tan": ("Tangent", 0.5, 0.5),
    "hand": ("hand", 0.5, 0.5), "own": ("own", 1, 0), "ids": ("part", 1, 0),
}


def handed(ob):
    """Per face: 1, or -1 where its piece of the texture is mirrored."""
    me = ob.data
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers["UVMap"].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    out = np.zeros((len(me.polygons), 3))
    for i, p in enumerate(me.polygons):
        c = uv[p.loop_start : p.loop_start + p.loop_total]
        out[i, 0] = 1 if np.dot(c[:, 0], np.roll(c[:, 1], -1)) >= np.dot(c[:, 1], np.roll(c[:, 0], -1)) else -1
    a = me.attributes.get("hand") or me.attributes.new("hand", "FLOAT_VECTOR", "FACE")
    a.data.foreach_set("vector", out.ravel())


def frames(maps):
    """Normal, tangent and bitangent at every texel."""
    n, t = (maps[k][:, :, :3] * 2 - 1 for k in ("nor", "tan"))
    n = n / np.maximum(np.linalg.norm(n, axis=2), 1e-6)[:, :, None]
    t = t - n * (t * n).sum(2)[:, :, None]
    t = t / np.maximum(np.linalg.norm(t, axis=2), 1e-6)[:, :, None]
    side = np.where(maps["hand"][:, :, 0] > 0.5, 1.0, -1.0)
    return n, t, np.cross(n, t) * side[:, :, None]


def carry_over(detail, full, thin, name, folder):
    """The full model's surface, seen as relief on the thin one."""
    n, t, b = frames(full)
    world = t * detail[:, :, :1] + b * detail[:, :, 1:2] + n * detail[:, :, 2:]
    n2, t2, b2 = frames(thin)
    out = np.stack([(world * a).sum(2) for a in (t2, b2, n2)], 2)
    ok = (full["nor"][:, :, 3] > 0.5) & (thin["nor"][:, :, 3] > 0.5)
    lean = np.degrees(np.arccos(np.clip((n * n2).sum(2)[ok], -1, 1)))
    print(f"normals of the thin model lean {np.median(lean):.1f} degrees, 95%: {np.percentile(lean, 95):.0f}")
    # Where a piece folds over, no relief is better than a wrong one.
    ok &= out[:, :, 2] > 0.15
    out[~ok] = (0, 0, 1)
    out /= np.linalg.norm(out, axis=2)[:, :, None]
    return save(f"{name}_normal", spread(out, ok) * 0.5 + 0.5, "Non-Color", folder)


def save(name, pic, space, folder, ext="png"):
    img = bpy.data.images.new(name, SIZE, SIZE, alpha=False)
    img.colorspace_settings.name = space
    px = np.ones((SIZE, SIZE, 4), np.float32)
    px[:, :, :3] = pic
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = f"{folder}/{name}.{ext}"
    img.file_format = "PNG" if ext == "png" else "JPEG"
    img.save() if ext == "png" else img.save(quality=93)
    if ext == "jpg":
        _without_profile(img.filepath_raw)
        img.reload()
    return img


def _without_profile(path):
    """Takes the colour profile out of a JPEG: Godot cannot read a file that has one."""
    with open(path, "rb") as f:
        data = f.read()
    out, at = data[:2], 2
    while data[at + 1] != 0xDA:  # up to the picture itself
        size = 2 + int.from_bytes(data[at + 2 : at + 4], "big")
        if data[at + 1] != 0xE2:
            out += data[at : at + size]
        at += size
    with open(path, "wb") as f:
        f.write(out + data[at:])


def bake(ob, atlas_mats, kinds):
    """Bakes position, normal, own uv and part number of the faces of each atlas."""
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = 1
    s.cycles.device = "CPU"
    s.render.bake.margin = 0
    s.render.bake.use_clear = True
    s.view_settings.view_transform = "Raw"
    out = [{} for _ in atlas_mats]
    for kind in kinds:
        source, scale, add = KINDS[kind]
        images = []
        for i, m in enumerate(atlas_mats):
            img = bpy.data.images.new(f"{kind}{i}", SIZE, SIZE, alpha=True, float_buffer=True)
            img.colorspace_settings.name = "Non-Color"
            img.generated_color = (0, 0, 0, 0)
            images.append(img)
            t = m.node_tree
            t.nodes.clear()
            o = t.nodes.new("ShaderNodeOutputMaterial")
            e = t.nodes.new("ShaderNodeEmission")
            t.links.new(e.outputs[0], o.inputs[0])
            if source in ("Position", "Normal"):
                g = t.nodes.new("ShaderNodeNewGeometry")
                val = g.outputs[source]
            elif source == "Tangent":
                g = t.nodes.new("ShaderNodeTangent")
                g.direction_type = "UV_MAP"
                g.uv_map = "UVMap"
                val = g.outputs[0]
            else:
                g = t.nodes.new("ShaderNodeAttribute")
                g.attribute_name = source
                val = g.outputs["Vector"]
            vm = t.nodes.new("ShaderNodeVectorMath")
            vm.operation = "MULTIPLY_ADD"
            vm.inputs[1].default_value = (scale,) * 3
            vm.inputs[2].default_value = (add,) * 3
            t.links.new(val, vm.inputs[0])
            t.links.new(vm.outputs[0], e.inputs[0])
            tex = t.nodes.new("ShaderNodeTexImage")
            tex.image = img
            t.nodes.active = tex
        for o in bpy.context.selected_objects:
            o.select_set(False)
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type="EMIT")
        for i, img in enumerate(images):
            px = np.empty(SIZE * SIZE * 4, np.float32)
            img.pixels.foreach_get(px)
            px = px.reshape(SIZE, SIZE, 4)
            if kind == "pos":
                px[:, :, :3] = px[:, :, :3] * 4 - 2
            out[i][kind] = px
            bpy.data.images.remove(img)
    return out


def spread(img, mask, rounds=14):
    """Grows the painted islands outwards, so no seam shows when the picture shrinks."""
    img, mask = img.copy(), mask.copy()
    for _ in range(rounds):
        total, count = np.zeros_like(img), np.zeros(mask.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            sm = np.roll(mask, (dy, dx), (0, 1))
            total += np.roll(img, (dy, dx), (0, 1)) * sm[..., None]
            count += sm
        new = ~mask & (count > 0)
        img[new] = total[new] / count[new][:, None]
        mask |= new
    return img


def finish(tx, name, folder, metres):
    """Writes colour and roughness, gives back the relief as normals. metres: size of one texel, so relief keeps its real slope."""
    m = tx.mask
    full = np.zeros((SIZE, SIZE, 1))
    full[m] = (tx.high * PX)[:, None]
    h = spread(full, m, 3)[:, :, 0]
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * metres)
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * metres)
    nor = np.stack([-gx, -gy, np.ones_like(gx)], 2)
    nor /= np.linalg.norm(nor, axis=2)[:, :, None]
    nor[~m] = (0, 0, 1)
    col = np.zeros((SIZE, SIZE, 3))
    col[m] = np.clip(tx.colour, 0, 1)
    rough = np.zeros((SIZE, SIZE, 3))
    rough[m] = np.stack([np.ones_like(tx.rough), np.clip(tx.rough, 0.03, 1), np.zeros_like(tx.rough)], 1)
    return {
        "albedo": save(f"{name}_albedo", spread(col, m), "sRGB", folder, COLOUR_EXT),
        "orm": save(f"{name}_orm", spread(rough, m), "Non-Color", folder, "jpg"),
    }, nor


# --- patterns -----------------------------------------------------------------------------------


def stroke(x, y, a, b, w0, w1, bend=0.0):
    """A brush stroke from a to b, 0..1; width goes w0 to w1 and ends in a point."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    length = np.linalg.norm(d)
    u = d / length
    px, py = x - a[0], y - a[1]
    t = (px * u[0] + py * u[1]) / length
    off = -px * u[1] + py * u[0] - bend * 4 * t * (1 - t)
    w = (w0 + (w1 - w0) * np.clip(t, 0, 1)) * np.sqrt(np.clip(1.02 - t, 0, 1)) * smooth(-0.04, 0.02, t)
    return smooth(1.6, -1.6, np.abs(off) - w) * (t < 1.02) * (t > -0.04)


def skin(tx, q, tones, blush=1.0, eye=1.0, lid=1.0):
    """lid: how high the upper lid stands (1 = wide open); blush: rosy cheeks against a child's; eye: how far the eyes open against the boy's."""
    x, y, f = np.abs(tx.x[q]), tx.y[q], tx.f[q]
    p = tx.p[q]
    base = mix(rgb(tones[0]), rgb(tones[1]), 0.5 + 0.5 * cloud(p / 60, 1))
    spot = lambda cx, cy, r, k: k * np.exp(-(((x - cx) ** 2 + (y - cy) ** 2) / r**2))  # noqa: E731
    front = (f > 20).astype(float)
    red = spot(134, 500, 40, 0.62 * blush) * front + spot(0, 484, 24, 0.35) * (f > 170) + spot(236, 440, 46, 0.45)
    red += spot(64, 1262, 34, 0.25) * front + smooth(1080, 1130, y) * 0.35 * (x > 210)
    base = mix(base, rgb("E8866C"), np.clip(red, 0, 0.8))
    # Lips follow the seam of the mouth.
    seam = 556 - 21 * np.clip(x / 67, 0, 1.2) ** 2
    up, low = 10 * np.sqrt(np.clip(1 - (x / 67) ** 2, 0, 1)), 15 * np.sqrt(np.clip(1 - (x / 61) ** 2, 0, 1))
    # Soft towards the corners, and never thinner than the fold of the lip itself (else pale streaks show).
    up, low = np.maximum(up, 5), np.maximum(low, 6)
    lips = smooth(-1.1, -0.3, (y - seam) / up) * smooth(1.2, 0.45, (y - seam) / low) * smooth(70, 58, x) * (f > 120)
    base = mix(base, rgb("C9605A"), 0.75 * lips)
    line = np.exp(-(((y - seam) / 1.7) ** 2)) * (x < 69) * (f > 120)
    base = mix(base, rgb("6E2A28"), 0.85 * line)
    # The soft crease over the eye and the warm edge of the lids.
    r = np.hypot((x - 94) / (0.5 + 0.5 * eye), (y - 431) / np.where(y < 431, lid, eye))
    under = 1.0 if eye == 1 else np.where(y < 431, 1.0, 0.45)
    base = mix(base, rgb("B9705A"), 0.35 * under * np.exp(-(((r - 50) / 7) ** 2)) * front)
    fine = noise(p / 1.7, 5) * 0.5 + noise(p / 4.0, 6) * 0.5
    tx.colour[q] = base * (1 + 0.025 * cloud(p / 9, 9))[:, None]
    tx.high[q] = 0.16 * fine
    tx.rough[q] = 0.52 + 0.05 * fine - 0.12 * lips - 0.06 * np.exp(-((x / 40) ** 2)) * front


def strands(tx, q, dark, mid, light, gloss=0.42):
    """Hair and fur locks: strands run along the lock."""
    u, v, r = tx.u[q], tx.v[q], tx.rnd[q]
    p = np.stack([u * 70 + r * 300, v * 1.4 + r * 50, r * 90], 1)
    fine = noise(p, 3) * 0.55 + noise(p * [2.3, 1.2, 1], 4) * 0.45
    broad = noise(p * [0.17, 0.5, 1], 5)
    c = mix(rgb(dark), rgb(mid), np.clip(0.5 + 0.45 * fine + 0.3 * broad + 0.25 * (r - 0.5), 0, 1))
    c = mix(c, rgb(light), np.clip(0.75 * broad + 0.5 * fine - 0.15, 0, 1) * (0.25 + 0.75 * smooth(0.1, 0.7, v)) * 0.6)
    # Darker where a lock dives under its neighbours.
    edge = smooth(0.5, 0.62, u) * smooth(1.0, 0.88, u)
    c = c * (1 - 0.45 * edge - 0.35 * smooth(0.12, 0.0, v))[:, None]
    tx.colour[q] = c
    tx.high[q] = 1.1 * fine + 0.7 * broad
    tx.rough[q] = gloss + 0.12 * fine


def knit(tx, q, colour, rib=False):
    p, x, y, f = tx.p[q], tx.x[q], tx.y[q], tx.f[q]
    th = np.arctan2(x, f)
    stitch = np.sin(p[:, 0] * 2.1 + p[:, 1] * 1.3) * np.sin(y * 2.1)
    if rib:
        stitch = np.cos(th * 74)
    c = rgb(colour) * (1 + 0.07 * cloud(p / 30, 2) + 0.05 * noise(p / 2.2, 3))[:, None]
    tx.colour[q] = c * (1 + (0.12 if rib else 0.035) * stitch)[:, None]
    tx.high[q] = (1.6 if rib else 0.35) * stitch + 0.35 * noise(p / 1.8, 7)
    tx.rough[q] = 0.88


def seam(tx, q, dist, colour, period=9.0, along=None):
    """Two rows of stitches with a small groove; dist: distance to the seam in drawing units."""
    dash = np.sin(along * 2 * math.pi / period) > -0.35
    line = np.exp(-((dist / 1.4) ** 2)) * dash
    tx.colour[q] = mix(tx.colour[q], rgb(colour), 0.85 * line)
    tx.high[q] += 1.3 * line - 1.5 * np.exp(-((dist / 4.0) ** 2))


def denim(tx, q):
    p, x, y, f = tx.p[q], tx.x[q], tx.y[q], tx.f[q]
    ax = np.abs(x)
    twill = np.sin((x + f * 0.8) * 1.9 + y * 1.9)
    slub = noise(p * [0.45, 0.45, 0.05], 2)
    wash = cloud(p / 55, 8)
    c = mix(rgb("2F4F8C"), rgb("6D92CC"), np.clip(0.42 + 0.22 * wash + 0.12 * twill + 0.16 * slub, 0, 1))
    tx.colour[q] = c
    tx.high[q] = 0.45 * twill + 0.35 * slub
    tx.rough[q] = 0.82
    th = np.arctan2(ax - 66, f)
    seam(tx, q, y - 1231, "D9A55A", along=th * 62)
    seam(tx, q, y - 1238, "D9A55A", along=th * 62)
    seam(tx, q, np.where(ax > 100, f + 4, 99), "D9A55A", along=y)
    seam(tx, q, np.where((f > 0) & (y < 1190), ax - 3, 99), "D9A55A", along=y)
    seam(tx, q, np.where(f > 0, np.hypot(ax - 128, y - 1070) - 52, 99), "D9A55A", along=np.arctan2(y - 1070, ax - 128) * 52)
    pocket = np.where(f < 0, np.maximum(np.abs(ax - 72) - 34, np.abs(y - 1128) - 34), 99)
    seam(tx, q, pocket, "D9A55A", along=np.where(np.abs(ax - 72) > np.abs(y - 1128), y, ax))
    worn = smooth(1246, 1254, y)
    tx.colour[q] = mix(tx.colour[q], rgb("9DB6DC"), 0.45 * worn)


def canvas(tx, q, colour):
    p, y = tx.p[q], tx.y[q]
    weave = np.sin(p[:, 0] * 2.0) * np.sin((p[:, 1] + p[:, 2]) * 2.0)
    tx.colour[q] = rgb(colour) * (1 + 0.08 * cloud(p / 25, 4) + 0.05 * weave)[:, None]
    tx.high[q] = 0.4 * weave
    tx.rough[q] = 0.78


def eye(tx, q, inner, outer, kind, middle=None, size=1.0):
    """middle: of the right iris in the drawing, for the painted spark; both eyes have it on the same side."""
    u, v, p = tx.u[q], tx.v[q], tx.p[q]
    if kind == "pupil":
        tx.colour[q] = rgb("0B0808")
    elif kind == "iris":
        a = u * 2 * math.pi
        ray = noise(np.stack([np.cos(a) * 17, np.sin(a) * 17, v * 1.5], 1), 3)
        c = mix(rgb(inner), rgb(outer), np.clip(smooth(0.45, 1.0, v) + 0.35 * ray, 0, 1))
        c = mix(c, rgb(inner) * 1.35, 0.55 * smooth(0.2, 1.0, np.sin(a - 0.0)) * smooth(0.95, 0.6, v))
        c = c * (1 - 0.75 * smooth(0.86, 1.0, v) - 0.5 * smooth(0.62, 0.52, v))[:, None]
        tx.colour[q] = c
    else:
        tx.colour[q] = mix(rgb("F7F4EE"), rgb("E9D3C8"), 0.25 + 0.25 * cloud(p / 14, 2))
    if middle and kind != "eye_white":
        x, y = tx.x[q], tx.y[q]
        x = x - np.where(x > 0, middle[0], -middle[0])
        spark = smooth(1.12, 0.88, np.hypot((x + 13 * size) / 8.5, (y - middle[1] + 15 * size) / 10) / size)
        spark = np.maximum(spark, 0.55 * smooth(1.2, 0.8, np.hypot(x - 14 * size, y - middle[1] - 17 * size) / (4.5 * size)))
        tx.colour[q] = mix(tx.colour[q], rgb("FFFFFF"), spark)
    tx.rough[q] = 0.07


def plain(tx, q, colour, rough, grain=0.05, high=0.2):
    p = tx.p[q]
    k = cloud(p / 6, 3)
    tx.colour[q] = rgb(colour) * (1 + grain * k)[:, None]
    tx.high[q] = high * k
    tx.rough[q] = rough


# --- fur ----------------------------------------------------------------------------------------

ORANGE, DEEP, CREAM, DARK = "E98A2C", "C2601A", "FBEBD2", "2A1712"


def fur_grain(along, across, seed=1):
    """Short hair: long thin noise. along: distance in the direction it lies; across: (n, 2 or 3)."""
    q = np.zeros((len(along), 3))
    q[:, : across.shape[1]] = across
    k = q + along[:, None] * 0.055 * np.array([0.3, 0.5, 1.0])
    return 0.55 * noise(k, seed) + 0.45 * noise(k * 1.9, seed + 3)


def fur_head(tx, q):
    x, y, f = tx.x[q], tx.y[q], tx.f[q]
    ax = np.abs(x)
    d = np.stack([x, y - 440, f - 262], 1)
    dist = np.linalg.norm(d, axis=1)
    grain = fur_grain(dist, d / np.maximum(dist, 1)[:, None] * 52)
    wob = 5 * cloud(tx.p[q] / 26, 12)
    c = mix(rgb(DEEP), rgb(ORANGE), np.clip(0.72 + 0.5 * grain + 0.2 * cloud(tx.p[q] / 70, 2), 0, 1))
    # Cream: muzzle, over the eyes, cheeks and chin.
    front = smooth(-10, 60, f)
    muzzle = smooth(1.25, 0.85, np.hypot(ax / 104, (y - 508) / 66)) * smooth(120, 175, f)
    lids = 0.85 * smooth(1.3, 0.5, np.hypot((ax - 100) / 56, (y - 322) / 32)) * front
    under = 0.8 * smooth(1.25, 0.6, np.hypot((ax - 118) / 78, (y - 478) / 40)) * front
    chin = smooth(515, 575, y + 0.18 * ax + wob) * smooth(-40, 40, f)
    pale = np.clip(np.maximum.reduce([muzzle, lids, under, chin]) + 0.18 * grain * (muzzle + chin > 0.05), 0, 1)
    c = mix(c, rgb(CREAM) * 0.98, pale)
    c = mix(c, rgb("EFA79A"), 0.35 * np.exp(-(((ax - 128) ** 2 + (y - 520) ** 2) / 30**2)) * front)
    # Stripes from the drawing, their edges broken by the hair.
    e = 2.6 * grain + wob * 0.35
    sx, sy = ax + e, y + e
    s = np.zeros(len(x))
    top = f > -10
    for a, b, w0, w1, bend in (
        ((0, 182), (0, 312), 11, 5, 0), ((50, 186), (32, 268), 10, 6, 5), ((38, 252), (16, 308), 7, 3, 2),
        ((106, 200), (68, 272), 10, 6, 5), ((240, 384), (170, 396), 10, 5, -4), ((232, 338), (184, 352), 8, 4, -3),
        ((240, 440), (182, 450), 9, 5, -3),
    ):
        s = np.maximum(s, stroke(sx, sy, a, b, w0, w1, bend) * top)
    th = np.degrees(np.arctan2(ax, -f - 5))  # 0 at the back
    for yy, reach, w in ((222, 62, 9), (268, 78, 11), (318, 74, 12), (370, 82, 12), (424, 72, 12), (476, 64, 11), (528, 52, 10)):
        t = th / reach
        mid = yy + 16 * t * t
        s = np.maximum(s, smooth(1.6, -1.6, np.abs(sy - mid) - w * np.sqrt(np.clip(1 - t, 0, 1)) * (0.55 + 0.45 * np.cos(t * 9))) * (t < 1) * (f < 0))
    c = mix(c, rgb(DARK), 0.94 * s * (1 - muzzle))
    # Whisker spots.
    for px, py in ((78, 484), (88, 495), (72, 505), (94, 510), (82, 520)):
        c = mix(c, rgb("8A5A38"), 0.8 * smooth(4.6, 2.6, np.hypot(ax - px, y - py)) * (f > 150))
    tx.colour[q] = c * (0.93 + 0.13 * grain)[:, None]
    tx.high[q] = grain * (1.2 - 0.75 * pale)
    tx.rough[q] = 0.8


def fur_limb(tx, q, along, across, bands, round_):
    """bands: [(place along, half width, middle angle)]; round_: angle around the limb, degrees."""
    grain = fur_grain(along, across)
    c = mix(rgb(DEEP), rgb(ORANGE), np.clip(0.72 + 0.5 * grain, 0, 1))
    e = 2.4 * grain
    s = np.zeros(len(along))
    for at, w, mid in bands:
        d = np.abs((round_ - mid + 180) % 360 - 180) / 150
        s = np.maximum(s, smooth(1.6, -1.6, np.abs(along + e - at - 12 * d) - w * np.sqrt(np.clip(1 - d, 0, 1))) * (d < 1))
    c = mix(c, rgb(DARK), 0.94 * s)
    tx.colour[q] = c * (0.93 + 0.13 * grain)[:, None]
    tx.high[q] = 1.5 * grain
    tx.rough[q] = 0.8


def fur_pale(tx, q, colour=CREAM, along=None):
    p = tx.p[q]
    grain = fur_grain(tx.y[q] if along is None else along, p[:, :2] * 0.42, 5)
    c = mix(rgb("DDBB92"), rgb(colour), np.clip(0.78 + 0.5 * grain + 0.2 * cloud(p / 40, 4), 0, 1))
    tx.colour[q] = c
    tx.high[q] = 0.7 * grain
    tx.rough[q] = 0.82


# --- linen and embroidery -----------------------------------------------------------------------

RED, INK, WHITE = "B31E2C", "241A1C", "F5EFE2"


def stitched(tx, q, on, colour, a, b):
    """Cross stitch: little raised squares. on: 0/1 where the thread is; a, b: cloth coordinates."""
    cross = np.abs(np.sin(a * math.pi / 4)) * np.abs(np.sin(b * math.pi / 4))
    col = rgb(colour) if isinstance(colour, str) else colour
    k = np.asarray(on, float)
    tx.colour[q] = mix(tx.colour[q], col * (0.78 + 0.28 * cross)[:, None], k)
    tx.high[q] = np.where(k > 0.5, 0.9 + 1.1 * cross, tx.high[q])
    tx.rough[q] = np.where(k > 0.5, 0.7, tx.rough[q])


def diamonds(tx, q, a, b, high, where, period):
    """A red band with white diamonds: a around, b across (0 in the middle), high: half height."""
    qa, qb = np.floor(a / 4) * 4 + 2, np.floor(b / 4) * 4 + 2
    band = where & (np.abs(qb) < high)
    da = np.abs((qa + period / 2) % period - period / 2)
    white = band & (da / (period * 0.46) + np.abs(qb) / (high * 0.86) < 1)
    dot = band & (da + np.abs(qb) < 7)
    small = band & (np.abs(da - period / 2) + np.abs(np.abs(qb) - high * 0.72) < 7)
    stitched(tx, q, band & ~white, RED, a, b)
    stitched(tx, q, white, WHITE, a, b)
    stitched(tx, q, dot | small, INK, a, b)


def line(tx, q, a, b, where, colour):
    stitched(tx, q, where & (np.abs(b) < 3.2), colour, a, b)


def linen(tx, q, sleeve):
    """sleeve: (across the hem, distance from the hem, side) worked out by the builder."""
    p, x, y, f = tx.p[q], tx.x[q], tx.y[q], tx.f[q]
    warp = noise(p * [0.9, 0.9, 0.05], 2)
    weft = noise(p * [0.05, 0.05, 0.9], 3)
    weave = np.sin(x * 2.0 + f * 2.0) * np.sin(y * 2.0)
    c = mix(rgb("D9CFBA"), rgb("F6F0E3"), np.clip(0.66 + 0.2 * warp + 0.2 * weft + 0.18 * cloud(p / 60, 5), 0, 1))
    tx.colour[q] = c * (1 + 0.03 * weave)[:, None]
    tx.high[q] = 0.45 * weave + 0.4 * warp + 0.4 * weft
    tx.rough[q] = 0.87
    around, up, on_sleeve = sleeve
    body = ~on_sleeve
    arc = np.arctan2(x, f - 4) * 160
    hem = body & (y > 1040)
    diamonds(tx, q, arc, y - 1136, 25, hem, 32)
    line(tx, q, arc, y - 1101, hem, INK)
    line(tx, q, arc, y - 1171, hem, INK)
    front = body & (f > 20) & (y < 990)
    diamonds(tx, q, y - 752, x, 41, front, 62)
    line(tx, q, y, np.abs(x) - 48, front, INK)
    diamonds(tx, q, around, up - 32, 23, on_sleeve, 32)
    line(tx, q, around, up - 64, on_sleeve, INK)
    line(tx, q, around, up - 148, on_sleeve, RED)
    line(tx, q, around, up - 200, on_sleeve, RED)
    diamonds(tx, q, around, up - 174, 15, on_sleeve, 40)


def belt(tx, q):
    p, x, y, f = tx.p[q], tx.x[q], tx.y[q], tx.f[q]
    th = np.arctan2(x, f - 7)
    arc = th * 150
    mid = 980 + 20 * np.clip(np.cos(th), 0, 1) ** 2
    b = y - mid
    thread = np.sin(arc * 1.7) * 0.5 + noise(np.stack([arc * 0.9, b * 0.1, b * 0], 1), 3) * 0.5
    c = np.repeat(rgb("7C1C26")[None], len(x), 0)
    qa, qb = np.floor(arc / 3) * 3 + 1.5, np.floor(b / 3) * 3 + 1.5
    k = np.floor((qa + 15.5) / 31).astype(int)
    da = np.abs((qa + 15.5) % 31 - 15.5)
    on = da / 13 + np.abs(qb) / 21 < 1
    c[on] = np.where((k[on] % 2 == 0)[:, None], rgb("C79A3E"), rgb("3F6B4A"))
    core = da / 13 + np.abs(qb) / 21 < 0.4
    c[core] = rgb("7C1C26")
    c[np.abs(np.abs(b) - 23) < 1.8] = rgb("C79A3E")
    tx.colour[q] = c * (0.9 + 0.16 * thread)[:, None]
    tx.high[q] = 0.9 * thread + 0.7 * on
    tx.rough[q] = 0.92
