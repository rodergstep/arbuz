# Model credits

Most models are built by `tools/blender/build_models.py` (original work for this game).
These come from free CC0 (public domain) packs, converted by `tools/blender/import_cc0.py`
(one plain colour per face so the game's painted shader can repaint them):

| Model | Source | Licence |
|---|---|---|
| car_hatchback (sedan), car_jeep (suv), car_van (van), tractor | Kenney, Car Kit 3.1, https://kenney.nl/assets/car-kit | CC0 1.0 |
| cow, pig, sheep, dog (Pug) | Quaternius, Farm Animals Pack, https://quaternius.com/packs/farmanimal.html | CC0 1.0 |
| taxi | Kenney, Car Kit 3.1, https://kenney.nl/assets/car-kit | CC0 1.0 |

## Realistic look (2026-12-21)

Scans and sky from Poly Haven, all CC0 1.0 (https://polyhaven.com/license), fetched with
`tools/fetch_cc0.py` on 2026-12-21 and prepared by `tools/prepare_textures.py`:

| In the game | Source | Author, licence |
|---|---|---|
| `materials/meadow` | Leafy Grass, https://polyhaven.com/a/leafy_grass | Charlotte Baglioni, CC0 1.0 |
| `materials/road_dust` | Dirt Floor, https://polyhaven.com/a/dirt_floor | eye-candy.xyz, CC0 1.0 |
| `materials/road_stones` | Brown Mud Dry, https://polyhaven.com/a/brown_mud_dry | Rob Tuytel, CC0 1.0 |
| `materials/whitewash` | Clay Plaster, https://polyhaven.com/a/clay_plaster | Amal Kumar, CC0 1.0 |
| `materials/thatch` | Reed Roof 04, https://polyhaven.com/a/reed_roof_04 | Rob Tuytel, CC0 1.0 |
| `materials/wood` | Brown Planks 03, https://polyhaven.com/a/brown_planks_03 | Rob Tuytel, CC0 1.0 |
| `materials/bark` | Bark Brown 02, https://polyhaven.com/a/bark_brown_02 | Rob Tuytel, CC0 1.0 |
| `materials/brick` | Red Brick 03, https://polyhaven.com/a/red_brick_03 | Rob Tuytel, CC0 1.0 |
| `materials/slate` | Roof Slates 03, https://polyhaven.com/a/roof_slates_03 | Rob Tuytel, CC0 1.0 |
| `materials/asphalt` | Asphalt 04, https://polyhaven.com/a/asphalt_04 | Jenelle van Heerden, Sergej Majboroda, CC0 1.0 |
| `materials/paving` | Concrete Pavement, https://polyhaven.com/a/concrete_pavement | Charlotte Baglioni, CC0 1.0 |
| `materials/ashlar` | Sandstone Blocks 05, https://polyhaven.com/a/sandstone_blocks_05 | Rob Tuytel, CC0 1.0 |
| `materials/leaves` | Island Tree 01, https://polyhaven.com/a/island_tree_01 | Rob Tuytel, Rico Cilliers, CC0 1.0 |
| `sky/village_day.hdr` | Kloofendal 48d Partly Cloudy (Pure Sky), https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky | Greg Zaal, Jarod Guest, CC0 1.0 |
| `models/village/wooden_bucket.glb` | Wooden Bucket 01, https://polyhaven.com/a/wooden_bucket_01 | James Ray Cock, CC0 1.0 |
| `models/village/wicker_basket.glb` | Wicker Basket 01, https://polyhaven.com/a/wicker_basket_01 | Kuutti Siitonen, CC0 1.0 |

The hata, trees, poplar, wattle fence, grass, flowers, the car, hats, paint pots, ball and horns in
`assets/models/village/` are our own work (`tools/blender/build_village.py`; the English shops, bus, post box, phone box, lamp,
café table, planter, kerb, quay, river ferry and its ramp: `tools/blender/build_england.py`; the cow, sheep, pig and
loaf: `tools/blender/farm_animals.py`; the festival balloons, cake, table, flag and pole: `tools/blender/party.py`; the bridges,
boat, gate, well sweep, stork nest, plank door, reeds, bank stones, wheat, pumpkin and yellow flower:
`tools/blender/river_things.py`; the windmill, rail fence, boulders, far wheat, rock outcrops, village barn, shed, cellar, woodpile, cabbages and lily pads: `tools/blender/land_things.py`; the teddy, kite, star, umbrella and teapot: `tools/blender/treasures.py`; the cat, lion and bird: `tools/blender/card_animals.py`; the food,
sun, door, letter, clock, toy train, cup, arrows, newspaper, shoes and the butterfly's body: `tools/blender/card_things.py`), and so is the cloth texture
(`tools/prepare_textures.py`); the bucket and basket there are the scans listed above.

## The English harbour (2026-12-22)

| Files | Source | Licence |
|---|---|---|
| `assets/models/village/`: `crag_*`, `armour_*`, `lighthouse`, `garden_wall`, `border`, `thrift`, `gorse`, `house_cream`, `house_stone`, `town_a` to `town_f`, `hut_*`, `stone_step`, `veg_bed` | our own work: `tools/blender/harbour_models.py`, `town_houses.py`, `build_england.py`; surfaces are the CC0 sets above | own work |

## The boy and Tygrytsa, new models (2026-12-21)

| Files | Source | Licence |
|---|---|---|
| `assets/models/people/*` | our own work: `tools/blender/build_boy.py`, `build_tygrytsa.py`, `build_villager.py`; shapes, clothes, textures and movements are made by those scripts from our own drawings | own work |
| the body underneath | MakeHuman base mesh, targets and default weights (data files of MPFB 2, https://github.com/makehumancommunity/mpfb2), reshaped; none of its code is used or shipped | CC0 1.0 |

## Interface (2026-12-21)

| Files | Source | Licence |
|---|---|---|
| `assets/fonts/nunito/Nunito.ttf` | Nunito Project Authors, google/fonts | SIL OFL 1.1 (`OFL.txt` beside it) |
| `assets/ui/*.png` | our own Blender renders; the wood is the CC0 `materials/wood` set above | own work |
