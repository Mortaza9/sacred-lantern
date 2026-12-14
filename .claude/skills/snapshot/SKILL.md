---
description: Renders a few seconds of a scene to PNG frames with Godot's movie mode, then looks at them to check what a change looks like - camera, readability, light, colours, HUD. Use after a visual change, or when the user asks how something looks.
argument-hint: "[scene path, default the night] [seconds, default 9]"
---

# Snapshot: $ARGUMENTS

1. Settle what to render from the arguments:
   - scene: default `res://scenes/night/night.tscn`, which plays the day-1 night on its own;
   - seconds of game time: default 9. The first ship appears at 5 s and takes a few more
     seconds to sail into view.
2. Render. The folder must exist first (Godot crashes otherwise) and must be outside the
   project (Godot would import PNGs inside it). Run these commands one at a time:
   - `rm -rf /tmp/sacred-lantern-snapshot`
   - `mkdir -p /tmp/sacred-lantern-snapshot`
   - `godot --path . --fixed-fps 10 --quit-after <seconds x 10> --write-movie /tmp/sacred-lantern-snapshot/frame.png <scene>`

   Keep `--fixed-fps` at 10 or more: Godot runs at most 8 physics steps a frame, so fewer frames
   a second would slow the game down. Each frame is about 0.5 MB.
3. Frames are numbered from 0: `frame00000089.png` is the 90th frame, at 9 s. Look at the last
   frame, and at one or two earlier ones if the change moves. Read only the frames you need.
4. Report what you see against the intent of the change and the graphics rules in `CLAUDE.md`:
   whether ships, rocks, the beam and danger rings are easy to read, whether glows and colours
   are right, whether the HUD sits inside the screen, and whether anything looks pixelated.
5. Run `rm -rf /tmp/sacred-lantern-snapshot` when done.

Limits:

- It needs a display; on WSL, WSLg provides one. `--headless` renders nothing.
- The frame is always 540 x 960 (9:16), the project's window size.
- It uses the computer's renderer, so it shows how the game looks, not how fast it runs on a
  phone: use `/device-test` for that.
- It cannot tap or drag: the scene plays on its own, with the beam where it starts.
