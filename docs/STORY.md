# Story canon

What the letters have made true in the game's world. `docs/SPEC.md` sets the threads; this file
records each fact once a letter reveals it, so later letters never contradict earlier ones.

The content-writer reads this file before writing a letter and adds to it afterwards. Anything
not written here is still open: ask the user before settling a fact that shapes a thread.

## Threads

| `Letter.thread` | From the spec |
| --- | --- |
| `fisherman` | The fisherman's family |
| `captain` | The grumpy cargo captain, who slowly warms up |
| `previous_keeper` | Clues about the previous keeper, resolved around day 40 |
| `wreck` | A grumpy letter the day after a ship runs aground |

## Established facts

All facts below marked "(proposed, awaiting the user's approval)" were invented by the
content-writer while the user could not be asked. Change or reject them freely; if you do,
update the matching letter in `localization/translations.csv`.

### Fisherman's family

- (proposed, awaiting the user's approval) The fisherman is called Ansel. He fishes before dawn
  and lives in the harbour village, in sight of the lighthouse.
- (proposed, awaiting the user's approval) His daughter is Pia, a little girl. She watches the
  light from the kitchen window and says it winks at her.
- (proposed, awaiting the user's approval) His wife is Marit. She sends bread for the keeper on
  the supply boat.

### Cargo captain

- (proposed, awaiting the user's approval) The captain is called Roke. His ship is the Iron
  Gull (French: le Goéland de fer). It carries salt.
- (proposed, awaiting the user's approval) He starts passing the lighthouse on the night of
  day 4 and dislikes rain and fuss. He grudgingly admits the light is "not the worst" he has met.

### Previous keeper

- (proposed, awaiting the user's approval) The previous keeper signs notes with the initial
  "M." and wrote in pencil. Gender and full name stay unknown.
- (proposed, awaiting the user's approval) The previous keeper hummed to the lamp when it sulked
  in damp weather, and left a note for whoever came next.

### Wrecks

- (proposed, awaiting the user's approval) Crews always get ashore safe after a wreck, wet and
  cross. Failure stays soft.
- (proposed, awaiting the user's approval) Wreck letters come from "the harbour master", who is
  gruff but not cruel. He has no name yet.

## Letters

| Id | Thread | Unlock condition | Facts revealed |
| --- | --- | --- | --- |
| `fisherman_01` | `fisherman` | `day:1` | (proposed) Fisherman is Ansel; daughter Pia watches the light from the kitchen window and says it winks. |
| `previous_keeper_01` | `previous_keeper` | `day:2` | (proposed) A pencilled note behind the lamp's brass plate, signed "M."; the lamp sulks in damp weather, so hum to it; oil is never enough; written for "whoever you are". |
| `wreck_01` | `wreck` | `wrecks:1` | (proposed) Sent by the harbour master; the crew got ashore safe; the harbour master is gruff but encouraging. |
| `captain_01` | `captain` | `day:4` | (proposed) Captain Roke of the Iron Gull carries salt past the rock from this night on; dislikes rain and fuss; the keeper's light is "not the worst" he has met. |
| `fisherman_02` | `fisherman` | `ships_saved:10` | (proposed) Pia chalked the ten ships on the kitchen wall; her mother Marit added a tally of her own and sends a loaf on the supply boat. |
