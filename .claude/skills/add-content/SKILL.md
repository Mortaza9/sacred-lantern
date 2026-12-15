---
description: Adds a content item - a ship type, upgrade, letter, night or random event - as a data .tres file plus its translations, without code changes. Use when the user asks for new ships, upgrades, letters, nights or events.
argument-hint: "[ship|upgrade|letter|night|event] [details]"
---

# Add content: $ARGUMENTS

1. Find the matching Resource class in `scripts/data/`: `ShipType` (with a `ShipLook`),
   `Upgrade`, `Letter`, `NightSchedule` (with `RockData` and `ShipSpawn`). If the kind of content
   has no class yet (events have none so far), stop and propose one to the user.
2. If the item needs a behaviour the game does not have, it is a feature, not content: stop and
   plan it with the **godot-architect** subagent. In the spec, the smuggler (scared off by the
   light) and the ghost ship (visible only in the beam) are such cases.
3. Check `docs/SPEC.md` for the item's values. If the item is not in the spec, propose values
   that fit the economy targets and ask before adding.
4. Create the `.tres` in the right folder, with an `id` in snake_case that matches the file name:
   - ship: `data/ships/<id>.tres` plus its 3D design `data/ships/looks/<id>_look.tres`
     (start from the closest existing look);
   - upgrade: `data/upgrades/`; letter: `data/letters/`; event: `data/events/`;
   - night: `data/nights/night_<id>.tres`. Every route must pass close enough to a rock that an
     unlit ship wrecks; `tests/test_night_schedules.gd` checks this and the other route rules.
5. Add every text key to `localization/translations.csv` with English and French. Ask the
   **content-writer** subagent for letters and longer text; it also records letters in
   `docs/STORY.md`.
6. Run `/run-checks` and confirm the resource loads without errors. `tests/test_ship_meshes.gd`
   checks every ship type's 3D design. If the spec gives the item's numbers, add them to
   `tests/test_spec_values.gd`.
7. Summarize the item in one line with its key numbers.
