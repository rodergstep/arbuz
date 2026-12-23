---
updated_at: "2026-11-26"
theme: "game/ui/theme/main_theme.tres"
components_dir: "game/ui/components/"
status: draft              # draft | confirmed-at-gate-1 | …
---

# Design system — Tygrytsa's Journey

> The toddler UI canon. Values marked *(start)* are starting points to confirm at the Gate 1
> playtest. Components may be added only with a written justification and the parent's OK.

## Principles

1. **No reading.** Every instruction is voiced; icons, motion and voice carry meaning. Text only on parent screens, plus one small line on the pause screen that tells parents how to open theirs.
2. **No fail states.** A wrong pick gets a gentle redirect and a hint; nothing is lost.
3. **Big and forgiving.** Large targets, generous spacing, hit areas larger than the art.
4. **Answer every touch.** Every tap or press produces sound and motion within ~100 ms *(start)*.
5. **Calm.** Soft sounds, slow motion, no flashing, no sudden loud stingers.
6. **Colour never alone.** Meaning-carrying colours always come with a shape or pattern.
7. **Same input, same result** across mouse, touch and gamepad.

## Art direction (summary)

Grounded storybook: a **realistic world** with friendly characters. Physically based materials
(scanned CC0 bark, soil, plaster, thatch, stone, cloth), natural light, dense vegetation, depth to
the horizon; characters with animated-film proportions and believable fur, skin and cloth. Warm,
calm, bright, original. The rules, order of work and quality gate live in the `game-look` skill
(`.claude/skills/game-look/SKILL.md`); assets in `game-assets`; screens in `game-ui`. Replaces the
flat toon look (2026-12-21, the parent: "much richer, realistic").

| Element | Technique | Cost rule |
|---|---|---|
| Materials | `ORMMaterial3D` / `StandardMaterial3D` with normal and ORM maps; imported materials are kept | 2K shared tiling sets, 1K for props |
| Ground | blended tiling sets by mask, blended road edges | one terrain shader |
| Vegetation | leaf-card trees, grass clumps, wind from world position | MultiMesh chunks, LOD, no grass shadows |
| Sky and light | HDRI or sky shader for background, ambient and reflections; one sun; SDFGI, SSAO, light fog | 16.6 ms frame on the M4 |
| Camera | low follow camera with the horizon in view | hero and goal never hidden |
| UI | crafted materials (paper, wood, cloth) through one Theme | blur once, not per control |

The painted toon shader (`game/art/painted.gdshader`) stays only for things not yet converted.

Time-of-day presets (*start*): golden morning `#F6D7A7` key / `#8FA3C9` shade; bright midday `#FFF3D6` / `#9DB4D6`; amber evening `#F2A65A` / `#7E7BB0`; soft blue night `#AFC3E8` / `#4B5A8C`.

## Tokens

### Colour

| Token | Hex *(start)* | Use | Paired shape/pattern when it carries meaning |
|---|---|---|---|
| `bg.sky` | `#CFE6F2` | backgrounds | — |
| `bg.paper` | `#FFF6E5` | card faces, panels | — |
| `ink` | `#3B3A36` | outlines, parent-screen text | — |
| `accent.sun` | `#F4B942` | highlights, stars | star shape |
| `accent.leaf` | `#6BAA75` | "yes / go" | circle + check |
| `accent.berry` | `#C8576B` | parent-only areas | lock shape |
| `accent.sky` | `#4F8FC7` | "this way" markers, path | arrow / chevron |
| `shade.cool` | `#7C86B8` | toon shadow tint | — |
| `focus.ring` | `#FFFFFF` + `#3B3A36` outline | gamepad focus | thick double ring |

Meaning never rests on telling `accent.leaf` from `accent.berry` (the red–green pair most affected by colour-vision deficiency): "yes / go" is always a circle + check and a rising chime; parent-only is always the lock shape. The colours chapter teaches colours on objects that also differ in shape.

### Typography (parent screens and decorative only)

| Token | Value *(start)* | Notes |
|---|---|---|
| `font.main` | Nunito (SIL OFL 1.1), Cyrillic + Latin | bundled under `assets/fonts/` with its licence file |
| `size.parent.body` | 28 px at 1280×720 | parent screens |
| `size.title` | 48 px | decorative titles |

### Size and spacing (at 1280×720 reference resolution)

| Token | Value *(start)* | Rule |
|---|---|---|
| `target.min` | 128 × 128 px | smallest thing the child taps |
| `target.hit_extra` | +24 px each side | hit area beyond the art |
| `gap.min` | 48 px | between two child targets |
| `edge.safe` | 64 px | no child target closer to the screen edge |
| `choices.max` | 3 *(start)* | choices on screen at once for a 3-year-old |

### Motion

| Token | Value *(start)* | Use |
|---|---|---|
| `motion.tap` | 120 ms squash + bounce | every tap |
| `motion.success` | 600 ms bounce + sparkle | correct pick |
| `motion.wrong` | 300 ms gentle wiggle | wrong pick, never red flash |
| `motion.transition` | 500 ms fade | scene/screen change |

## Audio rules

- Every instruction has a voice line id (from the word DB or the dialogue list); no silent instruction.
- **The voice comes first.** While somebody speaks all other sound together stays about 20 dB or more under the voice; while the microphone listens there is none. Levels live in `SoundMix`, never in a scene.
- Everything he does and sees answers with its own real sound (steps, doors, animals, water). On a card the thing is heard right after the sentence that says it ("The cow says moo.").
- Nothing startles: no sound is louder than the voice, no stingers, music has rests of 40 to 70 s. Wrong picks sound friendly, never like a failure.
- Only our own or CC0 sounds, each listed in `audio/CREDITS.md`. Several takes for anything heard often.
- Every tap: a soft tap sound. Correct: `sfx.success_soft` + the word spoken. Wrong: the tapped item says its own name, then the instruction repeats.
- Volume ceiling for SFX below voice; no sound louder than the voice track.
- Voice in the session language (Ukrainian narration, English target words in the England arc).

## Hint ladder

| Level | After *(start)* | What happens |
|---|---|---|
| 0 | — | instruction voiced on entry |
| 1 | ~15 s without progress (game spec) | Tygrytsa gives a voiced hint and points the way; the marker gets brighter |
| 2 | +10 s | the target glows softly |
| 3 | +10 s | `HintHand` points at the target |
| auto-help | +10 s | the game does it with him, with praise |

Choices (password doors, pick-the-picture): after 2 wrong picks the right card glows and the
door opens with praise (game spec). He never gets stuck.

Any input resets the ladder. Mashing (≥5 taps in 2 s on non-targets) *(start)* plays a calm
"let's look together" line and shows level 2.

## Input rules

| Input | Rule |
|---|---|
| Mouse / trackpad | click-to-go and hold-to-follow; no double-click, no drag-only actions |
| Touch | tap anywhere on the hit area; no multi-finger gestures |
| Gamepad | D-pad/stick moves focus between targets (big focus ring), A confirms; B never quits a scene |
| All | no long-press needed by the child; parent gate uses an input a 3-year-old is unlikely to do |

## Components

<!-- status: built (scene exists) | planned (approved, not built) — a row without approval is not allowed. -->

| Component | Purpose | States | Heard | Scene | Status |
|---|---|---|---|---|---|
| `BigButton` | the child's primary action: a picture of a real thing; lifts on hover/focus, squashes on tap | idle, focus, pressed, disabled-hidden | tap sound + optional voice | `game/ui/components/big_button.gd` | built (album book) |
| `PictureCard` | a choice (word, object) | idle, focus, pressed, success, wrong | its word on tap | `game/ui/components/picture_card.tscn` | planned |
| `ChoiceRow` | lays out 2–3 cards with safe spacing | 2/3 items | — | `game/ui/components/choice_row.tscn` | planned |
| `HintHand` | hint level 3 pointer | hidden, pointing, tapping | — | `game/ui/components/hint_hand.tscn` | planned |
| `GoalMarker` | where to go: a sun of light on the ground (ring and petals; at night a soft warm glow) and a framed picture of the goal above it | calm, brighter (hint 1), brightest (hint 2) | — | `game/interaction/goal_marker.gd` | built |
| ground arrows | three arrowheads of light ahead of him, pointing to the goal; replace the yellow cone over Tygrytsa. Shape, not colour, gives the direction | shown, faded near the goal | — | `game/companion/companion.gd` | built |
| `DialogueBubble` | character speech (Dialogic) | showing, done | the line | via Dialogic theme | planned |
| `ProgressStars` | progress without numbers | 0..N filled | soft chime on fill | `game/ui/components/progress_stars.tscn` | planned |
| `ParentGate` | blocks parent-only areas | locked, challenge, open | none for the child | `game/ui/components/parent_gate.tscn` | planned |
| `SessionTimerOverlay` | soft end of session | hidden, winding-down, goodbye | goodbye line | `game/ui/components/session_timer_overlay.tscn` | planned |
| `ProgressView` | parent-only word progress (heard, said, door answers; to-practise first) | closed, open | none | `game/ui/progress_view.gd` | built |
| `TitleScreen` | the beginning: the town he plays in lives behind it, she waves, a wooden sign, one big play button; a click anywhere or the action key plays too. Nothing else runs (story, rest timer, weather, album, pause) | waiting, asks again after 16 s and 40 s with a livelier, glowing button, fades | the town's tune, "Let's play! Press the big button!" | `game/ui/title_screen.gd` | built |
| `Album` | his friends and treasures (rewards): a book button, a page of live 3D tiles, "?" until found; a tile says its word | closed, open | "Look! Your friends and your treasures!", the word on tap | `game/ui/album.gd` (+ `album_icon.gd`) | built |
| `JourneyMap` | how far he has come and what is next: a play mat with toy houses, a sewn road, his own car; a map button in the top left corner | places: ahead (bare wood), next (painted, the marker's light), finished (gold star); hints 1 to 3, then it drives on | where to go, a place's name on tap | `game/ui/journey_map.gd` (+ `map_place.gd`, `map_road.gd`, `map_car.gd`) | built |

## Screens

| Screen | Who | Notes |
|---|---|---|
| Title | child | `TitleScreen`: his town alive behind, Tygrytsa waves, one big Play button, voiced; the game's name and the parents' line are decoration |
| Profile pick | child (+ parent) | pictures, not names |
| World map | child | `JourneyMap`: places light up; opens after each chapter and from its button. All six toys are on it, but only one leads on, so it is one choice, not six |
| In-scene HUD | child | stars, hint hand; no text |
| Parent settings | parent | behind `ParentGate`; text allowed |

## Approvals log

| Date | Component | Requested by | Why nothing existing fit | Decision |
|---|---|---|---|---|
| 2026-12-23 | `JourneyMap` | roderg, in the project chat ("yep, let's do it" to a journey map where places light up) | the album shows things and friends, not a way; the screen table had `World map` planned | approved |
| 2026-12-23 | `TitleScreen` | roderg, after "what lacks to be a real game?" | the game started straight in the world; `BigButton` alone has no screen to stand on | approved by roderg ("yep, let's do it") |
| 2026-11-27 | `Album` | roadmap step 20 (rewards) | no existing component shows collected things; cards are single-word moments | built under roderg's standing approval ("don't ask me for approving"); confirmed by merging the PR |
| 2026-11-26 | `BigButton`, `PictureCard`, `ChoiceRow`, `HintHand`, `DialogueBubble`, `ProgressStars`, `ParentGate`, `SessionTimerOverlay` | `/design-system` setup | starter inventory; the canon was empty, and each maps to a feature the game spec names (title, password doors, hint ladder, Dialogic dialogue, parent lock, gentle session end) | approved as `planned` under roderg's standing approval for setup work |

## Proposed, waiting for the parent's yes

Not built. Each needs a row in the approvals log first.

| Component | What | Why nothing existing fits |
|---|---|---|
| `AlbumPages` | the book's pages turn: friends, treasures, words | one spread holds about 65 stars, and the stars get small (24 px) after about 50 words |

## Theme sync

<!-- pending token changes for game/ui/theme/main_theme.tres, implemented by an implement task -->

`game/ui/theme/main_theme.tres` is the project theme (`gui/theme/custom`): Nunito everywhere, and the type
variations `CardPanel`, `CardShadow`, `CardWord`, `CardWordUk`, `CardSentence`, `BigButton`. Converted so far:
the learning card, its microphone and the album button. The album, door cards, pause, parent and progress screens
have a crafted look (since 2026-12-22):
an open linen book with framed live pictures, sewn patches for what isn't found, countries in embroidery hoops and
gold stars; linen cards with a stitched "?"; a turned wooden play button; a wooden frame with paper and stitched
cloth buttons (`ParentButton`, `ParentPanel`, `ParentTitle`, `ParentHeading`, `ParentText`, `BookButton`). Pictures
and checks: `tools/capture_ui.gd` (`--check`).

**Material language** (from the learning card): oiled wood mouldings with brass pins, warm paper, red and black
cross-stitch, blue linen, gold. Light always comes from the upper left. The pieces are rendered in Blender, not
drawn: `tools/paint_ui_cloth.py`, then `tools/blender/render_ui.py` (the map: `render_map.py`), write `assets/ui/*.png` at 2x (the cloth buttons at 1x:
a nine-patch draws its corners pixel for pixel).
Behind a card, the album, pause and the parents' screens stands one blurred still of the world (`WorldStill`), and
the live world isn't drawn meanwhile.
