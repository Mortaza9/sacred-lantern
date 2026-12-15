# sacred-lantern

A cozy game about guiding ships with a lighthouse beam: a low-poly 3D night seen from a tilted
camera, and smooth vector screens by day. Godot 4.8, GDScript.
Android and iOS first, then PC and web.

## Setup

1. Install Godot 4.8 as `~/.local/bin/godot` (or set `GODOT=/path/to/godot` for
   `tools/check.sh`), Git, pipx and gdtoolkit: `pipx install "gdtoolkit==4.*"`.
2. For Android builds: Java 17 and the Android SDK (platform-tools, build-tools and a platform),
   set in Godot under Editor Settings > Export > Android, plus the export templates
   (Editor > Manage Export Templates).
3. Import the project once: open it in Godot, or run `godot --headless --path . --import`.
   GUT 9.7.1, the test framework, is already in `addons/gut/`.
4. Run `tools/check.sh`: every check should pass.
5. In a terminal in this folder, run `claude`, then `/milestone <number>` to work on a milestone.

More detail on the Linux setup is in the "Claude Code setup" tab of the original spec doc.

### Testing on a phone from WSL

A phone on USB is usually not visible inside WSL, so use Android's wireless debugging:
`/device-test` walks through pairing (`adb pair`, then `adb connect`). The SDK's `adb` is in
`~/Android/Sdk/platform-tools/`.

## What's inside

| Path | What it is |
| --- | --- |
| `CLAUDE.md` | Project rules Claude Code reads every session |
| `docs/SPEC.md` | The game spec, with every starting number |
| `docs/ROADMAP.md` | Milestones and checklists |
| `docs/STORY.md` | Story canon: what the letters have revealed |
| `docs/PLAYTESTS.md` | Playtest gates and phone checks |
| `.claude/agents/` | Subagents: architect, programmer, reviewer, tests, balance, writer |
| `.claude/skills/` | Skills: `/milestone`, `/run-checks`, `/new-scene`, `/add-content`, `/snapshot`, `/export-build`, `/device-test`, `/grill-me` |
| `.claude/settings.json` | Permissions and the auto-format hook |
| `tools/check.sh` | Every check in one command: format, lint, import, compile, tests |
| `scripts/autoload/` | GameState, SaveManager, AudioManager, Purchases |
| `scripts/data/` | Resource classes for balance, visuals and content |
| `tests/` | GUT tests; frozen test inputs in `tests/fixtures/` |
