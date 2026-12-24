# Contract: card scenes (`content/words/scenes.csv`)

While a learning card speaks an example sentence, its picture acts the sentence out as a small
looping scene (`CardStage`, `game/ui/card_stage.gd`). A sentence without a row keeps the live
picture of the thing in the world.

| Column | Meaning |
|---|---|
| `sentence` | exactly as in `words.csv` `examples_en` (the first two of each word are spoken) |
| `ground` | `grass` · `river` (water along z, under a bridge along x) · `road` (along x) · `sea` · `town` · `farm` · `kitchen` · `night` |
| `actors` | `;`-separated, each `thing action x z [more]` |
| `zoom` | camera distance factor (1 = default; bigger for big things). With the new characters on, a card with one animal that only stands or speaks uses `CardStage.ALONE` instead: closer, and turned a little. In the new look the camera then looks up, and if needed steps back, until nothing that plays a part is cut off at the top (`CardStage._fit`) |

**Things** are names for `Props.make()` (`game/art/props.gd`): a model in `assets/models/<name>.glb`
wins (aliases: car, house, shop, toymaker, clockmaker), otherwise a built shape: apple, egg,
milk, flour, cake, bread, cup, table, ball, toy, letter, door, clock, flower, bridge, boat, bus,
puddle, swing, push_duck, sun, cloud, moon, dog, cat, lion, hen, bird, balloon_<colour>, a number word.

**Actions:** `stand`; `move x2 z2 [speed]` (walkers bob; over a bridge they follow the deck);
`swim x2 z2 [speed]`; `kick x2 z2 [speed]` (bounces away); `arrive x2 z2 [speed]` (stops at the
end); `say Text…` (hops, speech bubble); `wave`; `grow`; `count n` (n copies pop in one by one);
`fly` (rises); `spin`; `float height`; `eat` (gets smaller bite by bite); `glow` (a lamp's light);
`open` (a door's `Leaf` swings); `splash` (jumps into the `puddle` in the scene, again and again); `ride` (sits on the `swing` before it
in the list and swings); `push x z speed` and `pull x z speed` (rolls the `push_duck` before it in the list from
where that stands to `x z`, from behind or on its cord); `tick` (a clock's `Hand` moves); `wear height [on_head]` (a hat on the head of the person before it in the
list, `on_head` above its middle, 0.42 by itself; `height` when nobody stands there to wear it). `stand`, `grow` and `spin` take an optional height, `arrive` and
`move` a fourth number: how high the thing is carried. A car that arrives where a `ferry stand`s drives
up onto its deck.

**From the first moment:** when the word's thing does not stand where the card looks (a door, a person or
a basket teaches it), the card opens with the scene of its first sentence instead of the live picture
(`LearningCard._is_there`).
