# Where the game-art skills come from

`game-look`, `game-assets` and `game-ui` are adapted from published agent skills, read in full
and rewritten for this game (Godot 4.7, Forward+, a three-year-old player). Changed from the
originals: other engines removed, project paths, budgets, gates and child-safety rules added.
No scripts from these repositories are used.

| Source | Commit | Licence | Used in |
|---|---|---|---|
| [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills): `game-visuals`, `godot-3d-essentials`, `game-ui-ux`, `godot-ui-control`, `game-feel` | `2edd54a` | Apache-2.0 ([text](licenses/awesome-gamedev-agent-skills-APACHE-2.0.txt), [notice](licenses/awesome-gamedev-agent-skills-NOTICE.txt)) | `game-look`, `game-ui` |
| [blender-skills](https://github.com/EL4CTEO/blender-skills): `blender-pbr-materials`, `blender-asset-qa`, `blender-texture-baking`, `blender-lighting-lookdev` | `164b01d` | MIT ([text](licenses/blender-skills-MIT.txt)) | `game-assets` |
| [blender-game-skills](https://github.com/majidmanzarpour/blender-game-skills): `blender-image-to-3d` | `f5a1a73` | MIT ([text](licenses/blender-game-skills-MIT.txt)) | `game-assets` (building models, gates) |
| [arjun988/blender-skills](https://github.com/arjun988/blender-skills): `character-artist`, `vegetation-artist`, `hair-groom`, `environment-artist` | `7b6c2b1` | MIT ([text](licenses/arjun988-blender-skills-MIT.txt)) | `game-assets` (building models) |

Read for background only, nothing copied: `gd-agentic-skills` (LGPL-3.0), Claude Code Game
Studios `art-bible` (MIT), `godogen` (MIT; its generators need paid keys or an NVIDIA GPU).

## Godot engine reference, copied

`camera-system`, `input-handling`, `physics-system`, `animation-system`, `godot-optimization` and
`godot-debugging` come from [GodotPrompter](https://github.com/jame581/GodotPrompter), commit
`d791c0e` (2026-12-22), MIT ([text](licenses/godot-prompter-MIT.txt)). It is a community project:
the Godot team publishes no agent skills that we could find.

- `CLAUDE.md` and `docs/` win where they differ: no regression test is required after a fix, input
  stays simple and forgiving, and the performance budget is ours.
- We use Godot 4.7 and GDScript: skip the C# examples and anything marked 4.8+.
- The play camera is the Phantom Camera addon (`game/world/play_camera.gd`): do not move the
  `Camera3D` directly. Physics interpolation is off: do not enable it just because a checklist says so.
- "Related skills" they name that are not in `.claude/skills/` were left out on purpose. World
  visuals stay with `game-look`, screens with `game-ui`.
- Changed from the original: three example bugs fixed in `physics-system/references/`
  (`interpolation-camera.md`, `rigidbody-recipes.md`, `raycasting-recipes.md`).
- To update: copy the same six folders from a newer commit, read the diff (keep our three fixes if
  they are still missing), change the commit here.
