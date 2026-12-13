---
description: Adds a content item - a ship type, upgrade, letter or random event - as a data .tres file plus its translations, without code changes. Use when the user asks for new ships, upgrades, letters or events.
argument-hint: "[ship|upgrade|letter|event] [details]"
---

# Add content: $ARGUMENTS

1. Find the matching Resource class in `scripts/data/` (`ShipType`, `Upgrade`, `Letter`, ...).
   If the kind of content has no class yet, stop and propose one to the user.
2. Check `docs/SPEC.md` for the item's values. If the item is not in the spec, propose values
   that fit the economy targets and ask before adding.
3. Create the `.tres` in the right folder (`data/ships/`, `data/upgrades/`, `data/letters/`,
   `data/events/`), with an `id` in snake_case that matches the file name.
4. Add every text key to `localization/translations.csv` with English and French
   (ask the **content-writer** subagent for letters and longer text).
5. Run `/run-checks` and confirm the resource loads without errors.
6. Summarize the item in one line with its key numbers.
