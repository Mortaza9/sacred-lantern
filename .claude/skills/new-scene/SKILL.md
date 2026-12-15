---
description: Creates a new Godot scene and its script following the project conventions (folder per screen, typed script, signals, tr() text, and for the night a 2D simulation node with a 3D view). Use when adding a new screen, panel or game object.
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
4. An object in the night (a buoy, a weather effect, a new kind of ship) comes in two parts.
   Follow `scenes/night/rock.gd` and `rock_view.gd`:
   - the simulation node: 2D, in play world pixels, draws nothing, and has a
     `setup(..., projection: SeaProjection = null)`;
   - its view, `<name>_view.gd` (`Node3D`), which `setup()` adds as a child only when given a
     projection. It reads the simulation and never changes it. Build its model in
     `scripts/meshes/` and put its look-only numbers in `Visuals`.
5. All visible text uses `tr("KEY")`; add the keys to `localization/translations.csv` (en, fr).
6. UI: anchors and containers so it fits any phone from 9:16 to 9:21 and tablets; buttons
   at least 48 dp; respect safe areas.
7. Run `/run-checks`, then `/snapshot` on the scene (or on the night, for a night object) and
   look at it. Tell the user how to open and try the scene.
