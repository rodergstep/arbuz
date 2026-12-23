"""Renders the interface's crafted pieces to assets/ui: learning card, album book, microphone, the open
album, panel, picture frames, round buttons, country hoops, star sticker, title sign, door card and cloth buttons.

Run tools/paint_ui_cloth.py first, then:
Blender --background --factory-startup --python tools/blender/render_ui.py -- [card book mic album panel ...]
One light for all: the sun from the upper left. 1 unit = 100 screen pixels, rendered at 2x.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ART = os.path.join(ROOT, "build", "art", "ui")
WOOD = os.path.join(ROOT, "assets", "materials", "wood")


def image_node(nodes, path, data=False):
    node = nodes.new("ShaderNodeTexImage")
    node.image = bpy.data.images.load(path)
    if data:
        node.image.colorspace_settings.name = "Non-Color"
    return node


def material(name, color=(0.8, 0.8, 0.8), rough=0.5, metal=0.0, image=None, height=None, bump=0.2, tint=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if image:
        tex = image_node(nodes, image)
        out = tex.outputs["Color"]
        if tint:
            mix = nodes.new("ShaderNodeMix")
            mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
            mix.inputs[0].default_value = 1
            links.new(out, mix.inputs[6])
            mix.inputs[7].default_value = (*tint, 1)
            out = mix.outputs[2]
        links.new(out, bsdf.inputs["Base Color"])
    if height:
        tex = image_node(nodes, height, True)
        node = nodes.new("ShaderNodeBump")
        node.inputs["Strength"].default_value = bump
        node.inputs["Distance"].default_value = 0.03
        links.new(tex.outputs["Color"], node.inputs["Height"])
        links.new(node.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def wood(tint=(1.0, 0.86, 0.68)):
    return material("wood", rough=0.5, image=os.path.join(WOOD, "albedo.jpg"), height=os.path.join(WOOD, "albedo.jpg"), bump=0.35, tint=tint)


def solid(name, verts, faces, mat, bevel=0.0, uv=None, segments=4):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    layer = mesh.uv_layers.new(name="UV")
    for loop in mesh.loops:
        co = mesh.vertices[loop.vertex_index].co
        layer.data[loop.index].uv = uv(co) if uv else (co.x, co.y)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if bevel:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width, mod.segments, mod.limit_method = bevel, segments, "ANGLE"
    for poly in mesh.polygons:
        poly.use_smooth = True
    mod = obj.modifiers.new("normals", "WEIGHTED_NORMAL")
    mod.keep_sharp = True
    return obj


def prism(name, outline, z0, z1, mat, bevel=0.0, uv=None):
    n = len(outline)
    verts = [(x, y, z0) for x, y in outline] + [(x, y, z1) for x, y in outline]
    faces = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return solid(name, verts, faces, mat, bevel, uv)


def box(name, a, b, mat, bevel=0.0, uv=None):
    return prism(name, [(a[0], a[1]), (b[0], a[1]), (b[0], b[1]), (a[0], b[1])], a[2], b[2], mat, bevel, uv)


def frame(x0, y0, x1, y1, width, z0, z1, mat, bevel):
    """Four mitred mouldings; the grain runs along each."""
    o, w = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], width
    i = [(x0 + w, y0 + w), (x1 - w, y0 + w), (x1 - w, y1 - w), (x0 + w, y1 - w)]
    for k in range(4):
        n = (k + 1) % 4
        flat = k % 2 == 0
        uv = (lambda c, s=k * 0.37: (c.y * 0.42 + s, c.x * 0.24 + s)) if flat else (lambda c, s=k * 0.37: (c.x * 0.42 + s, c.y * 0.24 + s))
        prism("beam%d" % k, [o[k], o[n], i[n], i[k]], z0, z1, mat, bevel, uv)


def star(points, outer, inner):
    return [(math.sin(math.pi * i / points) * (outer if i % 2 == 0 else inner), math.cos(math.pi * i / points) * (outer if i % 2 == 0 else inner)) for i in range(points * 2)][::-1]


def setup(width, height, fill=0.55, sun=3.2, samples=96):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (1, 0.97, 0.92, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = fill
    scene.world = world
    light = bpy.data.lights.new("sun", "SUN")
    light.energy, light.angle, light.color = sun, math.radians(6), (1, 0.95, 0.86)
    obj = bpy.data.objects.new("sun", light)
    obj.rotation_euler = Vector((0.62, -0.78, -1.0)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(obj)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    bpy.context.collection.objects.link(cam)
    scene.camera = cam
    return cam


def render(name):
    bpy.context.scene.render.filepath = os.path.join(ROOT, "assets", "ui", name + ".png")
    bpy.ops.render.render(write_still=True)
    print("RENDERED", name)


def card():
    cam = setup(2320, 1220, 0.62, 2.1, 40)
    cam.data.type, cam.data.ortho_scale = "ORTHO", 11.6
    cam.location = (5.8, -3.05, 10)
    plain = wood()
    paper = material("paper", rough=0.9, image=os.path.join(ART, "paper.png"), height=os.path.join(ART, "paper_height.png"), bump=0.25)
    box("paper", (0.1, -6.0, -0.1), (11.5, -0.1, 0.0), paper, 0, lambda c: (c.x / 11.6, 1 + c.y / 6.1))
    frame(0.02, -6.08, 11.58, -0.02, 0.32, 0, 0.30, plain, 0.07)
    # The window for the live picture (700 x 510 at 50, 50) in its own slim moulding.
    frame(0.40, -5.70, 7.60, -0.40, 0.13, 0, 0.16, wood((0.78, 0.60, 0.44)), 0.045)
    brass = material("brass", (0.80, 0.55, 0.20), 0.28, 1.0)
    for x in (0.18, 11.42):
        for y in (-0.18, -5.92):
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.075, location=(x, y, 0.30), segments=32, ring_count=16)
            bpy.context.object.scale.z = 0.5
            bpy.context.object.data.materials.append(brass)
            bpy.ops.object.shade_smooth()
    render("learning_card")


def book():
    cam = setup(640, 640, 0.5, 2.3)
    cloth = material("cloth", rough=0.85, image=os.path.join(ART, "cover.png"), height=os.path.join(ART, "cover_height.png"), bump=0.5)
    plain = material("plain", (0.022, 0.12, 0.38), 0.85)
    pages = material("pages", (0.93, 0.85, 0.68), 0.9)
    gold = material("gold", (1.0, 0.62, 0.10), 0.3, 0.55)
    red = material("ribbon", (0.55, 0.02, 0.03), 0.55)
    w, h, t = 1.6, 2.08, 0.46
    box("back", (0, 0, 0), (w, h, 0.07), plain, 0.03)
    box("front", (0, 0, t), (w, h, t + 0.07), cloth, 0.03, lambda c: (c.x / w, c.y / h))
    spine = [(-0.13 * math.sin(a), 0.035 + (t + 0.0) * (0.5 - 0.5 * math.cos(a))) for a in [math.pi * i / 12 for i in range(13)]]
    ring = [(0.04, 0.0)] + spine + [(0.04, t + 0.07)]
    n = len(ring)
    verts = [(x, 0, z) for x, z in ring] + [(x, h, z) for x, z in ring]
    solid("spine", verts, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], plain, 0.012)
    for i in range(13):
        z = 0.075 + i * (t - 0.08) / 13
        inset = 0.07 + 0.012 * (i % 3)
        box("leaf%d" % i, (0.02, inset, z), (w - inset, h - inset, z + 0.024), pages, 0.006)
    body = prism("star", star(5, 0.56, 0.27), 0, 0.10, gold, 0.045)
    body.location = (w / 2, 1.30, t + 0.07)
    box("ribbon", (1.12, -0.34, t - 0.06), (1.30, 0.3, t - 0.045), red, 0.004)
    root = bpy.data.objects.new("root", None)
    bpy.context.collection.objects.link(root)
    for obj in list(bpy.context.collection.objects):
        if obj.type == "MESH":
            obj.parent = root
    root.rotation_euler = (0, 0, math.radians(9))
    cam.data.lens = 85
    target = Vector((0.66, 0.98, 0.2))
    cam.location = target + Vector((1.5, -3.3, 6.0))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    render("album_book")


def mic():
    cam = setup(384, 384, 0.45, 2.4)
    steel = material("steel", (0.36, 0.38, 0.42), 0.35, 0.5)
    nodes, links = steel.node_tree.nodes, steel.node_tree.links
    checker, bump = nodes.new("ShaderNodeTexChecker"), nodes.new("ShaderNodeBump")
    coords = nodes.new("ShaderNodeTexCoord")
    checker.inputs["Scale"].default_value = 44
    bump.inputs["Strength"].default_value = 0.6
    links.new(coords.outputs["UV"], checker.inputs["Vector"])
    links.new(checker.outputs["Fac"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], nodes["Principled BSDF"].inputs["Normal"])
    body = material("body", (0.70, 0.045, 0.04), 0.3)
    brass = material("brass", (0.95, 0.62, 0.18), 0.28, 0.9)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.62, location=(0, 0, 0), segments=64, ring_count=32)
    bpy.context.object.data.materials.append(steel)
    bpy.ops.object.shade_smooth()
    for low, high, z, depth, mat in ((0.44, 0.50, -0.52, 0.2, brass), (0.24, 0.41, -1.36, 1.5, body), (0.27, 0.27, -2.13, 0.1, brass)):
        bpy.ops.mesh.primitive_cone_add(radius1=low, radius2=high, depth=depth, location=(0, 0, z), vertices=64)
        obj = bpy.context.object
        obj.data.materials.append(mat)
        mod = obj.modifiers.new("b", "BEVEL")
        mod.width, mod.segments = 0.04, 4
        bpy.ops.object.shade_auto_smooth(angle=0.7)
    root = bpy.data.objects.new("root", None)
    bpy.context.collection.objects.link(root)
    for obj in bpy.context.collection.objects:
        if obj.type == "MESH":
            obj.parent = root
    root.rotation_euler = (math.radians(-72), 0, math.radians(-28))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 3.3
    cam.location = (-0.36, -0.66, 9)
    render("microphone")


def cloth(name, bump=0.4):
    return material(name, rough=0.88, image=os.path.join(ART, name + ".png"), height=os.path.join(ART, name + "_height.png"), bump=bump)


def flat(width, height, fill=0.6, sun=2.1, samples=40, zoom=2):
    """A camera straight above: 1 unit = 100 screen pixels, the picture at 2x, the middle at 0, 0."""
    cam = setup(int(width * zoom), int(height * zoom), fill, sun, samples)
    cam.data.type, cam.data.ortho_scale = "ORTHO", max(width, height) / 100
    cam.location = (0, 0, 10)


def grid(name, columns, rows, at, mat, uv):
    """A smooth sheet through at(s, t)."""
    verts = [at(i / columns, j / rows) for j in range(rows + 1) for i in range(columns + 1)]
    n = columns + 1
    obj = solid(name, verts, [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(rows) for i in range(columns)], mat, 0, uv)
    return obj


def album():
    """The open album, 1040 x 640: linen covers, a block of pages each side, falling into the spine."""
    flat(1040, 640, 0.62, 2.0)
    pages = material("pages", (0.86, 0.76, 0.58), 0.9)
    paper = cloth("page", 0.25)
    box("cover", (-5.12, -3.10, -0.10), (5.12, 3.10, 0.0), cloth("linen"), 0.05, lambda c: (c.x * 0.4, c.y * 0.4))
    for side in (-1, 1):
        for k in range(5):
            x = 4.98 - k * 0.018
            a, b = sorted((0, side * x))
            box("block", (a, -2.95 + k * 0.012, 0.03 * k), (b, 2.95 - k * 0.012, 0.03 * k + 0.022), pages, 0.006)

        def at(s, t, side=side):
            x = 4.88 * s
            z = 0.16 + 0.24 * (1 - math.exp(-x / 0.35)) * (1 - 0.45 * s)
            return (side * x, (t - 0.5) * 5.82, z)

        sheet = grid("page", 60, 4, at if side > 0 else (lambda s, t, at=at: at(1 - s, t)), paper, lambda c, side=side: ((c.x / 4.88 if side > 0 else 1 + c.x / 4.88), 0.5 + c.y / 5.82))
        sheet.modifiers.clear()
    box("ribbon", (-0.05, -3.18, 0.30), (0.05, 2.88, 0.305), material("ribbon", (0.55, 0.02, 0.03), 0.55))
    render("album_open")


def panel():
    """The parents' panel, 1180 x 660: the learning card's frame and paper, no window."""
    flat(1180, 660, 0.62, 2.1)
    paper = material("paper", rough=0.9, image=os.path.join(ART, "page.png"), height=os.path.join(ART, "page_height.png"), bump=0.25)
    box("paper", (-5.8, -3.2, -0.1), (5.8, 3.2, 0.0), paper, 0, lambda c: (0.02 + 0.96 * (c.x / 11.6 + 0.5), 0.2 + 0.7 * (c.y / 6.4 + 0.5)))
    frame(-5.88, -3.28, 5.88, 3.28, 0.32, 0, 0.30, wood(), 0.07)
    brass_pins(5.72, 3.12, 0.30)
    render("panel")


def brass_pins(x, y, z, r=0.075):
    brass = material("brass", (0.80, 0.55, 0.20), 0.28, 1.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(sx * x, sy * y, z), segments=32, ring_count=16)
            bpy.context.object.scale.z = 0.5
            bpy.context.object.data.materials.append(brass)
            bpy.ops.object.shade_smooth()


def tile():
    """A slim picture frame, 160 x 160, open in the middle."""
    flat(160, 160)
    frame(-0.78, -0.78, 0.78, 0.78, 0.10, 0, 0.14, wood((0.86, 0.66, 0.47)), 0.035)
    render("tile_frame")


def pocket():
    """What he hasn't found yet, 160 x 160: a linen patch sewn on the page, with a question mark."""
    flat(160, 160)
    box("patch", (-0.72, -0.72, 0), (0.72, 0.72, 0.05), cloth("cream"), 0.03, lambda c: (c.x * 0.4, c.y * 0.4))
    red = material("thread", (0.42, 0.02, 0.03), 0.7)
    for k in range(11):
        at = -0.6 + 0.12 * k
        for x, y, along in ((at, 0.62, True), (at, -0.62, True), (0.62, at, False), (-0.62, at, False)):
            a, b = (0.036, 0.011) if along else (0.011, 0.036)
            box("stitch", (x - a, y - b, 0.045), (x + a, y + b, 0.066), red, 0.008)
    bpy.ops.object.text_add(location=(0, 0, 0.05))
    text = bpy.context.object
    text.data.body, text.data.size = "?", 1.05
    text.data.font = bpy.data.fonts.load(os.path.join(ROOT, "assets", "fonts", "nunito", "Nunito.ttf"))
    text.data.align_x, text.data.align_y = "CENTER", "CENTER"
    text.data.extrude, text.data.bevel_depth, text.data.offset = 0.012, 0.012, 0.022
    text.data.materials.append(material("felt", (0.20, 0.14, 0.08), 0.95))
    render("tile_unknown")


def disc(radius, z0, z1, mat, bevel, uv=None, n=96):
    return prism("disc", [(math.cos(math.tau * i / n) * radius, math.sin(math.tau * i / n) * radius) for i in range(n)], z0, z1, mat, bevel, uv or (lambda c: (c.y * 0.3, c.x * 0.2)))


def ring(inner, outer, z0, z1, mat, bevel, n=96):
    verts, faces = [], []
    for i in range(n):
        c, s = math.cos(math.tau * i / n), math.sin(math.tau * i / n)
        verts += [(c * inner, s * inner, z0), (c * outer, s * outer, z0), (c * outer, s * outer, z1), (c * inner, s * inner, z1)]
    for i in range(n):
        a, b = i * 4, (i + 1) % n * 4
        faces += [(a + k, a + (k + 1) % 4, b + (k + 1) % 4, b + k)[::-1] for k in range(4)]
    return solid("ring", verts, faces, mat, bevel, lambda c: (math.atan2(c.y, c.x) * 0.7, math.hypot(c.x, c.y) * 0.4))


def round_button(name, size, sign, mat):
    """A turned wooden button with a sign standing out of a linen middle."""
    flat(size, size, 0.6, 2.3)
    r = size / 200 * 0.93
    ring(r * 0.80, r, 0, 0.20, wood(), 0.06)
    disc(r * 0.82, 0, 0.05, cloth("linen"), 0.0, lambda c: (c.x * 0.4, c.y * 0.4))
    for k, outline in enumerate(sign(r)):
        prism("sign%d" % k, outline, 0.05, 0.15 + 0.004 * k, mat, 0.045)
    render(name)


def close():
    def sign(r):
        a, w = r * 0.46, r * 0.10
        bar = [(-a, -w), (a, -w), (a, w), (-a, w)]
        return [[((x - y * s) * 0.7071, (x * s + y) * 0.7071) for x, y in bar] for s in (1, -1)]

    round_button("button_close", 136, sign, material("bone", (0.93, 0.84, 0.66), 0.45))


def play():
    round_button("button_play", 260, lambda r: [[(-r * 0.30, -r * 0.48), (r * 0.54, 0), (-r * 0.30, r * 0.48)]], material("gold", (1.0, 0.62, 0.10), 0.3, 0.55))


def hoop(name):
    """A country sewn in a wooden embroidery hoop, 136 x 136."""
    flat(136, 136, 0.6, 2.2)
    disc(0.58, 0, 0.03, cloth(name), 0.0, lambda c: (0.5 + c.x / 1.2, 0.5 + c.y / 1.2))
    ring(0.545, 0.62, 0, 0.13, wood((1.0, 0.80, 0.56)), 0.03)
    brass = material("brass", (0.80, 0.55, 0.20), 0.28, 1.0)
    box("screw", (-0.07, 0.585, 0.02), (0.07, 0.665, 0.13), brass, 0.02)
    render("place_" + name)


def sticker():
    """A gold star with a white sticker edge, 96 x 96."""
    flat(96, 96, 0.6, 2.2)
    prism("edge", star(5, 0.46, 0.25), 0, 0.02, material("edge", (0.95, 0.93, 0.88), 0.4), 0.012)
    prism("star", star(5, 0.38, 0.19), 0.02, 0.09, material("gold", (1.0, 0.62, 0.10), 0.28, 0.5), 0.035)
    render("sticker_star")


def title_sign():
    """The game's name on the title screen, 760 x 150: gold letters on blue linen in a wooden frame."""
    flat(760, 150, 0.6, 2.2)
    box("cloth", (-3.6, -0.6, -0.1), (3.6, 0.6, 0.0), cloth("linen"), 0, lambda c: (c.x * 0.4, c.y * 0.4))
    frame(-3.76, -0.71, 3.76, 0.71, 0.17, 0, 0.18, wood(), 0.05)
    brass_pins(3.675, 0.625, 0.18, 0.05)
    bpy.ops.object.text_add(location=(0, 0, 0.0))
    text = bpy.context.object
    text.data.body, text.data.size = "Tygrytsa's Journey", 0.86
    text.data.font = bpy.data.fonts.load(os.path.join(ROOT, "assets", "fonts", "nunito", "Nunito.ttf"))
    text.data.align_x, text.data.align_y = "CENTER", "CENTER"
    text.data.space_character = 1.06
    text.data.extrude, text.data.bevel_depth, text.data.offset = 0.05, 0.014, 0.022
    text.data.materials.append(material("gold", (1.0, 0.62, 0.10), 0.3, 0.55))
    render("title_sign")


def door_card():
    """The face of a door card, 380 x 460, for a 1.9 x 2.3 m card in the world."""
    flat(380, 460, 0.7, 1.9)
    box("cloth", (-1.85, -2.25, -0.1), (1.85, 2.25, 0.0), cloth("question"), 0, lambda c: (0.5 + c.x / 3.8, 0.5 + c.y / 4.6))
    frame(-1.89, -2.29, 1.89, 2.29, 0.20, 0, 0.18, wood(), 0.05)
    render("door_card")


def door_frame():
    """The frame of the door's picture, 580 x 440, open in the middle (520 x 390)."""
    flat(580, 440)
    frame(-2.88, -2.18, 2.88, 2.18, 0.30, 0, 0.26, wood(), 0.07)
    brass_pins(2.73, 2.03, 0.26, 0.065)
    render("door_frame")


def button(colour, thread):
    """A cloth button for the parents, 160 x 80, stitched round the edge; stretched as a nine-patch."""
    # At 1x: a nine-patch draws its corners pixel for pixel.
    flat(160, 80, 0.62, 2.0, 96, 1)
    box("pad", (-0.77, -0.37, 0), (0.77, 0.37, 0.09), cloth(colour), 0.05, lambda c: (c.x * 0.4, c.y * 0.4))
    line = material("thread", thread, 0.7)
    for k in range(15):
        x = -0.63 + 0.09 * k
        for y in (-0.29, 0.29):
            box("stitch", (x - 0.028, y - 0.009, 0.085), (x + 0.028, y + 0.009, 0.103), line, 0.006)
    for k in range(6):
        y = -0.225 + 0.09 * k
        for x in (-0.69, 0.69):
            box("stitch", (x - 0.009, y - 0.028, 0.085), (x + 0.009, y + 0.028, 0.103), line, 0.006)
    render("button_" + colour)


PIECES = {
    "card": card, "book": book, "mic": mic, "album": album, "panel": panel, "tile": tile, "pocket": pocket, "close": close, "play": play,
    "ukraine": lambda: hoop("ukraine"), "england": lambda: hoop("england"), "sticker": sticker, "door_card": door_card, "door_frame": door_frame, "title_sign": title_sign,
    "linen": lambda: button("linen", (0.88, 0.80, 0.62)), "gold": lambda: button("gold", (0.45, 0.03, 0.04)),
}
if __name__ == "__main__":
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(PIECES)
    for one in names:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        PIECES[one]()
