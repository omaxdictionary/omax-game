# Building the Android APK

Everything here runs headless; no editor window needed.

## One-time setup

1. Godot 4.5 stable (`Godot_v4.5-stable_linux.x86_64`) plus the export templates
   installed in `~/.local/share/godot/export_templates/4.5.stable/`
   (`android_debug.apk`, `android_release.apk`, `version.txt`).
2. JDK 17.
3. Android SDK with `build-tools/34.0.0` (`apksigner`, `zipalign`),
   `platform-tools` (`adb`) and `platforms/android-34` (`android.jar`).
4. Editor settings (`~/.config/godot/editor_settings-4.5.tres`):
   `export/android/android_sdk_path`, `export/android/java_sdk_path`,
   `export/android/debug_keystore`, `export/android/debug_keystore_user`,
   `export/android/debug_keystore_pass`.

The keystore lives outside the repo on purpose. In `export_presets.cfg`, add
these three lines under `[preset.0.options]` for a release export, pointing at
your own keystore:

    keystore/release="/path/to/release.keystore"
    keystore/release_user="your-alias"
    keystore/release_password="your-password"

## Export

    godot --headless --path . --export-release "Android" out.apk

arm64-v8a only, so the APK stays under the 25 MB Drive upload limit. Re-enable
`architectures/armeabi-v7a` for 32-bit devices, at the cost of size.

## Test without a device

    godot --headless --path . -- selftest        # automated pass/fail
    godot --path . -- capture                    # writes screenshots

    godot --headless --path . --export-pack "Android" slice.pck
    godot --headless --main-pack slice.pck -- selftest   # tests the shipped data

## Gotcha

`rendering/textures/vram_compression/import_etc2_astc=true` must stay in
`project.godot`. Without it Godot refuses every Android export with an empty
error message.
