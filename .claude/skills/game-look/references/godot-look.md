# Godot 4.7 look recipes (Forward+, Apple Silicon and Windows)

Values are starting points to tune by capture, not facts.

## Camera

The horizon is on screen only when the downward pitch is under half the vertical FOV.

| Offset (y, z) | Pitch | FOV | In frame |
|---|---|---|---|
| 11, 9 (original) | 51° | 50 | ground only |
| 8.6, 7.4 (round 4) | 49° | 46 | ground only |
| 3.4, 7.2 (`play`, on `graphics-upgrade`) | 15° | 56 | horizon and sky: start here |

`PlayCamera.PRESETS` holds the values; `ARBUZ_CAM` switches them. After lowering it, check:
- clicks near the horizon: `PointerInput._raycast` can hit very distant ground or nothing. Clamp
  the target to the walkable area so every click still does something sensible;
- trees between camera and hero: fade by distance (pixel dither) or keep them out of the corridor;
- click areas shrink with distance: keep pick areas at least as large on screen as `target.min`.

## Materials

- Real surfaces use `ORMMaterial3D` or `StandardMaterial3D`: albedo, normal
  (`normal_enabled = true`, or it is silently ignored), ORM. Metallic is 0 or 1.
- Keep imported materials. `ModelPainter.paint()` must skip a surface that brings its own maps.
- "Looks like plastic" means uniform roughness: vary it, and check highlights at a grazing angle.
- Ground: one shader blending 3–4 tiling sets (grass, soil, path, leaf litter) by mask and
  height; break tiling with two scales and slow macro colour variation. World-space triplanar for
  cliffs and banks. Roads are a blended mask with ruts and grass creeping in, never a box.
- Leaves and grass: alpha scissor, alpha-to-coverage with MSAA, `BACKLIGHT` for sun through
  leaves, normals bent toward the crown's outside, wind from world position.
- Fur: albedo with strand detail, normal map, high roughness, soft rim; shell layers only for
  Tygrytsa's cheeks and tail tip. Skin: `subsurface_scattering_enabled`, low strength.
- Share materials; vary with instance uniforms, not copies.

## Light

1. Tonemapper first: `TONE_MAPPER_AGX`; then exposure; only then light energy.
2. Sky: an HDRI panorama (or the sky shader) as background, ambient **and** reflection source.
   A flat ambient colour is what makes a scene look like a model viewer.
3. Sun 25–40° high, from the side of the play camera so shadows show form.
   `SHADOW_PARALLEL_4_SPLITS`, max distance ≤ 80 m, blend splits, small angular size.
4. Bounce: SDFGI for the outdoor towns (Forward+ only). Paper-thin walls leak light. Static
   meshes `GI_MODE_STATIC`; characters and the car `GI_MODE_DYNAMIC`.
5. SSAO for contact, radius ~1 m, restrained. SSIL only if SDFGI is off or too weak.
6. `ReflectionProbe` (`UPDATE_ONCE`) by the river and shop windows; SSR alone loses what is off screen.

## Depth and density

- Three layers in every view: foreground framing, play space, far silhouettes (hills, tree line).
- Scatter by rule, not evenly: clumps, slope, near walls and fences, nothing on paths. Hide every
  wall-to-ground joint with grass, stones or soil.
- `MultiMeshInstance3D` in chunks with `visibility_range_*`; mesh LOD on imports; no shadows from
  grass.

## Effects, last and quiet

Light volumetric fog for shafts; aerial haze matched to the horizon; glow threshold above 1 so
only real highlights bloom; depth of field off in play (it hides things he should find). Dust,
pollen, chimney smoke, leaves: a few each. If an effect is noticed before the subject, halve it.

## Water

Normal maps scrolling in two directions, depth colour and shoreline foam from the depth texture,
Fresnel reflection, roughness ~0.05–0.15, wet darker banks, reeds and stones at the edge.

## Speed

Vsync off in the capture run and read frame time. Test in this order: shadows, SDFGI, volumetric
fog, grass overdraw. The budget is 16.6 ms on the M4 with a busy view and the car moving.
`rendering/anti_aliasing`: MSAA 2–4× plus the roughness limiter; try TAA only if still shimmering
and check for ghosting behind the car.

## Common failures

| Seen | Check |
|---|---|
| Dark or brown | exposure and sky ambient before raising the sun; a grading ramp crushing mid-tones |
| Washed out | glow threshold, fog density, linear tonemapper |
| Floating objects | contact shadows, SSAO, grass at the base, origin at ground level |
| Black mesh | flipped normals, no ambient, missing tangents for the normal map |
| Shimmer when moving | mipmaps, roughness limiter, normal strength at distance |
| Second environment ignored | only the first `WorldEnvironment` in a world counts |
