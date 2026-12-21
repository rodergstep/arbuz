# CC0 shortlist (Poly Haven, ids checked 2026-12-21)

Candidates, not decisions: compare them in the lit test scene first. Get one with
`python3 tools/fetch_cc0.py get textures|models <id>`; find skies with `search hdris <word>`.

| For | Textures |
|---|---|
| Meadow, forest floor | `leafy_grass`, `sparse_grass`, `forest_leaves_02`, `forrest_ground_01` |
| Village road, yard | `dirt_floor`, `brown_mud_dry`, `grass_path_2`, `stony_dirt_path`, `muddy_tracks` |
| Hata walls | `white_rough_plaster`, `clay_plaster`, `worn_plaster_wall`, `blue_plaster_weathered` |
| Hata roof | `thatch_roof_angled`, `reed_roof_04`, `reed_roof_03` |
| England walls, roofs, streets | `red_bricks_02`, `brick_4`, `roof_slates_03`, `cobblestone_floor_08`, `pavement_02` |
| Wood, fences, doors | `weathered_brown_planks`, `wood_planks_grey`, `blue_painted_planks` |
| Bark | `bark_brown_02`, `bark_willow`, `jolcham_oak_bark_01`, `sakura_bark` |
| River bed and bank | `river_small_rocks`, `large_pebbles`, `mud_forest` |
| Clothes, fur base | `rough_linen`, `cotton_jersey`, `denim_fabric`, `curly_teddy_natural` |

| For | Models |
|---|---|
| Grass, flowers | `grass_medium_01`, `grass_medium_02`, `dandelion_01`, `periwinkle_plant`, `celandine_01` |
| Shrubs | `shrub_02`, `shrub_03`, `shrub_04`, `nettle_plant`, `fern_02` |
| Trees | `jacaranda_tree`, `tree_small_02`, `island_tree_02` |
| Stones, stumps | `rock_moss_set_01`, `stone_01`, `boulder_01`, `tree_stump_01` |
| Yard | `wooden_bucket_01`, `wicker_basket_01`, `wooden_barrels_01`, `watering_can_metal_01`, `planter_box_01`, `painted_wooden_bench` |
| Streets | `street_lamp_01`, `street_lamp_02`, `modular_street_seating` |

**Triangle trap:** many listed plants and trees are film density. `tree_small_02` has about 4.7
million polygons, `jacaranda_tree` 312 thousand, `grass_medium_01` 1.6 million. Never import them
raw: take single clumps, decimate leaves by whole card, make LODs, or bake branches to leaf
cards. No village houses or everyday cars turned up in the search, so those need a CC0 base from
elsewhere or our own Blender work with these materials.
