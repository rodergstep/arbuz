---
status: building
feature_size: S
route: quick
updated_at: "2026-12-23"
---

# Spec (lite): toys in the world (roadmap step 30)

More play between lessons: things in both towns that answer when he uses them, and teach their word.

## 5. Acceptance criteria

- **AC-01 Puddles.** Every town has some. A click: he runs there and jumps in with a big splash, and Tygrytsa
  jumps after him. Steps splash a little, his own jump and his car splash a lot.
- **AC-02 Swing.** Every town has one. A click: he sits down and swings, holding the ropes. Another click
  pushes him higher. A click elsewhere, the arrows, or 12 s without a push let him off beside it.
- **AC-03 Ball.** A click: he runs to the ball and kicks it; it rolls away. Bumping into it works as before.
- **AC-04 Fun first, then the word.** The first time in a session the learning card comes just after he has
  played (never before). After that a short line names what he does, never over another voice, and two
  lines take turns.
- **AC-05 In nobody's way.** Toys never interrupt a talk, a card or a door; no toy lies on a street or where
  another card opens. They are never a task: nothing waits for him to play.
- **AC-06 Every sentence is shown.** The cards of puddle and swing act out their own sentences.
- **AC-07 Every input.** Mouse, and the big button beside the toy.

Out of scope: seesaw, slide, sandpit; door questions about these words.

## Where it is

`Toys`, `Puddle`, `Swing` (`game/interaction/`), `toy_spots` in each town. Model:
`tools/blender/play_things.py`. Sounds: `tools/sounds/build_toys.py`. Try it without a window:
`tools/check_movement.gd -- --town=ukraine --case=toys`.
