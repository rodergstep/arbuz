"""Turns a built character (separate parts) into one skinned mesh with two painted 2K atlases, a
skeleton and its movements, and writes the .glb."""
import math
import os

import bmesh
import bpy
import character_face
import character_paint as paint
import character_rig
import numpy as np
from character_kit import PX, neighbours
from mathutils import Matrix, Quaternion, Vector

RIGID = {"Hair": "head", "Eye": "head", "iris": "head", "pupil": "head", "Brow": "head", "Lash": "head", "Lip": "head",
         "Nose": "head", "Ear": "head", "EarIn": "head", "Fur": "head", "Ruff": "head", "Mouth": "head", "Cornea": "head", "FurCollar": "neck_01"}
SIDED = {"Shoe": "foot", "Sole": "foot", "Lace": "foot", "Sock": "calf", "Paw": "hand", "PawFoot": "foot"}
TAIL_BONES = 4
CLOTH = ()  # further materials of remeshed clothes, which need a layout of their own
CLOSE = False  # also write <name>_close.glb, every detail in the shape itself (the game does not need it)


def _islands(n, faces):
    """Number of the connected piece every vertex belongs to."""
    a, b = neighbours(n, faces)
    lab = np.arange(n)
    while True:
        new = lab.copy()
        np.minimum.at(new, a, lab[b])
        new = new[new]
        if (new == lab).all():
            return lab
        lab = new


def merge(name, ground, neck_y):
    """One mesh. Keeps per corner: own uv and a random number per piece; per face: part, atlas."""
    parts = []
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for ob in obs:
        me = ob.data
        kind = me.materials[0].name if me.materials else "skin"
        print("part", ob.name, kind, sum(len(p.vertices) - 2 for p in me.polygons)) if len(me.polygons) > 3000 else None
        if kind not in parts:
            parts.append(kind)
        base = ob.name.split(".")[0]
        if base in RIGID or base in SIDED:
            ob.vertex_groups.clear()
            bone = RIGID.get(base)
            if bone is None:
                bone = SIDED[base] + ("_l" if np.mean([v.co.x for v in me.vertices]) > 0 else "_r")
            ob.vertex_groups.new(name=bone).add(range(len(me.vertices)), 1.0, "REPLACE")
        if base == "Tail":
            # Along the tail, from bone to bone.
            uv = np.zeros(len(me.loops) * 2)
            me.uv_layers[0].data.foreach_get("uv", uv)
            lv = np.empty(len(me.loops), int)
            me.loops.foreach_get("vertex_index", lv)
            v = np.zeros(len(me.vertices))
            np.maximum.at(v, lv, uv[1::2])
            where = v * TAIL_BONES - 0.5
            for i in range(TAIL_BONES):
                w = np.clip(1 - np.abs(np.clip(where, 0, TAIL_BONES - 1) - i), 0, 1)
                g = ob.vertex_groups.new(name=f"tail_0{i + 1}")
                for k in np.where(w > 0)[0]:
                    g.add([int(k)], float(w[k]), "REPLACE")
        bpy.context.view_layer.objects.active = ob
        for o in bpy.context.selected_objects:
            o.select_set(False)
        ob.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        n = len(me.vertices)
        lab = _islands(n, [list(p.vertices) for p in me.polygons])
        lots = {v: k for k, v in enumerate(np.unique(lab))}
        rnd = np.array([((lots[v] + 1) * 0.61803) % 1 for v in lab])
        own = me.attributes.new("own", "FLOAT_VECTOR", "CORNER")
        loops = np.empty(len(me.loops), int)
        me.loops.foreach_get("vertex_index", loops)
        uv = np.zeros(len(loops) * 2)
        if me.uv_layers:
            me.uv_layers[0].data.foreach_get("uv", uv)
        own.data.foreach_set("vector", np.column_stack([uv.reshape(-1, 2), rnd[loops]]).ravel())
        num = me.attributes.new("part", "FLOAT_VECTOR", "FACE")
        num.data.foreach_set("vector", np.tile([(parts.index(kind) + 1) / 64, 0, 0], len(me.polygons)))
        while len(me.uv_layers) > 1:
            me.uv_layers.remove(me.uv_layers[-1])
        if not me.uv_layers:
            me.uv_layers.new(name="UVMap")
        me.uv_layers[0].name = "UVMap"
        # Cloth made by remeshing and other pieces without a usable layout get one here.
        if kind in ("knit", "denim", "linen", "fur_paw", "eye_white", "star") + CLOTH and base != "Body":
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0.002)
            bpy.ops.object.mode_set(mode="OBJECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    ob = obs[0]
    ob.name = ob.data.name = name
    me = ob.data
    me.materials.clear()
    mats = [bpy.data.materials.new(name + s) for s in ("Head", "Body")]
    for m in mats:
        m.use_nodes = True
        me.materials.append(m)
    # Head and everything on it: first atlas.
    lab = _islands(len(me.vertices), [list(p.vertices) for p in me.polygons])
    for p in me.polygons:
        p.material_index = 0 if ground - p.center.z / PX < neck_y else 1
    return ob, mats, parts


def layout(ob, face_scale=1.0):
    """Packs all pieces of each atlas, at their real size."""
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for i in (0, 1):
        bm = bmesh.from_edit_mesh(ob.data)
        for f in bm.faces:
            f.select = f.material_index == i
        # A cut between the atlases is a seam for the packer.
        bmesh.update_edit_mesh(ob.data)
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.average_islands_scale()
        bpy.ops.uv.pack_islands(margin=0.0025, rotate=True, scale=True, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    # Metres per texel in each atlas.
    me = ob.data
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers["UVMap"].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    out = []
    for i in (0, 1):
        real = flat = 0.0
        for p in me.polygons:
            if p.material_index == i:
                c = uv[p.loop_start : p.loop_start + p.loop_total]
                x, y = c[:, 0], c[:, 1]
                flat += abs(np.dot(x, np.roll(y, -1)) - np.dot(y, np.roll(x, -1))) / 2
                real += p.area
        out.append(math.sqrt(real / flat) / paint.SIZE)
        print(f"atlas {i}: {100 * flat:.0f}% used, {out[-1] * 1000:.2f} mm per texel")
    return out


def dress_up(mats, pictures, name):
    for m, pics in zip(mats, pictures):
        t = m.node_tree
        t.nodes.clear()
        o = t.nodes.new("ShaderNodeOutputMaterial")
        b = t.nodes.new("ShaderNodeBsdfPrincipled")
        t.links.new(b.outputs[0], o.inputs[0])
        col = t.nodes.new("ShaderNodeTexImage")
        col.image = pics["albedo"]
        t.links.new(col.outputs[0], b.inputs["Base Color"])
        orm = t.nodes.new("ShaderNodeTexImage")
        orm.image = pics["orm"]
        sep = t.nodes.new("ShaderNodeSeparateColor")
        t.links.new(orm.outputs[0], sep.inputs[0])
        t.links.new(sep.outputs[1], b.inputs["Roughness"])
        t.links.new(sep.outputs[2], b.inputs["Metallic"])
        nor = t.nodes.new("ShaderNodeTexImage")
        nor.image = pics["normal"]
        nm = t.nodes.new("ShaderNodeNormalMap")
        t.links.new(nor.outputs[0], nm.inputs["Color"])
        t.links.new(nm.outputs[0], b.inputs["Normal"])
        m.use_backface_culling = False


def look(folder, names, ground, size=1200):
    """Lit pictures: a warm sun, a cool sky."""
    from character_shots import shoot

    s = bpy.context.scene
    w = bpy.data.worlds.new("w")
    s.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.74, 0.95, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.2
    sun.color = (1.0, 0.93, 0.82)
    sun.angle = 0.05
    o = bpy.data.objects.new("sun", sun)
    o.rotation_euler = (math.radians(52), math.radians(8), math.radians(-38))
    s.collection.objects.link(o)
    shoot(folder, names, "BLENDER_EEVEE", size, ground)


def pick(ob, faces):
    """Only this object active, only these faces selected, in edit mode."""
    for o in bpy.context.selected_objects:
        o.select_set(False)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    ob.data.vertices.foreach_set("select", [False] * len(ob.data.vertices))
    ob.data.edges.foreach_set("select", [False] * len(ob.data.edges))
    ob.data.polygons.foreach_set("select", [bool(f) for f in faces])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_mode(type="FACE")


def split(ob, faces):
    """Cuts the faces off as an object of their own."""
    before = set(bpy.context.scene.objects)
    pick(ob, faces)
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    return next(o for o in bpy.context.scene.objects if o not in before)


def count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def part_of(ob):
    v = np.empty(len(ob.data.polygons) * 3)
    ob.data.attributes["part"].data.foreach_get("vector", v)
    return np.rint(v[::3] * 64).astype(int)


def thin(ob, parts, budget, rest):
    """A copy with few triangles: budget {part: triangles}, every other part keeps the share `rest`."""
    copy = ob.copy()
    copy.data = ob.data.copy()
    bpy.context.scene.collection.objects.link(copy)
    pieces = []
    for k, kind in enumerate(parts):
        ids = part_of(copy) == k + 1
        piece = copy if ids.all() else split(copy, ids)
        have = count(piece)
        share = min(1.0, budget[kind] / have if kind in budget else rest)
        bpy.context.view_layer.objects.active = piece
        m = piece.modifiers.new("Thin", "DECIMATE")
        m.ratio = share
        m.use_collapse_triangulate = True
        lids = np.linalg.norm(character_face.read(piece, "blink"), axis=1)
        if kind in ("skin", "fur") and lids.max() > 0:
            # The lids keep nearly all their points: they must lie close on the eyeball.
            g = piece.vertex_groups.new(name="lids")
            for v in np.where(lids <= 1e-6)[0]:
                g.add([int(v)], 1.0, "REPLACE")
            m.vertex_group, m.vertex_group_factor = "lids", 4.0
        bpy.ops.object.modifier_apply(modifier=m.name)
        if "lids" in piece.vertex_groups:
            kept = (np.linalg.norm(character_face.read(piece, "blink"), axis=1) > 1e-6).sum()
            print("thin: points in the lids", int((lids > 1e-6).sum()), "->", int(kept))
            piece.vertex_groups.remove(piece.vertex_groups["lids"])
        print(f"thin {kind}: {have} -> {count(piece)}")
        pieces.append(piece)
        if piece is copy:
            break
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in pieces:
        o.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    print("thin model", count(pieces[0]), "triangles")
    return pieces[0]


def face_apart(ob, parts):
    """The skin of the head, the eyes and the lashes, with the shape keys, apart from everything that never changes shape."""
    ids = part_of(ob)
    moving = [k + 1 for k, kind in enumerate(parts) if kind in ("skin", "fur", "lash", "iris", "pupil", "eye_white")]
    head = np.array([p.material_index == 0 for p in ob.data.polygons])
    face = split(ob, np.isin(ids, moving) & head)
    character_face.shape_keys(face)
    for o in (ob, face):
        for layer in ("own", "part", "hand", *character_face.KEYS):
            if layer in o.data.attributes:
                o.data.attributes.remove(o.data.attributes[layer])
    return [ob, face]


def run(name, b, draw, colours, neck_y, folder, steps, seam, budget, rest):
    """steps: 'paint' lit pictures; 'move' pictures of the movements; 'export' writes <name>.glb (what the
    game shows, once tools/slim_people.py has made it small)."""
    os.makedirs(folder, exist_ok=True)
    ob, mats, parts = merge(name, draw.ground, neck_y)
    print("triangles", count(ob))
    metres = layout(ob)
    light = thin(ob, parts, budget, rest)
    light.hide_render = True
    for o in (ob, light):
        paint.handed(o)
    full = paint.bake(ob, mats, ("pos", "nor", "own", "ids", "tan", "hand"))
    ob.hide_render, light.hide_render = True, False
    low = paint.bake(light, mats, ("nor", "tan", "hand"))
    pictures = []
    for i, maps in enumerate(full):
        tx = paint.Texels(maps)
        colours(tx, parts)
        inside = np.where(tx.id == parts.index("mouth") + 1)[0]
        character_face.paint_mouth(tx, inside, seam)
        label = f"{name.lower()}_{'head' if i == 0 else 'body'}"
        pics, relief = paint.finish(tx, label, folder, metres[i])
        if CLOSE:
            paint.save(f"{label.replace('_', '_close_')}_normal", paint.spread(relief, tx.mask) * 0.5 + 0.5, "Non-Color", folder)
        pics["normal"] = paint.carry_over(relief, maps, low[i], label, folder)
        pictures.append(pics)
    dress_up(mats, pictures, name)
    if "export" in steps and CLOSE:
        rigged = character_rig.rig(name, face_apart(ob, parts), b)
        character_rig.export(rigged, f"{folder}/{name.lower()}_close.glb", False)
        character_rig.clear(rigged)
    else:
        bpy.data.objects.remove(ob)
    pieces = face_apart(light, parts)
    rigged = character_rig.rig(name, pieces, b)
    if "export" in steps:
        character_rig.export(rigged, f"{folder}/{name.lower()}.glb", True)
    if "paint" in steps:
        for t in rigged.animation_data.nla_tracks:
            t.mute = t.name != "idle"
        look(folder, ["front", "side", "back", "three", "face", "face3", "hand", "feet"], draw.ground)
        faces(folder, pieces[1], draw.ground)
    if "move" in steps:
        film(rigged, folder, draw.ground)


def faces(folder, face, ground):
    """Eyes half shut and shut, mouth half and wide open."""
    import character_shots

    for shot, blink, talk in (("blink5", 0.5, 0), ("blink", 1, 0), ("talk5", 0, 0.5), ("talk", 0, 1)):
        keys = face.data.shape_keys.key_blocks
        keys["blink"].value, keys["talk"].value = blink, talk
        character_shots.shoot(folder, ["face3"], "BLENDER_EEVEE", 900, ground)
        os.replace(f"{folder}/face3.png", f"{folder}/{shot}.png")
        keys["blink"].value = keys["talk"].value = 0
    character_shots.shoot(folder, ["face3"], "BLENDER_EEVEE", 900, ground)


def film(rigged, folder, ground):
    """Frames of every movement, seen from the side or the front quarter."""
    import character_shots

    if not any(o.type == "LIGHT" for o in bpy.context.scene.objects):
        look(folder, [], ground)
    tracks = {t.name: t for t in rigged.animation_data.nla_tracks}
    character_shots.VIEWS |= {"back3": ((0.7, 1, 0.25), (0, 720, 0), 1600), "walk": ((-1, -0.35, 0.1), (0, 720, 0), 1600), "act": ((-0.55, -1, 0.15), (0, 620, 0), 1900)}
    for move, frames, view in (("walk", (0, 2, 4, 6, 8, 10, 12, 14), "walk"), ("idle", (30,), "act"), ("point", (15,), "act"), ("wave", (12, 20), "act"), ("celebrate", (6, 10), "act"), ("sit", (0,), "act")):
        if move not in tracks:
            continue
        for n, t in tracks.items():
            t.mute = n != move
        if move == "walk":
            character_rig.check_walk(rigged)
        for f in frames:
            bpy.context.scene.frame_set(f)
            character_shots.shoot(folder, [view], "BLENDER_EEVEE", 800, ground)
            os.replace(f"{folder}/{view}.png", f"{folder}/{move}{f}.png")
