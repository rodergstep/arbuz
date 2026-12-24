"""The toy maker's push-along duck, made from the drawings of the real toy ("Push-along duck", a 3D Builds
design in millimetres, front -Y, up Z). tools/blender/push_duck/ holds its parts as exported there, thinned
out. This puts them together at the game's size and gives them the game's surfaces.

    blender --background --factory-startup --python tools/blender/build_push_duck.py
    ... -- --thin <folder with the exported STLs>   (after the drawings have changed)

push_duck: body, beak, eyes and axles, on z = 0. push_duck_wing: the right wing, its hinge (along Y) at the
origin. push_duck_wheel and push_duck_front: the right wheels, their axle (along X) at the origin, the inside
of the wheel at x = 0; the cam of the rear one points down. The left ones are mirrored in the game
(game/interaction/push_duck.gd knows SIZE and where they sit)."""
import math
import os
import sys

import bpy  # first: outside Blender's own Python it brings the others
import bmesh
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
PARTS = os.path.join(HERE, "push_duck")
OUT = os.path.join(HERE, "..", "..", "assets", "models", "village")
## The real toy is 15 cm high, this one is big enough to be seen beside him.
SIZE = 6.0 / 1000.0
AXLES = ((0, -40, 26), (0, 40, 26))
## From the axle's end to the inside of the wheel (mm).
WHEEL_OUT = 57
## Triangles kept of each part.
KEEP = {"duck": 7000, "beak": 900, "eyes": 700, "wing": 2600, "rear_wheel": 1700, "front_wheel": 1500, "axle": 176}
FILES = {"wing": "right_wing", "rear_wheel": "rear_wheels", "front_wheel": "front_wheels", "axle": "front_axle"}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def load(path):
    bpy.ops.wm.stl_import(filepath=path)
    thing = bpy.context.selected_objects[0]
    bpy.context.view_layer.objects.active = thing
    mesh = bmesh.new()
    mesh.from_mesh(thing.data)
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=0.01)
    mesh.to_mesh(thing.data)
    mesh.free()
    return thing


def thin(folder):
    """The exported parts are far finer than a game needs."""
    os.makedirs(PARTS, exist_ok=True)
    for name, keep in KEEP.items():
        reset()
        thing = load(os.path.join(folder, FILES.get(name, name) + ".stl"))
        fewer = thing.modifiers.new("fewer", "DECIMATE")
        fewer.ratio = min(1.0, keep / len(thing.data.polygons))
        bpy.ops.wm.stl_export(filepath=os.path.join(PARTS, name + ".stl"), apply_modifiers=True)


def part(name, surface, place=Matrix.Identity(4)):
    thing = load(os.path.join(PARTS, name + ".stl"))
    thing.data.transform(Matrix.Scale(SIZE, 4) @ place)
    material = bpy.data.materials.get(surface) or bpy.data.materials.new(surface)
    thing.data.materials.clear()
    thing.data.materials.append(material)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
    # The game's surfaces want a UV map; these have no pattern.
    thing.data.uv_layers.new(name="UVMap")
    return thing


def write(name):
    bpy.ops.object.select_all(action="SELECT")
    if len(bpy.data.objects) > 1:
        bpy.ops.object.join()
    thing = bpy.context.view_layer.objects.active
    thing.name = thing.data.name = name
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True, export_apply=True)
    print("BUILT %s tris=%d size=%s" % (name, len(thing.data.polygons), [round(s, 3) for s in thing.dimensions]))


def build():
    reset()
    part("duck", "duck_yellow")
    part("beak", "enamel_orange")
    part("eyes", "eye")
    for at in AXLES:
        part("axle", "varnish", Matrix.Translation(at))
    write("push_duck")
    reset()
    part("wing", "gloss_cream")
    write("push_duck_wing")
    # The drawing's wheel lies on its outer face: that face goes to the right, the cam's far side down.
    turned = Matrix.Translation((69 - WHEEL_OUT, 0, 0)) @ Matrix(((0, 0, -1, 0), (1, 0, 0, 0), (0, -1, 0, 0), (0, 0, 0, 1)))
    for name, file in (("push_duck_wheel", "rear_wheel"), ("push_duck_front", "front_wheel")):
        reset()
        part(file, "enamel_orange", turned)
        write(name)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--thin" in args:
        thin(args[args.index("--thin") + 1])
    build()
