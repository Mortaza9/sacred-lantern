# sacred-lantern

Cozy 2D management game for mobile (Android, iOS first; PC and web later).
Engine: Godot 4.8, language: GDScript (statically typed).

- Full game spec: `docs/SPEC.md` (source of truth for every number and rule)
- Roadmap and milestone checklists: `docs/ROADMAP.md`

## Commands

- Open the editor: `godot --path . --editor`
- Run the game: `godot --path .`
- Re-import assets (headless): `godot --headless --path . --editor --quit`
- Run all tests (GUT): `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`
- Format GDScript: `gdformat scripts tests`
- Lint GDScript: `gdlint scripts tests`

If `godot` is not on PATH, ask the user for the Godot executable path. Never guess it.

## Architecture rules

- Scenes handle one screen each and hold NO lasting state.
- Lasting state lives only in the `GameState` autoload. Saving lives only in `SaveManager`.
  Audio only in `AudioManager`. Store purchases only in `Purchases`.
- Scenes talk to each other through signals and `GameState`, never by reaching into another scene's nodes.
- Every tuning number (speeds, costs, rates, durations) lives in `data/balance.tres`
  (class `Balance` in `scripts/data/balance.gd`). No magic numbers in gameplay code.
- Content (ship types, upgrades, letters, events) is one `.tres` Resource per item in `data/`.
  Adding content must never require a code change.

## Folder layout

```
scenes/<screen>/<name>.tscn + <name>.gd   one folder per screen (title, night, results, day, ui)
scripts/autoload/                         the four singletons
scripts/data/                             Resource classes (ShipType, Upgrade, Letter, Balance)
scripts/rules/                            pure game rules with no nodes, unit-tested
data/                                     .tres content and balance files
art/  audio/                              assets
localization/translations.csv             all player-facing text (keys, en, fr)
tests/                                    GUT tests, test_<thing>.gd
```

## Code style

- Static typing everywhere: `var speed: float = 0.0`, typed function arguments and return types.
- snake_case for files, functions, variables; PascalCase for `class_name`; UPPER_CASE for constants.
- Signals are named in the past tense: `ship_saved`, `night_ended`.
- Keep functions short. Prefer composition (child nodes) over deep inheritance.
- All player-facing text goes through `tr("KEY")` with keys in `localization/translations.csv`
  (English AND French columns). Never hard-code display text.

## Graphics rules (smooth, never pixelated)

- No pixel art. Never set a texture filter to Nearest anywhere.
- Project default canvas texture filter is Linear Mipmap; keep it.
- Base resolution is 1080 x 1920 portrait, stretch mode `canvas_items`, aspect `expand`.
- Art is authored at 2x. Vector props are imported from SVG at the scale they are shown.
- Use `PointLight2D` for the lamp beam and window glows.

## How to work in this repo

1. For any feature bigger than one file, ask the `godot-architect` subagent for a plan first.
2. Implement in small steps. After code changes, run `/run-checks`.
3. Write or update GUT tests for logic (economy, danger meter, saving). Use the `test-writer` subagent.
4. Before suggesting a commit, have the `code-reviewer` subagent review the diff.
5. Tick the matching checkbox in `docs/ROADMAP.md` when a task is done.

## Never

- Edit anything in `addons/` (third-party) or `.godot/` (generated).
- Change numbers in `docs/SPEC.md` without the user's agreement; tune `data/balance.tres` instead.
- Commit or push unless the user asks.
