---
status: accepted
date: 2026-12-22
---

# Our own height field shapes the land

## Context

The village stood on one flat 90 m box with a square road loop and a straight river. The parent found it
flat and unrealistic. Decoration can't fix that: the ground itself needs hills, and everything that
stands, walks or drives has to know its height.

## Options

1. **Our own height grid**, computed in GDScript when a town loads.
2. The Terrain3D add-on: support for our Godot version isn't confirmed, and it is made for maps of
   kilometres. Ours is about 100 m wide.
3. A sculpted mesh from Blender: roads, river and house plots would have to be redone by hand after every
   change, and positions in the game would drift away from it.

## Decision

Option 1. `LandField` holds one grid of heights, 0.5 m apart. A town shapes it in this order: broad hills,
two scales of noise, house plots, roads, river, pond, then it joins the coarser far land.

- **One grid, no second formula.** The mesh you see, the `HeightMapShape3D` you walk on, `Land.height()` and
  all plants read the same triangles. Distances to roads and water are baked from the same curves into one
  texture for the ground shader.
- **Roads and rivers are curves** (`LandPath`): a road is level across, climbs at most 8 degrees (9 in England) and has
  soft shoulders; a river falls evenly, with steep outer banks and shallow inner ones.
- **Positions are (x, z).** `Land.place()` gives the height. Without a field the ground is flat, so the
  old look works as before.
- Quest steps name places (`QuestStep.places`); each town says where they are.

## Consequences

- The village's field takes about half a second to compute and needs no baked file.
- The layout is a list of points in `VillageLand`: moving a bend moves the road, its cut, the bridge, the
  plants and the collision together.
- Code that puts something in a town must ask `Land`, never assume `y = 0`.
- Features smaller than 0.5 m (wheel ruts) are drawn by the shader, not the grid.
- The English town uses the same system (`HarbourLand`); what both share is in `TownLand`.
