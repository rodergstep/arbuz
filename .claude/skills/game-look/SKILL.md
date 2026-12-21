---
name: game-look
model: inherit
effort: high
description: >
  Use to design, build or judge how the 3D world looks in Godot: art direction, camera framing,
  light, sky, fog, materials, water, ground, vegetation density, and before/after proof. Triggers
  on "graphics", "make it realistic", "looks ugly", "looks like plastic", "too dark", "richer
  world", "lighting", "/game-look", "графіка", "зроби реалістично", "виглядає негарно". Models and
  textures come from game-assets; screens, cards and HUD from game-ui.
---

# Skill: game-look

Bring the world to the level of a commercial 3D game. The bar is a frame a stranger would
believe came from a shop-bought game, seen **from the camera the child plays with**.

## Art direction: grounded storybook

- **World: realistic.** Scanned or physically based materials (bark, soil, thatch, plaster,
  stone, cloth), natural light, true-to-life scale and wear, dense vegetation, depth to the horizon.
- **Characters: believable, still friendly.** Animated-film proportions with real fur, skin,
  hair and cloth response. Never uncanny, never frightening. Tygrytsa and the boy stay recognisable.
- **Mood:** warm, calm, bright enough for a three-year-old. Original designs only.
- One style per frame. A flat-colour prop beside a scanned wall makes both look wrong: convert
  or remove the old one in every view you call finished.

## Why the earlier rounds stalled (don't repeat)

1. `game/art/painted.gdshader` sets `ROUGHNESS = 1.0`, `SPECULAR = 0.0` and a banded `light()`.
   No light setup can make that realistic: it has no highlights, no relief, no material identity.
2. `ModelPainter` replaces imported materials with that shader, so a good model loses its normal
   and roughness maps on load.
3. The steep camera shows mostly ground. Sky, haze, layers and silhouettes are off screen.
4. Shapes were built from primitives by script. More detail on a primitive is still a primitive.
5. Post effects were stacked on top of weak materials.

So work in this order, and don't polish a later step while an earlier one is wrong:
**camera → materials → models → light → density → effects.**

## Protocol

1. **Look first.** Capture the play camera (step 6) and name the three worst things in the frame.
   Read [`references/godot-look.md`](references/godot-look.md) before touching the environment.
2. **One hero corner.** Finish one 15 × 15 m view (house, tree, path, both characters) to final
   quality before spreading anything. If the corner doesn't pass the gate, the map won't.
3. **Camera.** Horizon in the top quarter of the frame, characters about 1/5–1/4 of its height,
   something near, something mid, something far. Check click-to-go, hold-to-follow, driving,
   and that nothing hides the hero.
4. **Materials and models** through [`game-assets`](../game-assets/SKILL.md).
5. **Light, then density, then effects** per the reference. Change one thing, capture, keep or revert.
6. **Capture** with `tools/capture_look.gd` (same spot, camera, time of day), always with
   `--audio-driver Dummy` and a dev save dir. On macOS a fatal
   Godot error can hang instead of exiting, so give each run a time limit. **Open the image and look at it.**
7. **Gate.** Score the capture below. Anything under 2 goes back; report scores honestly, with
   the picture. Never claim a multiplier ("3x better").

## Gate (0 = no, 1 = partly, 2 = yes), play camera only

| Check | Yes means |
|---|---|
| Materials | wood, soil, cloth and plaster are tellable apart with colour removed |
| Silhouettes | no visible primitive, floating part, open seam or razor-straight natural edge |
| Light | one clear sun direction, contact shadows, coloured bounce, no crushed or blown areas |
| Depth | near, middle and far layers; haze; sky visible |
| Ground | no visible tiling, no flat slab; edges blend (road to grass, wall to soil) |
| Focus | the hero and the next goal are found in one second, also in greyscale |
| Unity | nothing looks imported from another game |
| Speed | 60 fps on the M4 at the play resolution, driving included |

## Child rules that beat beauty

Clickable things stay findable: brighter value, clear shape, soft highlight; never colour alone.
No flashing, strong shake or fast camera moves. Night is never truly dark. Fog never hides a goal.

## Finish

Smoke check, `gdlint`, one commit per step, before/after images from the **same** camera. Update
`docs/design-system.md` §Art direction and `docs/architecture-map.md` §Performance budget when a
rule changes. Sources: [`../_shared/third-party.md`](../_shared/third-party.md).
