---
description: Prepares and runs an Android or iOS export of the game and checks it against the store requirements. Use when the user wants to test on a phone or prepare a store build.
argument-hint: "[android|ios] [debug|release]"
disable-model-invocation: true
---

# Export build: $ARGUMENTS

1. Run `/run-checks` first. Do not export with failing tests unless the user says so.
2. Check `export_presets.cfg` exists with a preset for the platform. If not, tell the user to
   create it in Godot (Project > Export > Add...) and install the export templates
   (Editor > Manage Export Templates), then stop. Never invent signing keys or passwords.
3. Android: target SDK must meet Google Play's current requirement (API level 36 for new apps
   in 2026); format AAB for release, APK for quick debug installs; package name
   `com.<yourname>.lighthouse`.
4. iOS: exports an Xcode project; final build and signing happen on a Mac in Xcode.
5. Export headless, for example:
   `godot --headless --path . --export-debug "Android" build/lighthouse-debug.apk`
6. Report the output file, its size (budget: under 200 MB) and how to install it on a phone.
