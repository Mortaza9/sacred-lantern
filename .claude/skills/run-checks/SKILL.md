---
description: Runs the project checks - GDScript formatting, lint, Godot headless import and the GUT tests - and reports problems. Use after code changes and before any commit.
---

# Run project checks

Run these in order from the project root and keep going even if one fails:

1. `gdformat --check scripts tests` (if it reports files, run `gdformat scripts tests` to fix them)
2. `gdlint scripts tests`
3. `godot --headless --path . --editor --quit` and look for `ERROR` or `SCRIPT ERROR` lines
4. `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`

If a tool is missing (`gdformat`, `gdlint`, `godot`, or `addons/gut`), say which one and how to
install it (see the setup guide), and run the rest.

Report as a short table: check, result (pass / fail / skipped), and for failures the first
few error lines with file and line. Then fix the failures if they are in code you just changed;
otherwise list them for the user.
