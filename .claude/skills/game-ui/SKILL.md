---
name: game-ui
model: inherit
effort: high
description: >
  Use to design, restyle or check everything on screen that isn't the world: learning card, HUD
  buttons, album, door cards, pause, goal markers, title and parent screens, with their motion
  and sound feedback. Triggers on "UI", "UX", "buttons look ugly", "make the menu nicer",
  "game feel", "juice", "/game-ui", "інтерфейс", "зроби красиві кнопки". A new component still
  needs the parent's approval through design-system; world visuals belong to game-look.
---

# Skill: game-ui

A picture-book interface that belongs to the world: carved wood, paper, stitched cloth, warm
metal. Flat rounded boxes, `draw_circle` icons and default labels are placeholders.

## Rules that never bend

No reading needed. Child targets ≥128 px at 1280×720, 48 px apart, 64 px from the edge, at most
three choices. Everything answers within 100 ms with motion **and** sound. Mouse, arrows and one
gamepad button all work. No fail look, no flashing. Colour always comes with a shape. Learning
cards aren't skippable by the child. Text inside a card never jumps or changes size (playtest bug).
Tokens: `docs/design-system.md`.

## Protocol

1. **Capture every screen** in its real states (idle, focus, pressed, listening, success, wrong)
   over the real game. List what looks like a placeholder.
2. **One visual language first.** Decide material, corner shape, border, shadow, icon style, font
   and light direction on the learning card, the screen he sees most. Get that right, then spread it.
3. **Put it in the Theme.** `game/ui/theme/main_theme.tres`, set in `gui/theme/custom`: textured
   `StyleBoxTexture` nine-patches, bundled OFL font with Latin and Cyrillic, colours and sizes from
   `UiTokens`. No new per-node `add_theme_*_override`; remove old ones as screens are converted.
4. **Icons are pictures.** Rendered from the game's own 3D models or painted, one light direction,
   one outline weight, 256 px source, readable at 64 px and in greyscale.
5. **Build, add feedback, check** (below).

## Screen by screen

| Screen | Aim |
|---|---|
| Learning card | the live picture is the hero (60% of the card) in a crafted frame; word large; world softly blurred and dimmed behind |
| HUD | only the album and what the current goal needs; corners; fades back while he walks |
| Goal marker | a soft ground light and a floating picture of the goal, not a yellow disc |
| Door cards | real cards with thickness that lift on hover and flip; glow after two wrong picks |
| Album | a real book: pages, tabs, stickers with peel and shine; "?" silhouettes |
| Mic bubble | friendly microphone that visibly fills with his voice |
| Pause, title | the living world behind, one big play button |
| Parent screen | quiet, readable text (≥18 px at 1080p, contrast ≥4.5:1), behind the ParentGate |

## Feedback tiers

| Tier | Motion | Extra | For |
|---|---|---|---|
| small | 120 ms squash to 0.94, back with overshoot | tap sound | any tap, hover |
| medium | 350 ms pop, 6–12 particles | chime | right card, item found |
| large | 600–900 ms, 20–40 particles, soft light sweep | voice praise | chapter step, treasure |
| wrong | 300 ms gentle wiggle | item says its name | wrong pick |

Ease out to settle, `TRANS_BACK` for pops, ease in only for wind-up. Kill the running tween
before starting another and always end on the rest value. No hit-stop; camera shake at most a nudge.

## Godot notes

- Containers place children; to move one inside a container use `offset_transform_*` (4.7) instead of `position`.
- `set_anchors_and_offsets_preset`, not anchors alone.
- Decorative full-screen controls: `MOUSE_FILTER_IGNORE`, or they swallow his clicks.
- Every screen focuses one control on open and returns focus on close; block focus behind a modal
  with `focus_behavior_recursive`.
- UI drawn over a dimmed world: blur a downscaled screen texture once, not every frame if avoidable.
- UI updates from signals, not `_process`. Set the initial value once on connect.
- Overlays that work while paused need `PROCESS_MODE_ALWAYS`.

## Check

Capture at 1280×720, 1920×1080 and 2560×1080: nothing clipped, no overlap. Walk every screen with
arrows and Space only. Squint test: the one thing to press is obvious. Put the UI over the
brightest and the busiest world view. Compare before and after, same state. Update the component
table in `docs/design-system.md`. Sources: [`../_shared/third-party.md`](../_shared/third-party.md).
