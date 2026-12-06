# BlightScan Android verification — 1 December 2026

## Current status

The working checkout contains the real model and a local-first scan workflow. No new Android APK or AAB was produced. The earlier November builds and device checks in READINESS_STATUS.md describe older software.

## Evidence from this review

| Check | Evidence |
| --- | --- |
| Source comparison | All 15 entries in the supplied offline patch already matched the checkout before edits. The model also matched the separate trained-model ZIP byte for byte. Parsed JSON metadata matched across the two packages. |
| Model binary | 3,906,644 bytes. SHA-256 C52ECE0BD13116013175902B829B00F2F26E60FCE80A6F4C816877F781FE990B. Direct inspection of the TFLite flatbuffer confirmed float32 input [1,224,224,3] and float32 output [1,3]. |
| Pixel pipeline | Four deterministic images (17×31, 48×17, 224×224 and 1×9) compared against an independent NumPy implementation. All 150,528 channel values per fixture matched. A corrupt input was rejected. A JPEG with EXIF orientation 6 produced the expected color ordering and side padding. |
| Formatting | 111 Dart files checked, zero changes. Final check for lib, test and integration_test is recorded in build/format-check.log. |
| Unit and widget suite | 116 tests passed. Ran the test directory against a copy of the final sources with Flutter 3.50.0 and cached dependencies. The diagnostic test package omitted the unavailable native plugin. The real model asset was bundled. Class mapping, missing-loader retry, duplicate prediction handling, local history, missing-result routes and the theme/locale layouts run without native inference. See build/full-suite-review.log. |
| Dependency resolution and analysis | Online dependency resolution failed at pub.dev. The cached packages lacked tflite_flutter. The full native adapter therefore could not be analyzed or compiled. The remaining diagnostics in the isolated analysis concern the missing native package and its types. The diagnostic analyzer output is in build/analysis-review.log. |
| Android builds | Debug and release were attempted. The Gradle wrapper could not acquire the distribution lock in the host Gradle cache. The unresolved native dependency independently blocks both builds. The owner has not provided release signing. |
| Device integration and Python score parity | A native integration test and a TensorFlow reference script were added. The installed Python environment had no TensorFlow/LiteRT runtime and ADB could not start its server and no configured AVD was found. Camera, gallery, airplane-mode inference, restarts, field predictions and end-to-end timing remain unverified. |

## Changes that affect a demonstration

- Continue offline opens the app for a first-time guest. Signing in remains available for account features. A saved scan no longer initiates an automatic photo upload.
- Both result screens recover safely when opened without scan data. Healthy, possible Late Blight and review states share one guidance implementation. Reopening history does not schedule another reminder.
- The scan UI now shows actual analysis and saving stages. Preview brightness is measured from pixels. The previous redundant image-quality pass and simulated progress timer were removed.
- History retains local photo references during cloud merges, serializes concurrent writes and reports storage failures. The status badge, score, search feedback and Urdu wording were revised. A failed delete leaves the row accessible.
- The training export and current fonts were preserved. No mock inference was added. Android accepts an owner-supplied signing configuration. Broad media read permissions were removed in favor of system image selection.
- Account credential trace messages were removed. Firestore ownership rules were reviewed locally. Live backend rules, Cloudinary preset restrictions, account erasure and dependency advisories still need deployment verification.

## Finish on the Android development computer

From the BlightScan folder with pub.dev and Gradle repositories reachable, run these PowerShell commands. Save the newly resolved pubspec.lock with the project.

```powershell
flutter doctor -v
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter build apk --debug
flutter devices
```

The expected debug output after success is `build/app/outputs/flutter-apk/app-debug.apk`. Connect an API 26+ phone with USB debugging enabled. Replace DEVICE_ID with its identifier. For reference scores, use the Python training environment with TensorFlow and NumPy installed.

```powershell
$scores = python tool/reference_scores.py
flutter test integration_test/offline_model_test.dart -d DEVICE_ID "--dart-define=EXPECTED_MODEL_SCORES=$scores"
flutter run -d DEVICE_ID
```

On the phone, turn on airplane mode, start as a guest, try gallery and camera separately and inspect the saved photo after force-stopping and relaunching. Check an actual leaf from each supported class, an unrelated object and a poor-quality image. Record the reference scores, phone model, cold/warm timing and observed result. Try Urdu, dark/light themes, large system text, permission denial, background/resume, repeated taps and cloud upload failure. Use photographs with consent and keep original labels and provenance for the evaluation.

For a signed release, supply the owner's upload keystore and create the ignored `android/key.properties` with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`. Use an absolute keystore path with forward slashes, or a path relative to the android folder. Confirm the intended application ID and matching Firebase registration before store publication. Run `flutter build apk --release` and `flutter build appbundle --release`; verify the APK certificate with Android SDK apksigner and install the signed APK on the evaluation phone. Expected outputs are `build/app/outputs/flutter-apk/app-release.apk` and `build/app/outputs/bundle/release/app-release.aab`.

See OFFLINE_AI_INTEGRATION.md for the architecture walkthrough, viva answers and model limitations.

