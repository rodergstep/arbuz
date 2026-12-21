---
status: accepted
date: 2026-12-21
supersedes: the renderer choice in 0001
---

# Forward+ renderer and physically based materials

## Context

The Compatibility renderer and one shared toon shader were chosen so the game could run on an Intel
MacBook. The parent dropped Intel support on 2026-12-21 and asked for a much richer, realistic
look. Four rounds of effects and extra model detail on top of the toon shader did not reach it: the
shader has no roughness, reflections or normal maps, and models were built from primitives.

## Decision

- Forward+ renderer; Apple Silicon and Windows are the only targets.
- Physically based materials, scanned CC0 textures and authored CC0 models are the default. Own
  Blender work is kept for the characters and story objects.
- Stay in Godot. Paid assets only with the parent's yes.

## Consequences

- Better light, reflections and material detail; 60 fps on the M4 becomes the budget.
- The game grows in size, and every asset needs a licence record.
- Old and new styles must not stay mixed in a finished view, so areas are converted one at a time.
- Intel Macs can no longer run the game.
