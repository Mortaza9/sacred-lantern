---
description: Creates a new Godot scene and its script following the project conventions (folder per screen, typed script, signals, tr() text). Use when adding a new screen, panel or game object.
argument-hint: "[scene-name] [short purpose]"
---

# Create a new scene: $ARGUMENTS

1. Pick the folder: `scenes/<screen>/` (title, night, results, day, ui). Name files in snake_case:
   `<name>.tscn` and `<name>.gd` side by side.
2. Write the script first:
   - `extends` the root node type; add `class_name` only if other scripts need the type;
   - a `##` doc comment saying what the scene does;
   - typed `@export` vars for anything a designer may tune; numbers from `Balance` where they are game rules;
   - `@onready` typed node references;
   - signals in the past tense.
3. Write the `.tscn` with the minimal node tree and attach the script. Keep `.tscn` files simple;
   build complex or repeated children from code.
4. All visible text uses `tr("KEY")`; add the keys to `localization/translations.csv` (en, fr).
5. UI: anchors and containers so it fits any phone from 9:16 to 9:21 and tablets; buttons
   at least 48 dp; respect safe areas.
6. Run `/run-checks`. Tell the user how to open and try the scene.
