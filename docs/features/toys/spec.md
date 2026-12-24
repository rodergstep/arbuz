---
status: building
feature_size: S
route: quick
updated_at: "2026-12-24"
---

# Spec (lite): toys in the world (roadmap step 30)

More play between lessons: things in both towns that answer when he uses them, and teach their word.

## 5. Acceptance criteria

- **AC-01 Puddles.** Every town has some. A click: he runs there and jumps in with a big splash, and Tygrytsa
  jumps after him. Steps splash a little, his own jump and his car splash a lot.
- **AC-02 Swing.** Every town has one. A click: he sits down and swings, holding the ropes. Another click
  pushes him higher. A click elsewhere, the arrows, or 12 s without a push let him off beside it.
- **AC-03 Ball.** A click: he runs to the ball and kicks it; it rolls away. Bumping into it works as before.
- **AC-08 Push-along duck.** England has one, on the sandy path beside the toy shop. A click: he goes behind it
  and pushes it along the path; the wheels turn and the wings flap. At the end it hops round, and the next
  click lets him pull it back on its cord. A click elsewhere or the arrows let him go at once, and so does
  somebody who stands in the way for 2 s. He and the duck are seen from the side, Tygrytsa keeps to the far
  side, or goes ahead of him when she is on the near side as he begins to pull,
  and the camera stays there on the way back.
- **AC-09 Verbs.** Pushing teaches "push", pulling teaches "pull". Of a verb the card says "I can push!", never
  "This is a push".
- **AC-04 Fun first, then the word.** The first time in a session the learning card comes just after he has
  played (never before). After that a short line names what he does, never over another voice, and two
  lines take turns.
- **AC-05 In nobody's way.** Toys never interrupt a talk, a card or a door; no toy lies on a street or where
  another card opens. They are never a task: nothing waits for him to play.
- **AC-06 Every sentence is shown.** The cards of puddle, swing, push and pull act out their own sentences.
- **AC-07 Every input.** Mouse, and the big button beside the toy.

Out of scope: seesaw, slide, sandpit; door questions about these words.

## Where it is

`Toys`, `Puddle`, `Swing`, `PushDuck` (`game/interaction/`), `toy_spots` in each town. Model:
`tools/blender/play_things.py`; the duck: `tools/blender/build_push_duck.py`, from the parts in
`tools/blender/push_duck/` (exported from the drawings of a real toy). Sounds: `tools/sounds/build_toys.py`. Try it without a window:
`tools/check_movement.gd -- --town=ukraine --case=toys`.
