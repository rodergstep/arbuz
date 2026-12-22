---
name: game-assets
model: inherit
effort: high
description: >
  Use to find, licence-check, prepare and import the models, materials and skies the game uses:
  free CC0 packs and scans first, Blender for what is unique. Triggers on "find models", "better
  textures", "PBR materials", "replace the primitive models", "import this glb", "/game-assets",
  "знайди моделі", "текстури", "заміни моделі". Not for scene lighting or camera (game-look) or
  interface art (game-ui).
---

# Skill: game-assets

Good games are assembled from good assets. Code-built primitives were tried for four rounds and
are no longer the default.

## Choose the source

1. **Scanned or authored CC0** for everything ordinary: ground, bark, plaster, stone, thatch,
   rocks, plants, furniture, tools, skies. Poly Haven (textures, models, HDRIs) and ambientCG
   first; then other packs that really are CC0.
2. **A good CC0 base, changed in Blender** for buildings and vehicles: own proportions, own trim,
   scanned materials.
3. **Own work in Blender** for what makes the game itself: Tygrytsa, the boy, the *hata*, story
   props. Start from a sculpted or subdivided organic base with proper topology and UVs. Never
   ship joined spheres and boxes.
4. **Paid assets or generators:** the parent's decision. Give name, price, licence and what it
   would replace; don't buy, sign up or use a key.

## Licence rule

CC0 only without asking. Read the licence on the asset's own page. CC-BY needs the parent's OK
and a credit line. Never: "free for personal use", ripped game assets, fan art, copied
characters, or anything without a stated licence. Record every asset in
`assets/models/CREDITS.md` (name, author, source URL, licence, date) in the same commit.

Start from the [`shortlist`](references/shortlist.md). `python3 tools/fetch_cc0.py search textures bark` lists Poly Haven assets;
`python3 tools/fetch_cc0.py get textures <id> --res 2k` downloads one with checksums. Downloads
are untrusted files: keep them in their own folder under `build/downloads/` and never run anything from it.

## Fit before import

Choose as a **set**, not one by one. Put candidates side by side in one lit test scene beside a
1.0 m tall boy, at play-camera distance. Reject for: another style, wrong scale, baked-in light,
visible seams, scary look.

| Kind | Triangles (LOD0) | Texture |
|---|---|---|
| Tygrytsa, boy | 15–40k | 2K set |
| Townspeople, animals | 8–20k | 1–2K |
| House | 10–40k | shared tiling 2K + trim |
| Tree | 5–20k, with LODs | 2K atlas |
| Prop | 0.5–5k | 1K or shared |
| Ground set | — | 2K tiling |

## Prepare in Blender

Building something new: [`references/building-models.md`](references/building-models.md), gate by gate.
Preparation details: [`references/blender-prep.md`](references/blender-prep.md). In short: metres, applied
scale, origin at ground contact, clean normals, UVs, maps in the right colour space, LODs, glTF
export, then reopen the export and look.

Animated characters keep the joint names the game drives: `ArmL ArmR LegL LegR Tail Head`.
A new rig is fine only if the code that animates it changes in the same commit.

## Import in Godot

- Copy to `assets/models/<name>.glb` or `assets/materials/<name>/` (Git LFS already covers
  `glb png jpg`; add `exr hdr` to `.gitattributes` first if a sky needs it).
- Keep the material: `RealMaterials` binds the scanned sets by material name.
- VRAM compression on, mipmaps on, normal maps flagged as normal maps. Poly Haven: use the `nor_gl` map
  (Godot reads +Y normals) and `arm` as ORM.
- Collision: simple shapes through `Blocks.hidden_solid`, never the render mesh.
- Size check: the app stays reasonable; prefer 2K JPG over 4K PNG.

## Check

Smoke check, a turntable capture and one in-game capture from the play camera. The asset passes
when it still looks right **there**. Then go back to [`game-look`](../game-look/SKILL.md).
Sources: [`../_shared/third-party.md`](../_shared/third-party.md).
