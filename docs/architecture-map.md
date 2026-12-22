---
status: current
mode: greenfield-bootstrap   # current (scan of what exists) | greenfield-bootstrap (the decided foundation)
updated_at: "2026-11-26"
reflects_commit: "331cadc"
# machine-readable keys — filled by survey from evidence; "" = unknown, NEVER guessed.
# implement's command detection reads test_cmd / lint_cmd / vet_cmd / export_cmd right after the settings override.
godot_version: "4.7.2.stable"
renderer: "gl_compatibility"
test_cmd: "/Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json"
lint_cmd: "gdlint game tests tools && gdformat -l 110 --check game tests tools"
vet_cmd: "/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import --quit"
export_cmd: "/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --export-release \"macOS\" build/macos/arbuz.zip"
save_format_version: "2"
---

# Architecture map — Tygrytsa's Journey

> What the game **is** right now, tied to `reflects_commit`. Read by `specify`, `design`,
> `contracts`, `tasks`, `implement` and `review` instead of re-scanning. Refresh with `/survey`
> when the repo has moved past `reflects_commit`.
>
> **Mode: greenfield-bootstrap.** The repo has no Godot project yet. Everything below is the
> **decided foundation** (the target the skeleton and later features build to), not a scan.
> Few-shots are marked *(target)* until real code replaces them. Sources: `docs/development-plan.md`
> (Phase 0, Architecture, Project structure), `docs/game-spec.md`, `CLAUDE.md`, and the
> foundation ADRs 0001–0004 in `docs/adr/`.

## Stack

```mermaid
flowchart TB
    subgraph Game["Godot 4.7.2 · typed GDScript · Compatibility renderer"]
        World["game/world/ · game/player/ · game/companion/ — scenes"] --> Core["game/core/ — autoloads"]
        Interaction["game/interaction/ — clickable, doors, picks"] --> Core
        UI["game/ui/ — Control scenes + Theme"] --> Core
        Core --> Content["content/ — words.csv, chapter data, Dialogic timelines"]
        Core --> Saves[("user://saves/profile.json")]
        Core --> Logs[("user://logs/*.jsonl")]
    end
    Addons["addons/ — GUT · Dialogic 2 · Phantom Camera · Beehave"] -.-> Game
    AudioGen["audio_gen/ — Piper + Chatterbox voice script"] -.->|generates| Voice["audio/voice/*.ogg"]
    Blender["tools/ — Blender + build scripts"] -.->|generates| Assets["assets/ — glb, textures, music, sfx"]
    Voice --> Game
    Assets --> Game
```

| Piece | Version | Where | Notes |
|---|---|---|---|
| Godot | 4.7.2.stable (standard, not .NET) | `/Applications/Godot.app` · `project.godot` | stay on 4.7.x; upgrade only between phases (development plan, risks) |
| Renderer | Forward+ (Metal / Vulkan), from the `graphics-upgrade` branch | `project.godot` | Apple Silicon and Windows only (ADR-0005) |
| GUT | 9.7.1 | `addons/gut/` | the 9.7 line is the one built for Godot 4.7's stricter return types |
| Dialogic | 2.0-alpha-20 | `addons/dialogic/` | dialogue timelines; alpha, pinned; don't upgrade mid-phase (its saves break across alphas) |
| Phantom Camera | 0.12 | `addons/phantom_camera/` | follow camera, walk ↔ drive blend |
| Beehave | 2.9.3 | `addons/beehave/` | behaviour trees for Tygrytsa and NPCs |
| gdtoolkit | 4.x | `pip3 --user` | `gdlint`, `gdformat` |
| Git LFS | 3.8 | `.gitattributes` | `glb png jpg ogg wav blend ttf otf` |
| Python (voice tool) | 3.11 (`audio_gen/.venv-chatterbox`) | `audio_gen/` | Piper (Ukrainian), Chatterbox TTS (English, voices cloned from `audio_gen/voices_ref/`) |
| Blender, OBS | installed | — | modeling scripts; playtest recordings (never in git) |

## Autoloads (core systems)

Registered in `project.godot` in this order. Rows marked *(planned)* arrive in the phase named;
their contracts are written by `/contracts` when they do.

| Autoload | Script | Responsibility | Public signals | Contract |
|---|---|---|---|---|
| EventLog | `game/core/event_log.gd` | append timestamped JSON lines for playtests (Phase 0 stub, Phase 1 full) | `event_logged(kind: StringName)` | `docs/contracts/autoloads.md#eventlog` |
| GameState | `game/core/game_state.gd` | example autoload of the skeleton; later the in-memory session state | `state_changed(key: StringName)` | `docs/contracts/autoloads.md#gamestate` |
| WordDB | `game/core/word_db.gd` | loads `content/words/words.csv` (`get_word(id)`) | — | `docs/contracts/word-db.md` |
| Speech | `game/core/speech.gd` | everything the game says (its own audio bus `Voice`; `mouth_open(speaker)` is how loud it is now, 0..1): `line(key, word)` from `content/voice/lines.csv`, plays generated `audio/voice/<lang>/<hash>.ogg`, OS text-to-speech fallback; Ukrainian only the first time (`say_first`) | `queue_finished` | `docs/contracts/voice-lines.md` |
| Sfx | `game/core/sfx.gd` | Phase 1 placeholder sound effects synthesized in code (`play(kind)`) | — | — |
| PhantomCameraManager | `addons/phantom_camera/…/phantom_camera_manager.gd` | required by Phantom Camera | — | addon |
| VoiceListener | `game/core/voice_listener.gd` | microphone loudness only, during `listen(seconds)` (once he starts, waits until he has finished the word: 0.9 s quiet, at most 4 s more); nothing recorded | `level_changed(level: float)` | — |
| Settings *(planned, Ph 2)* | `game/core/settings.gd` | volume, session length, language, parent options | `setting_changed(key: StringName)` | — |
| SaveSystem | `game/core/save_system.gd` | versioned JSON per profile; Phase 1 keeps first meetings (`has_encountered`, `mark_encountered`), Phase 2 adds progress | `saved()`, `loaded(profile_id: String)` | `docs/contracts/save-format.md` |
| AudioManager *(planned; music ducking)* | `game/core/audio_manager.gd` | voice by line id, music ducking, no overlap | `line_finished(line_id: StringName)` | — |
| InputRouter *(planned, Ph 1)* | `game/core/input_router.gd` | one place mapping mouse / keys / pad / touch to game intents | `intent(kind: StringName)` | — |
| InteractionSystem *(planned, Ph 1–2)* | `game/core/interaction_system.gd` | every click and card pick is judged here, then sent to the tracker | `pick_resolved(word_id: StringName, correct: bool)` | — |
| LearningTracker | `game/core/learning_tracker.gd` | per-word stats in the save, box-based repetition (`record_heard`, `record_answer`, `most_needed`) | `stats_changed(word_id: StringName)` | `docs/contracts/save-format.md` |
| QuestRunner *(node, not autoload)* | `game/core/quest_runner.gd` | runs a `ChapterData` in a scene (steps as data) | `step_started`, `chapter_finished` | `docs/contracts/content-resources.md` |

## Module inventory (folders)

The layout follows the development plan's "Project structure and data" exactly, plus `tests/`
mirroring `game/`. This replaces the workflow template's generic `autoload/ scenes/ ui/` layout.

| Folder | What lives there | Rules |
|---|---|---|
| `game/core/` | autoloads | no scene references; talk through signals and public methods |
| `game/player/` | hero, car, camera rigs | report to systems; never write saves |
| `game/companion/` | Tygrytsa: walks beside him, rides in his car, hints | hints follow the ladder in `docs/design-system.md` |
| `game/interaction/` | clickable, password door, pick-picture, find-object | scenes report picks to InteractionSystem; they don't judge |
| `game/ui/` | Control scenes, `game/ui/theme/*.tres`, `game/ui/components/` | only design-system components; tokens from the Theme |
| `game/world/<place>/` | `ukraine_village/`, `england_town/` scenes | one folder per place |
| `game/dev/` | developer-only scenes (gamepad check) | excluded from release exports |
| `content/` | `words/words.csv`, `chapters/`, `dialogue/` | content only; no logic beyond validation |
| `assets/` | models (glb), textures, music, sfx | Git LFS |
| `audio_gen/` | voice generation script + line lists | not shipped; Python |
| `audio/voice/` | generated `.ogg` voice | Git LFS; reproducible from `audio_gen/` |
| `tests/` | GUT tests mirroring `game/` (`tests/core/test_game_state.gd`), `tests/fixtures/` | one test file per script under test |
| `tools/` | export and build scripts, Blender scripts | not shipped |
| `addons/` | the four pinned addons | vendored, never edited; excluded from lint |
| `docs/` | specs, SADs, ADRs, contracts, playtests | English |

## Conventions (the rules a new feature must match)

Greenfield: no code to cite yet. Each rule names the file that will be its first example once
`/scaffold` runs; `/survey` re-run after Phase 0 replaces these with real `file:line` anchors.

- **Typed GDScript everywhere:** `var speed: float = 4.0`, typed parameters and returns, typed arrays (`Array[StringName]`). No untyped `var`. *(first: `game/core/game_state.gd`)*
- **Naming:** `snake_case` files, functions, variables; `PascalCase` `class_name` and nodes; signals in past tense (`word_answered`); constants `UPPER_SNAKE`; ids are `StringName` (`&"apple"`). *(first: `game/core/game_state.gd`)*
- **Signals up, calls down:** a child emits; a parent or a system calls. Scenes never call each other directly. *(first: `game/dev/gamepad_check/gamepad_check.gd`)*
- **Input by action, never by key:** code reads the input map actions `move_left`, `move_right`, `move_up`, `move_down`, `use`, `horn`, `pause` (each bound to keys and gamepad once in `project.godot`). Mouse and touch pointing goes through the pointer path (touch emulates mouse). *(first: `project.godot` `[input]`)*
- **All picks through InteractionSystem:** scenes report; they don't judge. *(from Phase 1)*
- **Content is data:** words, chapters and quests live in `content/`; adding content never touches engine code (ADR-0004).
- **Saves only through SaveSystem**, versioned, with migrations (ADR-0003, `docs/contracts/save-format.md`).
- **Errors never reach the child:** `push_warning` + EventLog + a safe fallback; never `assert` in shipping paths. *(first: `game/core/event_log.gd`)*
- **Scene files:** small scenes, compose in code where reasonable; never hand-edit large `.tscn`; keep `uid://` references intact.
- **Tests are optional** (speed first; the playtest is the real test). When one is worth it, mainly a fixture save after a save-format change: GUT, `extends GutTest`, `test_<behaviour>()` names, one file per script at the mirrored path, fixtures under `tests/fixtures/`; tests never touch the real `user://saves` (use a temp dir). *(first: `tests/core/test_game_state.gd`)*
- **No network code at all.** No `HTTPRequest`, no sockets, no OS.shell_open of URLs (CLAUDE.md child-safety rule).

## Pattern few-shots (copy these shapes)

### A core system (autoload) *(target)*

```gdscript
# game/core/game_state.gd
extends Node
## In-memory session state. Systems read and write it through set_value/get_value.

signal state_changed(key: StringName)

var _values: Dictionary[StringName, Variant] = {}


func set_value(key: StringName, value: Variant) -> void:
	if _values.get(key) == value:
		return
	_values[key] = value
	state_changed.emit(key)


func get_value(key: StringName, fallback: Variant = null) -> Variant:
	return _values.get(key, fallback)
```

### A content Resource *(target, Phase 2)*

```gdscript
# game/core/word_entry.gd
class_name WordEntry
extends Resource

@export var id: StringName
@export var topic: StringName
@export var uk: String
@export var en: String
@export var model_path: String
```

### A scene script reporting to a system *(target)*

```gdscript
# game/interaction/clickable.gd
class_name Clickable
extends Area3D

signal clicked(word_id: StringName)

@export var word_id: StringName


func _input_event(_camera: Camera3D, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(word_id)
		EventLog.log_event(&"click", {"word_id": word_id})
```

### A GUT test *(target)*

```gdscript
# tests/core/test_game_state.gd
extends GutTest

const GameStateScript: GDScript = preload("res://game/core/game_state.gd")

var _state: Node


func before_each() -> void:
	_state = GameStateScript.new()
	add_child_autofree(_state)


func test_set_value_emits_state_changed_once() -> void:
	watch_signals(_state)
	_state.set_value(&"chapter", 1)
	_state.set_value(&"chapter", 1)
	assert_signal_emit_count(_state, "state_changed", 1)
```

## Data and saves

| Store | Format | Version | Contract |
|---|---|---|---|
| `user://saves/<profile_id>.json` | JSON, `version` field, migration chain | 1 (first, Phase 2) | `docs/contracts/save-format.md` (Phase 2) |
| `content/words/words.csv` | CSV `id,topic,uk,en,es,fr,model` | — | `docs/contracts/word-db.md` (Phase 2) |
| `content/chapters/*.tres` | Godot `Resource` | — | `docs/contracts/content-resources.md` (Phase 2) |
| `content/dialogue/*.dtl` | Dialogic timelines | — | — |
| `user://logs/<date>T<time>-<msec>-<pid>.jsonl` | JSON lines `{t, kind, data}` | — | `docs/contracts/autoloads.md#eventlog` |

## UI foundation

Not built yet. `/design-system` writes `docs/design-system.md`; the code lands in:

- Theme: `game/ui/theme/main_theme.tres` (set as the project's default theme)
- Components: `game/ui/components/<name>.tscn`

## Where things live / closest precedents

- A developer-only test scene → copy `game/dev/gamepad_check/` (after `/scaffold`).
- A new autoload → copy `game/core/game_state.gd` and `tests/core/test_game_state.gd`, register it in `project.godot`, add its section to `docs/contracts/autoloads.md`.

## Performance budget

- Target machine: M4 MacBook, Forward+ → ≥60 fps (16.6 ms), load ≤10 s.
- Art: realistic world, friendly characters; see `docs/design-system.md` §Art direction and the `game-look` skill. The painted-look notes below describe the older code that is being replaced.
- The village river (`RealRiver`, realistic look): `RealVillage.ground_mesh(size, roads, river)` and the `river` uniform of `ground.gdshader` cut the same bed, `river.gdshader` is the moving water, `RealRiver.edge()` is the metres to the water, `takes()` keeps plants out of it and off the bridges, and low invisible blocks keep walkers out between the bridges, `RealRiver.way()` leads Tygrytsa round by the bridges (`Companion.way`) (the blocks are low, so a card's camera still sees the duck). `CardSet` builds its river cards from the same bed and water, its sea from `sea.gdshader`. Models: `tools/blender/river_things.py`; the hidden treasures: `tools/blender/treasures.py`; what only the cards show: `tools/blender/card_things.py` and `card_animals.py` (parts that move are models of their own, put together in `Props._real`: `Leaf`, `Hand`, `WingL`/`WingR`).
- Realistic plants, walls and things fade out when the camera comes closer than about 2.4-4.6 m (`close`/`clear` in `leaves`, `real_surface` and `real_prop.gdshader`), so a tree never fills the screen.
- Realistic look (ADR-0005): a town asks for it with `look["realistic"]` → `PaintedMaterials.realistic`. `RealLook` (sky photo, sun, AgX, SDFGI, SSAO, fog), `RealMaterials` (scanned sets bound by material name; `REPLACES` swaps an old model for its realistic one), `RealVillage` (ground, trees, grass, flowers, fences inside `VIEW`; the old scatter keeps out of it; its short grass covers the whole village, in squares like every other plant so that what is behind the camera costs nothing, and only houses, ground and props go into the light grid; and `turf()` and `ground.gdshader` read one table of random numbers, so blades stand exactly where the ground is green). New models that come and go with the new characters stand in `RealMaterials.WAITING` (`PeopleModel.fresh` shows them). Models: `tools/blender/build_village.py` (his car: `village_car.py`; hats, paint pots, ball, horns: `village_things.py`, listed in `RealMaterials.PROPS`); texture sets: `tools/prepare_textures.py`. The whole English town is converted the same way and shows it while `RealMaterials.english` is on: `RealEngland` (streets and paved places as rectangles that `town_ground.gdshader` and `hard_distance()` share, kerbs, mown lawn, quay, `sea.gdshader`, pond), models in `tools/blender/build_england.py`. A house the camera may stand in gets `RealEngland.step_aside()`: it fades and leaves only its shadow. `RealMaterials.ENGLISH` lists its models (they replace the old ones in both towns, the cards included, while `english` is on). Godot does not draw a face from behind but the Blender previews do: `Builder` in `build_england.py` turns tubes the right way out, so check a new shape in the game too.
- Which look: the parent chose the new one as the default on 2026-12-22 (`PeopleModel.fresh`, `RealMaterials.english`, `UiTokens.crafted`). `Looks.read()` (called by `boot.gd` and every tool) switches all three back with the argument `--old-look`, also in the built app. `--dev-save=<name>` keeps a run's progress and logs in `user://dev_saves/<name>` and `user://dev_logs`; always use it to try the built app.
- Realistic animals (`RealMaterials.ANIMALS`: duck, dog, cow, sheep, pig; `tools/blender/farm_animals.py`) come with the new English look or with the new characters (`PeopleModel.fresh`), in both towns and on the cards; the loaf (`PROPS`) only with the new characters. Both are on by default. Look at a card with `tools/capture_scenes.gd` (`--frames=125` catches the speech bubble).
- What keeps it at 60 fps: scenery in 16 m chunks (`Scenery.scatter`), grass near/far meshes, no plant shadows, 2 shadow splits to 44 m, half-resolution GI, MSAA 2x, and at most 1.3 M 3D pixels upscaled with FSR. Measured 2026-12-21 on the M4 Pro: start spot 13.8 ms at 1920×1080. `tools/capture_corner.gd` takes the pictures and times (`--cost` for a breakdown, `--time=night`, `--card=hen`); `tools/check_controls.gd` checks clicking, holding and driving.
- Implemented look (Phase 3 start): one shared toon shader `game/art/painted.gdshader` via `PaintedMaterials.make(color, sway, variation)` (materials cached per colour); painted sky `game/art/painted_sky.gdshader` with radiance computed rarely (`Sky.PROCESS_MODE_QUALITY`, 32 px) because ambient light comes from a colour; grass is one `MultiMeshInstance3D` (`WindGrass`, ~2,500 tufts × 18 vertices, no shadows); trees and flowers sway with the same shader. Markers, glows and cards keep `StandardMaterial3D` (`Blocks.flat_mesh`).
- Models: `tools/blender/build_models.py` builds Tygrytsa and the three toy cars from primitives in Blender (original designs; moving parts are joint-origin nodes: `ArmL/ArmR/LegL/LegR/Tail/Head`) and exports `assets/models/*.glb` (Git LFS). `ModelPainter.load_model(name)` swaps every material for the painted shader keeping its colour (Blender colours are entered as sRGB and converted to linear for glTF). The companion animates its joints procedurally (walk, tail, pointing during hints). Preview: `tools/model_preview.gd`.
- Land (ADR-0006): `Land.height/normal/place` answer for every town; `LandField` is the grid, `LandPath` a road or river, `VillageLand` the Ukrainian village's shape and layout, `HillVillage` (`game/world/ukraine_village/hill_village.tscn`) puts things on it. Positions are written as (x, z) through `land.on(x, z)`. `GreyboxVillage` stays the shared town machinery and, with `--old-look`, the flat village (`Looks.village()` picks). `VillagePlants` plants it: `plan()` before the ground is made (woods, beds, hedges), `solids()` before the navigation bake, `grow()` after. `LandLook` holds the ground, far-field and water materials; the far fields use the same meadow as the ground, so the edge at 60 m must stay equal in both shaders. `LandField.settle_verges` keeps banks beside a road gentle enough to drive onto.
- Bodies and movement: what he sees is what he bumps into. `Solids` (`game/world/solids.gd`) is the one table of solid shapes: a new prop gets a row there and `Solids.attach()` (one thing) or `Scenery.scatter`/`Solids.fill()` (many). Soft plants stay out of it on purpose. Layers are in `Blocks`. `TownPaths.bake()` makes the walkers' and the car's navigation meshes from everything that stands still. `Walker` (the boy, Tygrytsa) speeds up, brakes, turns and dodges; `PeopleGait` makes the steps from the speed the body really has, so nobody sets walk speeds in clips. Ask `Land.height()`, never assume y = 0. After any change to these or to a town's layout run `tools/check_movement.gd` (cases things, tour, drive, ball; about 40 s, no window).
- The boy and Tygrytsa, new models: `Blender --background --factory-startup --python tools/blender/build_boy.py -- <folder> paint move export` (and `build_tygrytsa.py`) writes pictures and a skinned `.glb` with the clips `idle`, `walk`, `point`, `celebrate`, `sit`; `tools/slim_people.py <folder>` then puts it into `assets/models/people/`, with its pictures once beside it (28 MB for eleven people, 11 MB of pictures in the game). `human_base.py` needs the CC0 data files of MPFB 2 in `build/downloads/mpfb2`. `PeopleModel.make(person)` gives either kind, `PeopleModel.fresh` (on by default) picks the new ones, `PeopleModel.move(model, speed)` walks or stands (play speed follows the ground speed, so feet don't slide). One shape per person, for the world and the cards: about 40,000 triangles, Godot makes the far versions, the lost detail is in its normal maps. The mesh `Face` has the shape keys `blink` and `talk`; `PeopleFace` blinks and opens the mouth with `Speech.mouth_open()`. The villagers (`PeopleModel.VILLAGERS`: postman, grandma, girl, farmer, baker, toy maker, clock maker, man, woman, and the king of the crown card) come from `build_villager.py -- <person> <folder> paint move export` (who wears what and who has which face) and `character_wardrobe.py` (clothes, hair, hats, patterns are painted in `build_villager.py`); 23,000 to 32,000 triangles, 1K pictures, clips `idle`, `walk`, `wave`. The clothes are fitted to the child's drawing; `character_rig.grow_up()` then gives the skinned model a grown-up's smaller head and broader shoulders (`GROWN`). A garment that must not follow the arms (skirt, trousers, waistcoat) says so with `dress(still=...)`. `ModelPainter.load_model` hands them out while `fresh` is on, `PeopleModel.wave(model, on)` waves, and their mouths follow their own speaker's voice. Hats hang on the node `Head`. To find what costs time while driving: `tools/capture_corner.gd -- --shots=play --drive --without=gi` (or `shadow`, `ssao`, `mesh:?`), frame by frame in `build/look/<tag>_drive.csv`. Look at them with `tools/capture_corner.gd -- --shots=play,close --moves --folk`.
- Animal movement: `cow`, `sheep`, `pig`, `dog` and `duck` carry bones (`tools/blender/animal_bones.py`: the builder tags each point with its part, `b.tag`). `ModelPainter.load_model()` gives them an `AnimalMoves` node that reads how fast the animal really travels and steps its legs to match, so callers only move the node; at rest it breathes, looks about, swings its tail, and cow and sheep graze. Cards switch grazing off and `calls` on for "say" (`AnimalMoves.of(node)`). A new animal needs a row in `RIGS` and one in `AnimalMoves._ways_of()`.
- Festival (`FestivalDecor`, `tools/blender/party.py`): real balloons (each colour keeps its own pattern: dots, stripes, plus signs, rings), cake, table, poles and cloth flags; all flags are one MultiMesh that sways, all string another. See it with `capture_corner.gd -- --town=england --festival --shots=party,cake,animals`.
- Light on people: `game/art/people.gdshader` leaves out the bounced light (sunlit grass painted yellow patches with a hard edge on faces) and takes a soft neutral light instead: the world environment's meta `people_light` (`PeopleFace.LIGHT`, from `DAY` to `NIGHT`), which `DayNight` and the night card set. A new kind of place with its own light must set it too. The goal marker reads the same value and turns from a drawn sun into a soft lamp in the dark.
- Blinks: the head mesh `Face` has the shapes `blink`, `blink_arc` and `talk`. `PeopleFace` sets `blink_arc` to 4k(1-k) while `blink` is k, so the lids go round the eyeball; the eyes sink a little behind them. After any change to a face look at `tools/capture_faces.gd -- --tag=x --blink=0,0.25,0.5,0.75,1` (all eleven people; `--turn`, `--talk`, `--far`): the lids must be plain skin or fur at every stage.
- The English streets: `HarbourLand.LOOP` and `HIGH` are drawn off centre on purpose, `ROWS` are joined houses (`land.plots` holds single plots and rows together, `land.homes` says which model stands on a row plot), and steps, garden walls, beds, sheds and lamps are laid by `HarbourThings` from the same lines, so moving a street moves them. `HarbourCoast` does crags, breakwater and the far shore. Lamps are left out wherever they would stand between the play camera and a street.
- England on its hill: `TownLand` holds what every shaped town shares (field, roads, plots, rim, far land), `LandBuild` its unseen walls, navigation bake and rows of panels. `HarbourLand` shapes the town round the harbour, `HarbourTown` (`harbour_town.tscn`) extends `EnglandTown` and only gives new `places`; chapters name every spot (`QuestStep.places`, `home_places`), so the flat town (`--old-look`) shares them. `Looks.england()` picks. `town_land.gdshader` draws curved streets from `HarbourLand.street_map()`; `wide_sea.gdshader` mirrors its own sky, because bounced light ends 50 m from the camera.
- Traffic (`TownLife`): a vehicle waits only for somebody in its lane (`LANE`, wider for him), never for people beside the street or his parked car. Nose to nose with his car it backs off along its own trail and then stands for `HOLD` seconds. It takes its height from the road surface, so also from a bridge deck. Whoever is shut in by a vehicle goes round its corners (`PathWalk.round_vehicle`). Feet and free places are measured with `Solids.feet()`, never `Land.height()` alone, or a bridge counts as the river bed.
- Nothing hides him: buildings and vehicles get `SeeThrough.watch()`, trees fade in their shader, and `PlayCamera.lift` raises the camera over a bank behind him. Keep tall things off the south side of streets and run `tools/check_sight.gd` after moving anything.
- Smoothing in the shaped towns is SMAA (`RealLook.smooth_cheaply`), 3 to 5 ms cheaper than MSAA. A near tree throws no shadow itself; its lighter copy does.
- Towns: `GreyboxVillage` is the shared town scene (hero, car, Tygrytsa, learning moments, doors, finds, quests); a town sets its layout in `_configure()` and overrides `_build_*` (`EnglandTown` in `game/world/england/`). `game/boot.tscn` (main scene) opens the village until the prologue is done, then England; the prologue's ferry switches scenes.
- `PerfMonitor` logs `perf {fps_avg, fps_min}` to the playtest log every 30 s; F3 shows an fps counter. Gate check: run on the M4 MacBook and read the log.
- Concrete numbers (draw calls, texture memory, triangle counts) are set at Gate 3 on the prologue village and recorded here.

## Constraints & known debt

- **Vendored addon patches (re-apply after any addon upgrade):** automatic update checks are disabled so the editor makes no network calls: `addons/dialogic/Editor/Common/update_manager.gd` (`_ready` no longer calls `request_update_check`), `addons/gut/gut_plugin.gd` (no auto fetch on load), and Phantom Camera via `phantom_camera/updater/updater_mode=0` in `project.godot`. Each code patch is marked `arbuz patch`.
- Dialogic 2 is still alpha; alpha 20 broke subsystem save state versus 19. Pin it and keep Dialogic state out of our save format (our save stores only our own data).
- GUT 9.7: doubles return typed defaults, not `null` (Godot 4.7 return-type checks).
- macOS gamepad over Bluetooth may differ from USB and the 2.4G dongle; Gate 0 tests all three with the Machenike G5 Pro, USB is the guaranteed fallback.
- macOS export is unsigned and not notarized (local play only); first launch needs right-click → Open.
- Phase 0: the main scene is the gamepad check (`game/dev/gamepad_check/`), so Gate 0 builds show it; it moves to the title screen when one exists, and `game/dev/` is then excluded from release exports.
- Exports exclude `tests/`, `tools/`, `audio_gen/`, `docs/`, `addons/gut/` and `addons/phantom_camera/examples/` (the examples produce export errors and are dead weight).
- Format with `gdformat -l 110` so it agrees with `gdlintrc`'s `max-line-length: 110`.
- `godot` is not on PATH on the M4; commands use `/Applications/Godot.app/Contents/MacOS/Godot` (also set as `godot_bin` in `.claude/sdd.local.md`).
