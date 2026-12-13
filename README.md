# sacred-lantern

A cozy 2D game about guiding ships with a lighthouse beam. Godot 4.7, GDScript.
Android and iOS first, then PC and web.

## Quick start

1. Install Godot 4.7 (as `~/.local/bin/godot`), Git, pipx and gdtoolkit (`pipx install "gdtoolkit==4.*"`).
   Full Linux steps are in the "Claude Code setup" tab of the spec doc.
2. Open this folder in Godot once so it imports everything.
3. Install the GUT addon into `addons/gut/` (AssetLib: search "GUT", or download from its GitHub releases).
4. In a terminal in this folder, run `claude`.
5. Type `/milestone 1` to start building the prototype.

## What's inside

| Path | What it is |
| --- | --- |
| `CLAUDE.md` | Project rules Claude Code reads every session |
| `docs/SPEC.md` | The game spec, with every starting number |
| `docs/ROADMAP.md` | Milestones and checklists |
| `.claude/agents/` | Subagents: architect, programmer, reviewer, tests, balance, writer |
| `.claude/skills/` | Skills: `/milestone`, `/run-checks`, `/new-scene`, `/add-content`, `/export-build` |
| `.claude/settings.json` | Permissions and the auto-format hook |
| `scripts/autoload/` | GameState, SaveManager, AudioManager, Purchases |
| `scripts/data/` | Resource classes for balance and content |
| `tests/` | GUT tests |
