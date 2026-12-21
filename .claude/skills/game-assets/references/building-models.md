# Building our own models: characters, hata, trees

For what no CC0 pack provides. The rule behind every gate: **silhouette before form, form before
detail, topology before texture.** Most wasted work is detail added on wrong proportions.
Evidence is a rendered picture next to the reference, not a belief that it should be fine.

## 1. Brief and reference

Write `build/art/<name>/brief.md` before opening Blender: real size, 8–15 measured proportions,
parts and what each attaches to, the 3–5 features that make it readable from the play camera,
material per part (with roughness range), what moves and around which pivot, and what is guessed.
Use real photos for buildings, plants and cloth, and front/side/back sketches of our own design
for characters. References guide style and construction; never copy someone's character.

## 2. One scale for everything

One calibration file, 1 unit = 1 m, origin at ground contact: the boy (1.0 m), Tygrytsa, a door,
a fence, the car. Each new asset is checked there beside them before it goes to the game.

## 3. Gates

| Gate | Show | Pass when |
|---|---|---|
| Blockout | flat silhouette and clay, front/side/three-quarter and play-camera size | recognised from the silhouette; proportions within 5% of the brief |
| Forms | clay turntable, face and hand close-ups | within 2%; silhouette unchanged; nothing floats or interpenetrates |
| Topology | wireframe | loops at joints, eyes and mouth; budget met; LODs keep the outline |
| Material | turntable under a moving light, greyscale | each material recognisable; no white outline on every edge; no baked light |
| Movement | extreme poses and the walk, rendered | no tearing, no collapsing joints, feet on the ground |
| Export | re-import into an empty file | same size, names, maps, clips |

Write mismatches as numbers ("head 12% too tall"), fix the constant in the script, rebuild,
render again. Never move on because a step has taken long.

## Characters

- One continuous skinned body with loops at shoulders, elbows, hips and knees. Clothes are
  separate pieces with thickness and real overlap. Don't join spheres.
- Child-friendly: 3.5–4.5 heads tall, large but not huge eyes, eyelids, soft cheeks, a small
  asymmetry in the smile. Check that the face is warm at rest, not only when smiling.
- Hair and cheek fur: big flowing clumps first, cards second, stray strands last. Vary card width.
- Rig: at most four influences per vertex; rigid things follow one bone. Clips needed: idle,
  walk, point, celebrate, sit in the car.

## Hata and other houses

Build it the way it is built: foundation, plastered walls that lean slightly and have thickness,
deep window reveals, frames, painted shutters, a thick thatch roof with a cut lower edge and a
ridge, eaves that shade the wall. Straight verticals, but no perfect edges. Door about 2.1 m,
sill about 0.9 m. Clutter at the base (bench, bucket, flowers) hides the ground joint.

## Trees

Trunk and main branches as mesh; twigs as cards from one leaf atlas; crown built from clumps with
gaps where sky shows, never one ball. Vertex colour for wind: 0 at the trunk, 1 at the tips.
LODs keep the crown outline; far trees are impostors.
