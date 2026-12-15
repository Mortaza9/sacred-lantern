# sacred-lantern

Cozy management game for mobile, with a 3D night scene seen from a fixed tilted camera (Android, iOS first; PC and web later).
Engine: Godot 4.8, language: GDScript (statically typed).

- Full game spec: `docs/SPEC.md` (source of truth for every number and rule)
- Roadmap and milestone checklists: `docs/ROADMAP.md`
- Story canon for letters: `docs/STORY.md`; playtest and phone results: `docs/PLAYTESTS.md`

## Commands

- Run every check (format, lint, import, compile, tests), then build the debug APK into
  Downloads: `tools/check.sh` (`SKIP_APK=1` to skip the APK)
- Open the editor: `godot --path . --editor`
- Run the game: `godot --path .`
- Re-import assets (headless): `godot --headless --path . --import`
- Run all tests (GUT): `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`
- Format GDScript: `gdformat scripts scenes tests tools`
- Lint GDScript: `gdlint scripts scenes tests tools`

If `godot` is not on PATH, ask the user for the Godot executable path. Never guess it.

## Architecture rules

- Scenes handle one screen each and hold NO lasting state.
- Lasting state lives only in the `GameState` autoload. Saving lives only in `SaveManager`.
  Audio only in `AudioManager`. Store purchases only in `Purchases`.
- Scenes talk to each other through signals and `GameState`, never by reaching into another scene's nodes.
- Every tuning number (speeds, costs, rates, durations) lives in `data/balance.tres`
  (class `Balance` in `scripts/data/balance.gd`). No magic numbers in gameplay code.
- Content (ship types and their looks, nights, upgrades, letters, events) is one `.tres`
  Resource per item in `data/`.
  Adding content must never require a code change.

## Folder layout

```
scenes/<screen>/<name>.tscn + <name>.gd   one folder per screen (title, night, results, day, ui)
scripts/autoload/                         the four singletons
scripts/data/                             Resource classes (Balance, Visuals, ShipType, ShipLook, NightSchedule, ...)
scripts/rules/                            pure game rules with no nodes, unit-tested
scripts/meshes/                           3D models built in code
data/                                     balance.tres, visuals.tres; content in ships/ (+ looks/), nights/, upgrades/, letters/, events/
art/  audio/                              assets (shaders in art/shaders/)
localization/translations.csv             all player-facing text (keys, en, fr)
tests/                                    GUT tests, test_<thing>.gd; frozen test inputs in tests/fixtures/
tools/                                    check.sh and other developer scripts (not exported)
docs/                                     SPEC, ROADMAP, STORY, PLAYTESTS
```

## Code style

- Static typing everywhere: `var speed: float = 0.0`, typed function arguments and return types.
- snake_case for files, functions, variables; PascalCase for `class_name`; UPPER_CASE for constants.
- Signals are named in the past tense: `ship_saved`, `night_ended`.
- Keep functions short. Prefer composition (child nodes) over deep inheritance.
- All player-facing text goes through `tr("KEY")` with keys in `localization/translations.csv`
  (English AND French columns). Never hard-code display text.

## Graphics rules (smooth, never pixelated)

- The night is 3D: a fixed perspective `Camera3D` behind the lighthouse, looking out to a
  horizon with sky above. `NightCamera` (pure maths) says what each screen shows and turns
  touches into sea points. The simulation stays 2D in play world pixels and draws nothing;
  `*_view.gd` nodes draw it through `SeaProjection`.
- Models are built in code (`scripts/meshes/`); ship designs are `ShipLook` resources.
- Look-only numbers (colours, light energy, sky) live in `data/visuals.tres`
  (class `Visuals`). Anything that changes play stays in `data/balance.tres`, including the
  camera's pitch, field of view, depth stretch and horizon, as they decide when ships leave.
  Rule of thumb: if changing a number can change an outcome (saved, wrecked, coins, oil), it
  is `Balance`. A few older display numbers (danger ring sizes) still sit in `Balance`; moving
  them is fine within a task that touches them.
- No pixel art. Never set a texture filter to Nearest anywhere.
- Project default canvas texture filter is Linear Mipmap; keep it.
- Base resolution is 1080 x 1920 portrait, stretch mode `canvas_items`, aspect `expand`.
- Art is authored at 2x. Vector props are imported from SVG at the scale they are shown.
- Night lights: one `SpotLight3D` beam and at most 6 small lights. Windows and lanterns are
  glowing surfaces and halo quads, not lights. No shadows.

## How to work in this repo

1. For any feature bigger than one file, ask the `godot-architect` subagent for a plan first.
2. Implement in small steps. After code changes, run `/run-checks`. After a change you can see,
   run `/snapshot` and look at the frame.
3. Write or update GUT tests for logic (economy, danger meter, saving). Use the `test-writer`
   subagent. Logic tests read `tests/fixtures/`, never `data/` (see `tests/fixtures/README.md`).
4. Before suggesting a commit, have the `code-reviewer` subagent review the diff.
5. Tick the matching checkbox in `docs/ROADMAP.md` when a task is done. Items that need a phone
   or testers are ticked only when the user confirms them (`/device-test`, `docs/PLAYTESTS.md`).

## Never

- Edit anything in `addons/` (third-party) or `.godot/` (generated).
- Change numbers in `docs/SPEC.md` without the user's agreement; tune `data/balance.tres` instead.
  A tune that moves away from a SPEC number fails `tests/test_spec_values.gd`: show the user,
  who either agrees the SPEC change or keeps the old number.
- Commit unless the user asks. Pushing is blocked in `.claude/settings.json`; the user pushes.
