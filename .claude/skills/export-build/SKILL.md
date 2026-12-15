---
description: Prepares and runs an Android or iOS export of the game and checks it against the store requirements. Use when the user wants to test on a phone or prepare a store build.
argument-hint: "[android|ios] [debug|release]"
disable-model-invocation: true
---

# Export build: $ARGUMENTS

1. Run `/run-checks` first. Do not export with failing checks unless the user says so.
2. Read `export_presets.cfg` and use the preset whose `platform` matches. Take its `name`,
   `export_path` and `package/unique_name` from there; never hard-code them. If there is no
   preset for the platform, tell the user to create it in Godot (Project > Export > Add...) and
   to install the export templates (Editor > Manage Export Templates), then stop.
   Never invent signing keys or passwords.
3. Android debug (for `/device-test`): an APK signed with the debug keystore from the Godot
   editor settings. So that the phone logs its frame rate, the preset's `command_line/extra_args`
   should contain `--print-fps`; if it does not, ask the user before adding it.
   `godot --headless --path . --export-debug "<preset name>" <export_path>`
4. Android release, a store build. Check each point and stop on any that fails:
   - `package/unique_name` must not start with `com.example`: Google Play rejects it, and the
     name can never change after the first upload. The user chooses it;
   - `command_line/extra_args` must not contain `--print-fps`;
   - Google Play needs an AAB, which needs Godot's Gradle build
     (`gradle_build/use_gradle_build` and `gradle_build/export_format`), set up by the user in
     Godot (Project > Install Android Build Template);
   - `version/code` must be higher than in any build already uploaded; set `version/name`;
   - the target SDK must meet Google Play's current requirement, which rises every year: check
     it rather than trusting an old number;
   - signing: the user keeps the release keystore outside the repo and provides it through
     `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and
     `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Never write any of them into the repo.
   `godot --headless --path . --export-release "<preset name>" build/<name>.aab`
5. iOS: exports an Xcode project; the final build and signing happen on a Mac in Xcode.
6. Report the output file and its size (budget: under 200 MB download). For a debug APK, offer
   `/device-test` to install it on a phone, read its log and check the frame rate.
