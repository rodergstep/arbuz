---
status: building
feature_size: M
route: quick
updated_at: "2026-12-23"
---

# Spec (lite) — The journey map (roadmap step 20, part 2)

He sees how far he has come and what is next: a play mat in a wooden tray with the game's own houses
as toys, joined by one road: his village, the bakery, the toy shop, the farm, the clock tower, the party.

## 5. Acceptance criteria

- **AC-01 Places light up.** Finished: painted, with a gold star. Next: painted, with the light he
  follows in the world. Ahead: bare wood. Star, light and paint differ in shape, not only in colour.
- **AC-02 The reward is seen.** After a chapter, when the voices are quiet, the map opens by itself: the
  star lands, the road is sewn on to the next place, and that one gets its colours. Each star lands once
  (`star:<place>` in the save); stars from before the map existed land the first time he sees it.
- **AC-03 One thing to do.** Tygrytsa says where to go; he clicks the light, his own car (in the paint he
  chose) drives there, and the next chapter starts. A click before the show is over works too.
- **AC-04 Every place answers.** A finished one hops and says its name, one ahead shakes and says "We will
  see soon!". Neither leads away: chapters are not replayed from the map.
- **AC-05 Never stuck.** After 15 s and 25 s without an answer Tygrytsa says it again and the light grows;
  after 35 s the car drives by itself.
- **AC-06 Always there.** A map button in the top left corner opens it in both towns; a cross in the same
  place closes it. The game waits behind it. Mouse, arrows and the action button all work.
- **AC-07 On arrival.** Coming off the ferry, the map shows the village's star before the first English chapter.
  With the title screen, Play opens it too, once something is finished.

Out of scope: playing a finished chapter again, going back to the village, Spain.

## Where it is

`Journey` (places, what is finished), `JourneyMap` with `MapPlace`, `MapRoad`, `MapCar` (`game/ui/`),
`Town.show_journey()`. Pictures: `tools/blender/render_map.py`. Try it in seconds, without a town:
`tools/capture_map.gd` (`--check` plays it).
