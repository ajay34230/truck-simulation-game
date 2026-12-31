# Android trial export and acceptance

## Build prerequisites
- Godot 4.8 stable (same tested editor version) and matching official export templates.
- OpenJDK 17 (recommended), Android SDK and platform-tools/build-tools suitable for the Godot version. See [official Godot Android export instructions](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) and [Godot 4.8 release](https://github.com/godotengine/godot/releases/tag/4.8-stable).
- In Editor > Manage Export Templates install the matching templates; configure Java SDK path and Android SDK path in Editor Settings > Export > Android. Create/configure a debug keystore for test builds. Never commit signing keys.
- Run `bash tools/test.sh` then `bash tools/build_android.sh` at the project root. The expected output is `build/TruckSimulationGame-Mountain.apk`. The existing Android Trial preset supports ARM64 and ARMv7, landscape, no Internet permission.
- For a signed test APK, verify using SDK `apksigner verify --verbose --print-certs` and inspect its manifest with `aapt dump badging`; verify both requested ABI libraries in the archive.

## Status
The previous execution host had no Android SDK/export templates/debug signing configuration. A subsequent GitHub Actions build succeeded: [run #2](https://github.com/ajay34230/truck-simulation-game/actions/runs/52708896412). APK signature v2/v3, package ID, minimum Android API 24, and ARM64/ARMv7 ABIs were verified. The runner reported a 54 MiB APK. Real-device performance remains unmeasured. The project passes headless tests; device testing is still pending. Do not replace the APK with a mislabeled ZIP.

## On-device test checklist
- Install APK onto an Android phone, start offline, confirm launch/crash-free operation, orientation and safe area.
- Test all menu actions, touch steering/accelerate/brake together, headlight/horn/camera, restart and recovery.
- Play all four contracts and three trucks, verify no missing roads, grades, parking, pickup, coin/XP and no reward duplication.
- Test Quick Drive and disabling simulation; no career coin reward. Verify resume after backgrounding, corrupted saves and deliberate deletion confirmations.
- Record APK bytes, supported ABIs, model/OS/RAM, graphics settings, 20+ minute peak and steady memory, average and p95/p99 frame times, thermal/battery observations and crashes. Do not claim 30 FPS until measured.

## GitHub Actions milestone build
The repository contains `.github/workflows/android-trial.yml` to run the regression suite, install the official matching Godot templates and Android SDK build components, then export and verify a signed debug APK. It triggers on workflow-file changes and supports manual dispatch from [Actions](https://github.com/ajay34230/truck-simulation-game/actions). The resulting artifact contains the APK, package metadata and SHA-256 report. Build #2 completed successfully and was verified. Artifact retention is seven days.

The workflow uses a fresh temporary debug key per run; future differently signed APKs may require uninstalling the previous trial build (which can remove local game progress). For repeat upgrade testing use a securely maintained dedicated debug key; never commit the keystore. Standard GitHub-hosted runners on this public repository are intended to avoid paid build services.

## v0.3 milestone
The same Android workflow now builds `build/TruckSimulationGame-BeyondRoads.apk` and publishes a verified v0.3 pre-release only after all regression tests and signature/ABI checks succeed. It uses the new independent package ID `com.beyondroads.trucksimulation.trial03` to avoid an incompatible upgrade of the v0.2 APK signed with a different ephemeral key. App data are separate; old v0.2 may remain installed. For a production upgrade path, maintain an owner-controlled persistent signing key outside Git.

## Building where Google's download host cannot be reached (v0.7.0, 2026-12-31)
Ubuntu's own packages are enough for this export, because it does not use Gradle: `apt-get install apksigner aapt zipalign adb`. Godot 4.8 looks for fixed folder names, so make a folder of your own with links: `build-tools/36.1.0` to `/usr/lib/android-sdk/build-tools/debian`, `platform-tools` to `/usr/lib/android-sdk/platform-tools`, and an empty `cmdline-tools/latest`. Point `export/android/android_sdk_path` in the editor settings to it. Java 21 works. The export templates come from the Godot release page; their SHA256 is in the workflow file. The package is 64-bit only since v0.7.0. Copy the private animals in first (`tools/get_private_models.sh`).

## v0.8.0 desert test (2026-12-31)
Built the same way, plus an empty folder `platforms/android-36`, which Godot 4.8 only looks for. 115 MB, 64-bit, no permissions, signed with a test key kept outside Git. Package name ends in `trial08`, so it stands beside v0.7 with its own saves. `exclude_filter` in export_presets.cfg leaves out working files of the realism phase that the game does not load (single surfaces, tree pictures, single canyon views): 50 MB less. When a later region starts to use one of those folders, take it out of the filter. The packed game was unpacked and started once on a computer: desert and forest open, nothing missing.
