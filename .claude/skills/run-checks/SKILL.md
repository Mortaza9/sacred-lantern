---
description: Runs the project checks - GDScript formatting, lint, Godot headless import, compiling every script and the GUT tests - and reports problems. Use after code changes and before any commit.
---

# Run project checks

1. From the project root run `tools/check.sh`. It runs these in order, on `scripts scenes tests
   tools`, and keeps going when one fails: `gdformat --check`, `gdlint`, the headless import,
   a compile of every script (it catches errors in scripts nothing uses yet), and the GUT tests.
   When all of those pass, it exports the Android debug APK (the Android preset in
   `export_presets.cfg`) and copies it to Downloads: the Windows one under WSL. This takes about
   a minute; `SKIP_APK=1` skips it, and `DOWNLOADS_DIR=...` copies it elsewhere.
   It prints one line per check, then each failure with file and line, and where the full logs are.
2. If `gdformat` failed, run `gdformat scripts scenes tests tools` and run the checks again.
3. A check marked SKIPPED means a tool is missing: tell the user which one and how to install it
   (see "Setup" in `README.md`). If `godot` is not on PATH, ask the user for its path and run
   `GODOT=/path/to/godot tools/check.sh`. Never guess the path.

Report as a short table: check, result (pass / fail / skipped), and for failures the first few
error lines with file and line. Then fix the failures in code you just changed; list any others
for the user.

After a change to `data/`, a failure in `tests/test_spec_values.gd` means a number from
`docs/SPEC.md` changed: the user decides whether SPEC changes. A failing content test
(`test_night_schedules.gd`, `test_night_players.gd`) means the data broke a design rule.
`tests/fixtures/README.md` explains the kinds of tests.
