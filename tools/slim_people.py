"""Makes the characters' files small: takes the pictures out of each .glb and writes them once, beside it,
at the size the game needs; numbers in the .glb that need no 32 bits get 16. Run after build_boy.py,
build_tygrytsa.py or build_villager.py (needs Pillow and numpy):

    audio_gen/.venv-chatterbox/bin/python -I tools/slim_people.py <folder with the .glb> [...]

Writes assets/models/people/<person>.glb, <person>_<head|body>_<map>.jpg and, once, their import settings.
The game keeps them as small lossy pictures (11 MB for all eleven people): packed for the graphics card
they took 160 MB in the Mac build and were no faster.
"""

import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets/models/people"
HEROES = ("boy", "tygrytsa")
# Longest side of each picture: faces fill a card, the rest is never seen that large.
SIZES = {
    "hero": {"head_albedo": 2048, "head_normal": 2048, "body_albedo": 1024, "body_normal": 1024, "head_orm": 1024, "body_orm": 1024},
    "villager": {"head_albedo": 1024, "head_normal": 1024, "body_albedo": 1024, "body_normal": 1024, "head_orm": 512, "body_orm": 512},
}
QUALITY = {"albedo": 92, "normal": 93, "orm": 88}
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=1
compress/lossy_quality=0.88
compress/normal_map={normal}
mipmaps/generate=true
detect_3d/compress_to=0
"""


def read(path):
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    return json.loads(data[20 : 20 + size]), data[28 + size :]


def write(path, tree, blob):
    text = json.dumps(tree, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    whole = 12 + 8 + len(text) + 8 + len(blob)
    path.write_bytes(
        struct.pack("<4sII", b"glTF", 2, whole) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob
    )


def picture(raw, name):
    """Saves one picture as <person>_<part>_<map>.jpg and returns the file's name."""
    image = Image.open(io.BytesIO(raw)).convert("RGB")
    side = SIZES["hero" if name.startswith(HEROES) else "villager"]["_".join(name.split("_")[-2:])]
    what = name.split("_")[-1]
    if image.width > side:
        image = image.resize((side, side), Image.LANCZOS)
        if what == "normal":  # averaged directions got shorter
            n = np.asarray(image, np.float32) / 127.5 - 1
            n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-4)
            image = Image.fromarray(np.uint8(np.clip(n * 127.5 + 127.5, 0, 255).round()))
    file = f"{name}.jpg"
    # No colour profile (Godot cannot read one); full colour detail, since red and green are directions.
    image.save(OUT / file, quality=QUALITY[what], subsampling=2 if what == "orm" else 0, optimize=True)
    settings = OUT / f"{file}.import"
    if not settings.exists() or "compress/mode=1" not in settings.read_text():
        settings.write_text(IMPORT.format(normal=1 if what == "normal" else 0))
    return file


def slim(path):
    tree, blob = read(path)
    views = tree["bufferViews"]
    raw = lambda i: blob[views[i].get("byteOffset", 0) :][: views[i]["byteLength"]]
    for image in tree["images"]:
        if "bufferView" in image:
            file = picture(raw(image.pop("bufferView")), image["name"])
            image.pop("mimeType")
            image["uri"] = file
    # Weights and picture coordinates lie between 0 and 1.
    small = {a for m in tree["meshes"] for p in m["primitives"] for k, a in p["attributes"].items() if k.startswith(("WEIGHTS", "TEXCOORD"))}
    new, chunks = {}, []
    for a in small:
        accessor = tree["accessors"][a]
        values = np.frombuffer(raw(accessor["bufferView"]), np.float32)
        width = 4 if accessor["type"] == "VEC4" else 2
        if accessor["componentType"] != 5126 or values.min() < 0 or values.max() > 1:
            continue
        accessor.update(componentType=5123, normalized=True)
        accessor.pop("min", None), accessor.pop("max", None)
        fixed = np.round(values.reshape(-1, width) * 65535).astype(np.int64)
        if width == 4:  # the weights of a point add up to one
            fixed[np.arange(len(fixed)), fixed.argmax(1)] += 65535 - fixed.sum(1)
        new[accessor["bufferView"]] = fixed.astype(np.uint16).tobytes()
    used = {a["bufferView"] for a in tree["accessors"] if "bufferView" in a}
    for a in tree["accessors"]:
        if "sparse" in a:
            used |= {a["sparse"]["indices"]["bufferView"], a["sparse"]["values"]["bufferView"]}
    order, at, moved = sorted(used), 0, {}
    for i in order:
        piece = new.get(i, raw(i))
        views[i].update(byteOffset=at, byteLength=len(piece))
        piece += b"\0" * (-len(piece) % 4)
        moved[i] = len(moved)
        chunks.append(piece)
        at += len(piece)
    tree["bufferViews"] = [views[i] for i in order]
    for a in tree["accessors"]:
        for holder in [a] + ([a["sparse"]["indices"], a["sparse"]["values"]] if "sparse" in a else []):
            if "bufferView" in holder:
                holder["bufferView"] = moved[holder["bufferView"]]
    tree["buffers"] = [{"byteLength": at}]
    write(OUT / path.name, tree, b"".join(chunks))
    print(path.name, f"{path.stat().st_size / 1e6:.1f} MB -> {(OUT / path.name).stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    for folder in sys.argv[1:]:
        for glb in sorted(Path(folder).glob("*.glb")):
            if not glb.stem.endswith("_close"):
                slim(glb)
