# Preparing assets in Blender

Run headless: `/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python <script> -- <args>`.
Work on a copy; keep the downloaded original untouched.

## Channels

| Map | Colour space | Goes to |
|---|---|---|
| Base colour, emission | sRGB | Base Color / Emission |
| Roughness, metallic, AO, height, opacity | Non-Color | their own scalar input |
| ORM / ARM | Non-Color | R = AO, G = roughness, B = metallic |
| Normal | Non-Color | Normal Map node; Blender, glTF and Godot use +Y, flip green on DirectX maps |

Don't multiply AO into base colour that will be lit. Base colour carries no baked light. Paint,
wood, stone, cloth and skin are dielectric; only bare metal is metallic. Wear goes where hands,
feet and weather reach, with clean areas between.

## Real relief on a light mesh

Sculpt or displace a high version, unwrap the low version with unique UVs, split UVs at hard
edges, then bake normal, AO and curvature at 512 px as a test. Look at the result: black
patches mean wrong ray distance or flipped normals; dents that look raised mean flipped green.
Then bake at 2K with 16 px margin. Procedural Blender materials don't export; bake them to images.

## Characters

Continuous mesh for head, body and limbs, edge loops at joints, eyes as separate spheres with a
cornea highlight. Fur direction in the texture follows the body. View front, side, back, three-quarter
and a face close-up before export; the face is what he looks at.

## Defects to clear

| Found | Do |
|---|---|
| Overlapping coplanar faces | remove the duplicate or give a real offset (flicker in game) |
| Floating or separated parts (the round 4 red-house roof) | check parent and origin, close the gap |
| Inside-out faces | recalculate, inspect by face orientation |
| Holes, loose geometry, zero-area faces | clean, but keep intended open sheets such as leaves |
| Unapplied or negative scale | apply before baking and export |
| Missing or overlapping UVs | fix; overlaps are fine only for tiled or mirrored parts |

## Look check

Neutral setup: large soft key from the upper side, weak fill, narrow back light, grey floor. Move
the light across the surface: highlights should differ between materials. Check at thumbnail
size, then close. Re-import the exported `.glb` into an empty file: maps, scale, names, animations.
