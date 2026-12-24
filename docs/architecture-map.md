---
status: current
mode: current   # current (scan of what exists) | greenfield-bootstrap (the decided foundation)
updated_at: "2026-12-22"
reflects_commit: "f058711"
# machine-readable keys — filled by survey from evidence; "" = unknown, NEVER guessed.
# implement's command detection reads test_cmd / lint_cmd / vet_cmd / export_cmd right after the settings override.
godot_version: "4.7.2.stable"
renderer: "forward_plus"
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
> Check everything with one command: `tools/check.sh`.

## Stack

```mermaid
flowchart TB
    subgraph Game["Godot 4.7.2 · typed GDScript · Forward+ renderer"]
        World["game/world/ · game/player/ · game/companion/ — scenes"] --> Core["game/core/ — autoloads"]
        Interaction["game/interaction/ — clickable, doors, picks"] --> Core
        UI["game/ui/ — Control scenes + Theme"] --> Core
        Core --> Content["content/ — words, card scenes, voice lines, chapters"]
        Core --> Saves[("user://saves/profile.json")]
        Core --> Logs[("user://logs/*.jsonl")]
    end
    Addons["addons/ — GUT · Phantom Camera"] -.-> Game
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
| Phantom Camera | 0.12 | `addons/phantom_camera/` | follow camera, walk ↔ drive blend |
| gdtoolkit | 4.x | `pip3 --user` | `gdlint`, `gdformat` |
| Git LFS | 3.8 | `.gitattributes` | `glb png jpg ogg wav blend ttf otf` |
| Python (voice tool) | 3.11 (`audio_gen/.venv-chatterbox`) | `audio_gen/` | Piper (Ukrainian), Chatterbox TTS (English, voices cloned from `audio_gen/voices_ref/`) |
| Blender, OBS | installed | — | modeling scripts; playtest recordings (never in git) |

## Autoloads (core systems)

Registered in `project.godot`.

| Autoload | Script | Responsibility | Public signals | Contract |
|---|---|---|---|---|
| EventLog | `game/core/event_log.gd` | append timestamped JSON lines for playtests | `event_logged(kind: StringName)` | — |
| WordDB | `game/core/word_db.gd` | loads `content/words/words.csv` (`get_word(id)`) | — | `docs/contracts/word-db.md` |
| Speech | `game/core/speech.gd` | everything the game says (its own audio bus `Voice`; `mouth_open(speaker)` is how loud it is now, 0..1): `line(key, word)` from `content/voice/lines.csv`, plays generated `audio/voice/<lang>/<hash>.ogg`, OS text-to-speech fallback; Ukrainian only the first time (`say_first`) | `queue_finished` | `docs/contracts/voice-lines.md` |
| SoundMix | `game/core/sound_mix.gd` | how loud each kind of sound is (buses `Effects`, `World`, `Ambience`, `Music`): everything makes room when somebody speaks and is silent while the microphone listens | — | — |
| Sfx | `game/core/sfx.gd` | short sounds from `audio/sfx/<kind>_<number>.ogg`: `play(kind)`, `play_at(kind, where)`, `of_word(word)` is a thing's own sound; levels in its table | — | — |
| PhantomCameraManager | `addons/phantom_camera/…/phantom_camera_manager.gd` | required by Phantom Camera | — | addon |
| VoiceListener | `game/core/voice_listener.gd` | microphone loudness only, during `listen(seconds)` (once he starts, waits until he has finished the word: 0.9 s quiet, at most 4 s more); nothing recorded | `level_changed(level: float)` | — |
| SaveSystem | `game/core/save_system.gd` | versioned JSON per profile; first meetings (`has_encountered`, `mark_encountered`), word stats and settings | `saved()`, `loaded(profile_id: String)` | `docs/contracts/save-format.md` |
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
| `game/interaction/` | clickable, password door, pick-picture, find-object | what he can click; the town scene decides what a click does |
| `game/ui/` | Control scenes, `game/ui/theme/*.tres`, `game/ui/components/` | only design-system components; tokens from the Theme |
| `game/world/town/` | `Town` (what both towns share) and its parts | one job for each part; a part gets the town in `setup(town)` |
| `game/world/ukraine_village/`, `game/world/england/` | the two towns: their land, plants, houses, places | one folder per place |
| `game/dev/` | developer-only scenes (gamepad check) | excluded from release exports |
| `content/` | `words/` (`words.csv`, `scenes.csv`), `voice/lines.csv`, `talks/talks.csv`, `chapters/` | content only; no logic beyond validation |
| `assets/` | models (glb), textures, music, sfx | Git LFS |
| `audio_gen/` | voice generation script + line lists | not shipped; Python |
| `audio/sfx/`, `audio/ambience/`, `audio/music/` | short sounds, loops of nature, the game's own music | Git LFS; rebuilt with `tools/sounds/` (recipes, sources); `audio/CREDITS.md`. What a town sounds like: `Soundscape` and the town's `sound_*` settings |
| `audio/voice/` | generated `.ogg` voice | Git LFS; reproducible from `audio_gen/` |
| `tests/` | GUT tests mirroring `game/` (`tests/core/test_save_system.gd`), `tests/fixtures/` | one test file per script under test |
| `tools/` | export and build scripts, Blender scripts | not shipped |
| `addons/` | the two pinned addons | vendored, never edited; excluded from lint |
| `docs/` | specs, SADs, ADRs, contracts, playtests | English |

## Conventions (the rules a new feature must match)

- **Typed GDScript everywhere:** `var speed: float = 4.0`, typed parameters and returns, typed arrays (`Array[StringName]`). No untyped `var`.
- **Naming:** `snake_case` files, functions, variables; `PascalCase` `class_name` and nodes; signals in past tense (`word_answered`); constants `UPPER_SNAKE`; ids are `StringName` (`&"apple"`).
- **Signals up, calls down:** a child emits; a parent or a system calls. Scenes never call each other directly. *(first: `game/dev/gamepad_check/gamepad_check.gd`)*
- **Input by action, never by key:** code reads the input map actions `move_left`, `move_right`, `move_up`, `move_down`, `use`, `horn`, `pause` (each bound to keys and gamepad once in `project.godot`). Mouse and touch pointing goes through the pointer path (touch emulates mouse). *(first: `project.godot` `[input]`)*
- **Content is data:** words, chapters and quests live in `content/`; adding content never touches engine code (ADR-0004).
- **Saves only through SaveSystem**, versioned, with migrations (ADR-0003, `docs/contracts/save-format.md`).
- **Errors never reach the child:** `push_warning` + EventLog + a safe fallback; never `assert` in shipping paths. *(first: `game/core/event_log.gd`)*
- **Scene files:** small scenes, compose in code where reasonable; never hand-edit large `.tscn`; keep `uid://` references intact.
- **Tests are optional** (speed first; the playtest is the real test). When one is worth it, mainly a fixture save after a save-format change: GUT, `extends GutTest`, `test_<behaviour>()` names, one file per script at the mirrored path, fixtures under `tests/fixtures/`; tests never touch the real `user://saves` (use a temp dir). *(first: `tests/core/test_save_system.gd`)*
- **No network code at all.** No `HTTPRequest`, no sockets, no OS.shell_open of URLs (CLAUDE.md child-safety rule).

## Patterns (copy the shape of a real file)

| To add | Copy |
|---|---|
| An autoload | `game/core/learning_tracker.gd`; register it in `project.godot` and add a row to the table above |
| A content Resource | `game/core/quest_step.gd`, contract in `docs/contracts/content-resources.md` |
| Something he can click | `game/interaction/clickable.gd`; its solid shape is a row in `game/world/solids.gd` |
| A part of a town that needs the hero, car or cards | `game/interaction/treasure_hunt.gd`: a child node with `setup(town, ...)` |
| A conversation | rows in `content/talks/talks.csv`, and `talk_id` in the chapter's step |
| A test (only when cheaper than checking by hand) | `tests/core/test_save_system.gd` |

## Data and saves

| Store | Format | Version | Contract |
|---|---|---|---|
| `user://saves/<profile_id>.json` | JSON, `version` field, migration chain | 2 | `docs/contracts/save-format.md` |
| `content/words/words.csv` | CSV `id,topic,uk,uk_acc,en,es,fr,model,examples_en` | — | `docs/contracts/word-db.md` |
| `content/chapters/*.tres` | Godot `Resource` | — | `docs/contracts/content-resources.md` |
| `content/voice/lines.csv` | CSV `key,uk,en,speaker,words` | — | `docs/contracts/voice-lines.md` |
| `content/talks/talks.csv` | CSV `talk,who,do,word,line` | — | `docs/contracts/content-resources.md` |
| `content/words/scenes.csv` | CSV `sentence,ground,actors,zoom` | — | `docs/contracts/card-scenes.md` |
| `user://logs/<date>T<time>-<msec>-<pid>.jsonl` | JSON lines `{t, kind, data}` | — | — |

## UI foundation

Rules and tokens: `docs/design-system.md`. The code:

- Theme: `game/ui/theme/main_theme.tres` (set as the project's default theme)
- Components: `game/ui/components/`; tokens in code: `game/ui/ui_tokens.gd`

## Where things live / closest precedents

- A developer-only test scene → copy `game/dev/gamepad_check/`.

## Performance budget

- Target machine: M4 MacBook, Forward+ → ≥60 fps (16.6 ms), load ≤10 s.
- Art: realistic world, friendly characters; see `docs/design-system.md` §Art direction and the `game-look` skill.
- Ground and water: `GroundLook` is the scanned meadow with earth roads (`ground.gdshader`) and the sums the plants on it need: `turf()` and the shader read one table of random numbers, so blades stand exactly where the ground is green. `CardSet` builds the cards' grounds from it, its river with `river.gdshader`, its sea with `sea.gdshader`. What only the cards show: `tools/blender/card_things.py` and `card_animals.py` (parts that move are models of their own, put together in `Props._real`: `Leaf`, `Hand`, `WingL`/`WingR`); the hidden treasures: `tools/blender/treasures.py`.
- Plants, walls and things fade out when the camera comes closer than about 2.4-4.6 m (`close`/`clear` in `leaves` and `real_surface.gdshader`), so a tree never fills the screen.
- The look (ADR-0005): `RealLook` (sky photo, sun, AgX, SDFGI, SSAO, fog) and `RealMaterials` (scanned sets bound by material name; `MODELS` lists the things that stand alone, `PROPS` the small ones, `FILES` the few whose file has another name). `Models.make(name)` gives a person, a jointed animal or a thing; `Props.make(word)` whatever shows a word. The few things built from plain shapes use `Blocks.mesh` (`clay.gdshader`). Models: `tools/blender/build_village.py` (his car: `village_car.py`; hats, paint pots, ball, horns: `village_things.py`; bridges, reeds, gate: `river_things.py`), `build_england.py`; texture sets: `tools/prepare_textures.py`. Godot does not draw a face from behind but the Blender previews do: `Builder` in `build_england.py` turns tubes the right way out, so check a new shape in the game too.
- The look before December 2026 (toon shader, flat towns, simple models) is kept in git under the tag `old-look`; the code has only one look. `--dev-save=<name>` keeps a run's progress and logs in `user://dev_saves/<name>` and `user://dev_logs`; always use it to try the built app. A run from the Godot program never writes the real save (see the save-format contract).
- Animals (`RealMaterials.ANIMALS`; `tools/blender/farm_animals.py`, `card_animals.py`) are the same in both towns and on the cards. Look at a card with `tools/capture_scenes.gd` (`--frames=125` catches the speech bubble).
- What keeps it at 60 fps: scenery in 16 m chunks (`Scenery.scatter`), grass near/far meshes, no plant shadows, 2 shadow splits to 44 m, half-resolution GI, MSAA 2x, and at most 1.3 M 3D pixels upscaled with FSR. Measured 2026-12-21 on the M4 Pro: start spot 13.8 ms at 1920×1080. `tools/capture_corner.gd` takes the pictures and times (`--cost` for a breakdown, `--time=night`, `--card=hen`); `tools/check_controls.gd` checks what answers a click, the cards and keys only.
- Land (ADR-0006): `Land.height/normal/place` answer for every town; `LandField` is the grid, `LandPath` a road or river, `VillageLand` the Ukrainian village's shape and layout, `HillVillage` (`game/world/ukraine_village/hill_village.tscn`) puts things on it. Positions are written as (x, z) through `land.on(x, z)`. `VillagePlants` plants it: `plan()` before the ground is made (woods, beds, hedges), `solids()` before the navigation bake, `grow()` after. `LandLook` holds the ground, far-field and water materials; the far fields use the same meadow as the ground, so the edge at 60 m must stay equal in both shaders. `LandField.settle_verges` keeps banks beside a road gentle enough to drive onto.
- Bodies and movement: what he sees is what he bumps into. `Solids` (`game/world/solids.gd`) is the one table of solid shapes: a new prop gets a row there and `Solids.attach()` (one thing) or `Scenery.scatter`/`Solids.fill()` (many). Soft plants stay out of it on purpose. Layers are in `Blocks`. `TownPaths.bake()` makes the walkers' and the car's navigation meshes from everything that stands still. `Walker` (the boy, Tygrytsa) speeds up, brakes, turns and dodges; `PeopleGait` makes the steps from the speed the body really has, so nobody sets walk speeds in clips. Ask `Land.height()`, never assume y = 0. After any change to these or to a town's layout run `tools/check_movement.gd` (cases things, tour, drive, ball; about 40 s, no window).
- The boy and Tygrytsa: `Blender --background --factory-startup --python tools/blender/build_boy.py -- <folder> paint move export` (and `build_tygrytsa.py`) writes pictures and a skinned `.glb` with the clips `idle`, `walk`, `point`, `celebrate`, `sit`; `tools/slim_people.py <folder>` then puts it into `assets/models/people/`, with its pictures once beside it (28 MB for eleven people, 11 MB of pictures in the game). `human_base.py` needs the CC0 data files of MPFB 2 in `build/downloads/mpfb2`. `PeopleModel.make(person)` makes one, `PeopleModel.move(model, speed)` walks or stands (play speed follows the ground speed, so feet don't slide). One shape per person, for the world and the cards: about 40,000 triangles, Godot makes the far versions, the lost detail is in its normal maps. The mesh `Face` has the shape keys `blink` and `talk`; `PeopleFace` blinks and opens the mouth with `Speech.mouth_open()`. The villagers (`PeopleModel.VILLAGERS`: postman, grandma, girl, farmer, baker, toy maker, clock maker, man, woman, and the king of the crown card) come from `build_villager.py -- <person> <folder> paint move export` (who wears what and who has which face) and `character_wardrobe.py` (clothes, hair, hats, patterns are painted in `build_villager.py`); 23,000 to 32,000 triangles, 1K pictures, clips `idle`, `walk`, `wave`. The clothes are fitted to the child's drawing; `character_rig.grow_up()` then gives the skinned model a grown-up's smaller head and broader shoulders (`GROWN`). A garment that must not follow the arms (skirt, trousers, waistcoat) says so with `dress(still=...)`. `Models.make` hands them out, `PeopleModel.wave(model, on)` waves, and their mouths follow their own speaker's voice. Hats hang on the node `Head`. To find what costs time while driving: `tools/capture_corner.gd -- --shots=play --drive --without=gi` (or `shadow`, `ssao`, `mesh:?`), frame by frame in `build/look/<tag>_drive.csv`. Look at them with `tools/capture_corner.gd -- --shots=play,close --moves --folk`.
- Animal movement: `cow`, `sheep`, `pig`, `dog` and `duck` carry bones (`tools/blender/animal_bones.py`: the builder tags each point with its part, `b.tag`). `Models.make()` gives them an `AnimalMoves` node that reads how fast the animal really travels and steps its legs to match, so callers only move the node; at rest it breathes, looks about, swings its tail, and cow and sheep graze. Cards switch grazing off and `calls` on for "say" (`AnimalMoves.of(node)`). A new animal needs a row in `RIGS` and one in `AnimalMoves._ways_of()`.
- Festival (`FestivalDecor`, `tools/blender/party.py`): real balloons (each colour keeps its own pattern: dots, stripes, plus signs, rings), cake, table, poles and cloth flags; all flags are one MultiMesh that sways, all string another. See it with `capture_corner.gd -- --town=england --festival --shots=party,cake,animals`.
- Light on people: `game/art/people.gdshader` leaves out the bounced light (sunlit grass painted yellow patches with a hard edge on faces) and takes a soft neutral light instead: the world environment's meta `people_light` (`PeopleFace.LIGHT`, from `DAY` to `NIGHT`), which `DayNight` and the night card set. A new kind of place with its own light must set it too. The goal marker reads the same value and turns from a drawn sun into a soft lamp in the dark.
- Blinks: the head mesh `Face` has the shapes `blink`, `blink_arc` and `talk`. `PeopleFace` sets `blink_arc` to 4k(1-k) while `blink` is k, so the lids go round the eyeball; the eyes sink a little behind them. After any change to a face look at `tools/capture_faces.gd -- --tag=x --blink=0,0.25,0.5,0.75,1` (all eleven people; `--turn`, `--talk`, `--far`): the lids must be plain skin or fur at every stage.
- The English streets: `HarbourLand.LOOP` and `HIGH` are drawn off centre on purpose, `ROWS` are joined houses (`land.plots` holds single plots and rows together, `land.homes` says which model stands on a row plot), and steps, garden walls, beds, sheds and lamps are laid by `HarbourThings` from the same lines, so moving a street moves them. `HarbourCoast` does crags, breakwater and the far shore. Lamps are left out wherever they would stand between the play camera and a street.
- England on its hill: `TownLand` holds what every shaped town shares (field, roads, plots, rim, far land), `LandBuild` its unseen walls, navigation bake and rows of panels. `HarbourLand` shapes the town round the harbour, `HarbourTown` (`harbour_town.tscn`) puts things on it; chapters name every spot (`QuestStep.places`, `home_places`) and the town says where it is. `town_land.gdshader` draws curved streets from `HarbourLand.street_map()`; `wide_sea.gdshader` mirrors its own sky, because bounced light ends 50 m from the camera.
- Traffic (`TownLife`): a vehicle waits only for somebody in its lane (`LANE`, wider for him), never for people beside the street or his parked car. Nose to nose with his car it backs off along its own trail and then stands for `HOLD` seconds. If his car still gets nowhere beside it for `STAND_OFF` seconds, it turns see-through, loses its body and lets him drive through. It takes its height from the road surface, so also from a bridge deck. Whoever is shut in by a vehicle goes round its corners (`PathWalk.round_vehicle`). Feet and free places are measured with `Solids.feet()`, never `Land.height()` alone, or a bridge counts as the river bed.
- Physics runs on Jolt (`project.godot`): on the hilly ground the old engine needed up to 59 ms for one step of the car.
- Nothing hides him: buildings and vehicles get `SeeThrough.watch()`, trees fade in their shader, and `PlayCamera.lift` raises the camera over a bank behind him. He is seen from every side: give anything tall a `SeeThrough.watch()` too, and run `tools/check_sight.gd` after moving anything.
- Camera behind him: the only play camera (the one that always looked north is gone since 2026-12-23). `TurningCamera` turns `PlayCamera.yaw` and steps back for doors and talks (`PlayCamera.near`), which are laid out for the view to the north. It must stay calm: it follows the way he has gone lately, not each step, leaves him some room to each side before it turns, and never turns faster than its `MOST_*` limits; keys turn him and the car (`Hero.STEER`, `Car.KEYS_RATE`) no faster than the camera can follow. Nothing may assume that the camera looks north: ask `PlayCamera.ahead()`. The arrows mean forward, curve and back. Check with `tools/check_behind.gd` (cases walk, drive, hold, calm, things, jump, out).
- What stands under a wheel: `Solids.under()`, not `Land.height()`: under a bridge the land is the river bed. `tools/check_movement.gd --case=bridges` drives over every bridge.
- Jump: Space or gamepad B (`Walker.jump()`). Not a click on the boy: with the camera behind him he covers the ground just ahead, and such clicks must make him walk. Only the drawn body leaves the ground, the solid one stays, so he can't get over a fence or into the water. `PeopleGait` makes the pose from `air` and `squat`. In the car Space still means "get out"; on foot Enter is the button for things.
- Toys: `Toys` (`game/interaction/toys.gd`, a child node of the town) lets him play: a click makes him jump into a `Puddle`, sit on the `Swing`, kick the ball or push the `PushDuck` (England; it goes to and fro on one straight way, and leads him: `Hero.haul`, arms in `PeopleGait.hands`; `TurningCamera` looks from its side); after the fun comes the toy's card (first time in a session) or a `toy:*` line. Running, landing (`Walker.landed`) and driving through a puddle splash by themselves. A town sets `toy_spots` in `_configure()`; they also belong in its `keep_clear`. A new toy: a `Clickable` with its word, a branch in `Toys`, a card scene, two `toy:*` lines, sounds in `tools/sounds/build_toys.py`, and `check_movement.gd --case=toys`. Never put one on a street or where a learning spot opens its card. On the swing `Hero.ride` moves him and `PeopleGait` makes the pose (`ride`, `legs`).
- Smoothing in the shaped towns is SMAA (`RealLook.smooth_cheaply`), 3 to 5 ms cheaper than MSAA. A near tree throws no shadow itself; its lighter copy does.
- Towns: `Town` (`game/world/town/town.gd`) holds what both share: the hero, his car, Tygrytsa, the camera, input and the quest's stage. A town (`HillVillage`, `HarbourTown`) sets its layout in `_configure()` and builds itself in `_build_place()`, `_populate()` and `_build_story_cast()`. Everything else is a child node with one job: `DoorQuestions` (the password door), `FindAndCount` (find and collect steps), `Talks` (conversations from `talks.csv`), `TreasureHunt`, `TownScreens` (pause, album, rest timer, parent screen, fades); the village has `FerryTrip`, England `Festival`. Between chapters, after the ferry and after Play (once something is finished) `Town.show_journey()` opens the map (`JourneyMap` in `TownScreens`; its places and what is finished: `Journey`; its pictures: `tools/blender/render_map.py`, same positions as `Journey.PLACES`; try it with `tools/capture_map.gd`). `game/boot.tscn` (main scene) opens the village until the prologue is done, then England, with `Town.with_title` set: that town first shows `TitleScreen` and waits (`waiting`), Play calls `Town._on_play()`, and `Town._begin()` starts the story. A town opened without it (the ferry, dev tools) begins at once.
- `PerfMonitor` logs `perf {fps_avg, fps_min}` to the playtest log every 30 s; Ctrl + Shift + F3 shows an fps counter. Gate check: run on the M4 MacBook and read the log.
- Window: `game/boot.gd` opens the game on the whole screen (`--windowed` keeps the window) and lets `PauseOverlay` pause when another program comes to the front (not on the title screen, which waits anyway). Neither happens under the tools (`--script`).
- Pause and the parent screen hold the voice (`Speech.hold`) and let it go on from the same place. `Speech.stop` is for lines that are no longer wanted.
- Concrete numbers (draw calls, texture memory, triangle counts) are set at Gate 3 on the prologue village and recorded here.

## Constraints & known debt

- **Vendored addon patches (re-apply after any addon upgrade):** automatic update checks are disabled so the editor makes no network calls: `addons/gut/gut_plugin.gd` (no auto fetch on load), and Phantom Camera via `phantom_camera/updater/updater_mode=0` in `project.godot`. Each code patch is marked `arbuz patch`.
- GUT 9.7: doubles return typed defaults, not `null` (Godot 4.7 return-type checks).
- macOS gamepad over Bluetooth may differ from USB and the 2.4G dongle; Gate 0 tests all three with the Machenike G5 Pro, USB is the guaranteed fallback.
- macOS export is unsigned and not notarized (local play only); first launch needs right-click → Open.
- The main scene is `game/boot.tscn`.
- Exports exclude `tests/`, `tools/`, `audio_gen/`, `docs/`, `addons/gut/` and `addons/phantom_camera/examples/` (the examples produce export errors and are dead weight).
- Format with `gdformat -l 110` so it agrees with `gdlintrc`'s `max-line-length: 110`.
- `godot` is not on PATH on the M4; commands use `/Applications/Godot.app/Contents/MacOS/Godot` (also set as `godot_bin` in `.claude/sdd.local.md`).
