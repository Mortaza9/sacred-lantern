---
description: Installs the Android debug build on a connected phone, starts it, collects errors and the frame rate from the phone's log, and records the results. Use after /export-build android debug, for the roadmap's checks on a real phone.
argument-hint: "[apk path, default the Android preset's export_path]"
disable-model-invocation: true
---

# Device test: $ARGUMENTS

1. Find adb: `adb` if it is on PATH, otherwise `~/Android/Sdk/platform-tools/adb` (the SDK that
   the Godot editor settings point to). Below, `adb` means whichever one you found.
2. Read the Android preset in `export_presets.cfg`: the APK is its `export_path` (unless an
   argument names another), the package is its `package/unique_name`.
3. `adb devices` must list exactly one phone as `device`. If it does not:
   - from WSL, a phone on USB is usually not visible. Ask the user to turn on Developer options >
     Wireless debugging on the phone and to give you the address and pairing code from
     "Pair device with pairing code"; then run `adb pair <ip>:<pairing port> <code>` and
     `adb connect <ip>:<port>` (the port shown on the Wireless debugging screen);
   - `unauthorized` means the user must accept the prompt on the phone.
4. Install: `adb install -r <apk>`.
5. Clear the log and start the game:
   `adb logcat -c`, then `adb shell monkey -p <package> -c android.intent.category.LAUNCHER 1`.
   Ask the user to play a full night, then to tell you when they are done.
6. Read the log once: `adb logcat -d -s godot:V AndroidRuntime:E`.
   - Report every `ERROR`, `SCRIPT ERROR` and crash, with the script and line it names.
   - Frame rate: the `Project FPS: <n> (<ms> mspf)` lines, one a second. Report the lowest,
     the typical value and when it dropped. Below 60 on the night needs looking into (budget:
     60 fps on a 3 GB RAM phone). No such lines means the build lacks `--print-fps`: see
     `/export-build`.
7. Ask the user what they saw: aiming and the lamp tap, whether ships and rocks were easy to
   read, whether the HUD fit the screen, sound and vibration.
8. Add a row to the device table in `docs/PLAYTESTS.md`: date, phone, Android version, RAM,
   FPS (lowest and typical), errors, what the user noticed. Tick a roadmap item only when the
   user confirms it.
