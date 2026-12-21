"""Reads MakeHuman's CC0 base mesh, shape targets and skin weights as plain data (from a checkout of
github.com/makehumancommunity/mpfb2 in build/downloads/mpfb2; none of its code is used or shipped).
Z up, metres, facing -Y."""
import gzip
import json
import os

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA = os.path.join(ROOT, "build/downloads/mpfb2/src/mpfb/data")


def expand(spans):
    return np.concatenate([np.arange(a, b + 1) for a, b in spans]) if spans else np.zeros(0, int)


class HumanBase:
    def __init__(self, targets):
        """targets: {name under data/targets without .target.gz: amount}"""
        verts, uvs, faces, face_uvs, group = [], [], [], [], ""
        for line in open(os.path.join(DATA, "3dobjs/base.obj")):
            part = line.split()
            if not part:
                continue
            if part[0] == "v":
                verts.append([float(v) for v in part[1:4]])
            elif part[0] == "vt":
                uvs.append([float(v) for v in part[1:3]])
            elif part[0] == "g":
                group = part[1]
            elif part[0] == "f" and group == "body":
                corner = [c.split("/") for c in part[1:]]
                faces.append([int(c[0]) - 1 for c in corner])
                face_uvs.append([int(c[1]) - 1 for c in corner])
        raw = np.array(verts)
        for name, amount in targets.items():
            with gzip.open(os.path.join(DATA, "targets", name + ".target.gz"), "rt") as f:
                for line in f:
                    if line.strip() and line[0] != "#":
                        i, x, y, z = line.split()
                        raw[int(i)] += amount * np.array([float(x), float(y), float(z)])
        raw *= 0.1
        self.verts = np.stack([raw[:, 0], -raw[:, 2], raw[:, 1]], 1)
        self.verts[:, 2] -= self.verts[:13380, 2].min()
        self.faces, self.uvs, self.face_uvs = faces, np.array(uvs), face_uvs
        meta = json.load(open(os.path.join(DATA, "mesh_metadata/basemesh_vertex_groups.json")))
        self.groups = {k: expand(v) for k, v in meta.items()}
        self.joints = {k[6:]: self.verts[v].mean(0) for k, v in self.groups.items() if k.startswith("joint-")}
        rows = json.load(open(os.path.join(DATA, "rigs/standard/weights.game_engine.json")))["weights"]
        self.weights = {}
        for bone, pairs in rows.items():
            w = np.zeros(len(raw))
            for i, amount in pairs:
                w[i] = amount
            self.weights[bone] = w[:13380]
        self.bones = json.load(open(os.path.join(DATA, "rigs/standard/rig.game_engine.json")))
        self.bones = self.bones.get("bones", self.bones)

    def bone_ends(self, bone):
        out = []
        for end in ("head", "tail"):
            spot = self.bones[bone][end]
            if spot.get("strategy") == "CUBE":
                out.append(self.joints[spot["cube_name"][6:]])
            elif spot.get("strategy") == "VERTEX":
                out.append(self.verts[spot["vertex_index"]])
            else:
                out.append(self.verts[spot["vertex_indices"]].mean(0))
        return out


CHILD = {
    "macrodetails/caucasian-male-child": 1.0,
    "macrodetails/universal-male-child-averagemuscle-averageweight": 1.0,
}
