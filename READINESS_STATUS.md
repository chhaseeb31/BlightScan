> **December 4, 2026 continuation:** This file records the earlier snapshot. For current-source modifications and actual current-session verification, see `BlightScan_Final_Integration_And_Test_Report.md`.

# Current verification

See [the December Android quality report](ANDROID_QA.md) for Model B. The following entries are historical.

## December 6, 2026 — 1.1.0+2 worktree update

- Added shared Cloudinary uploads for community photos, matching scan and profile image storage. Firebase keeps URLs and application data, not photo bytes.
- Added a location-permission-aware Open-Meteo current-weather card, guest entry with account actions in Profile, screen-edge fading for Home's guidance carousel, shared page gutters, smaller network-image decodes, and Android 12+ brand-color launch resources.
- Capped saved-session refresh and profile provisioning at four seconds each and shortened the Flutter splash animation to 800 ms.
- Static analysis: `dart analyze --fatal-infos --fatal-warnings` completed with no issues.
- Flutter widget/integration tests, Android APK build, live Cloudinary uploads, and physical-device performance were not run in this environment. The Flutter tool could not open its SDK lock file at `C:\Users\CC\develop\flutter\bin\cache\lockfile` because that SDK path is outside the writable project workspace.
- This is not a public-release approval. A separate, validated non-leaf/plant-identity model is still required before the app can safely reject arbitrary irrelevant photos. See `docs/UX_PERFORMANCE_IMPLEMENTATION.md` for the exact gate limitation and release checks.

# BlightScan verification — 2026-11-14

## November 21 analyzer cleanup (current)

- Reproduced all 167 editor diagnostics: 59 deprecations, 97 redundant `const` annotations, 4 immutable-constructor suggestions, 5 string-interpolation suggestions and 2 redundant `this` qualifiers.
- Migrated app and tests to the official standalone `material_ui` 1.11.1 package, including its localization delegates. Removed blanket deprecation suppressions and migrated the theme picker to `RadioGroup`.
- Declared Flutter 3.50 / Dart 3.14 minimums to match the tested toolchain and its language features. Dependency versions are recorded in `pubspec.lock`.
- Strict analysis (`flutter analyze --fatal-infos --fatal-warnings`): **No issues found**. Full regression suite: **109 passed**, including the 88 layout combinations described below.
- Android debug APK builds successfully with Gradle 9.5.0, AGP 9.3.1 and Kotlin 2.4.20; enabled AGP built-in Kotlin. The old toolchain-version warnings are resolved. Build output still reports Firebase Core/Storage KGP compatibility and a geolocator Android deprecated Java API notice; these are native dependency notices, separate from the now-clean Dart analyzer. They require a separately validated plugin upgrade, not suppression or edits to the package cache.
- Final Cloudinary constructor regression check: 3 tests passed. Formatting gate: 105 files, 0 changes. `git diff --check` passed. The APK is a debug verification build, not a signed store release.
- Added `.github/workflows/flutter-checks.yml`: pinned Flutter 3.50.0, locked dependency resolution, formatting, strict analysis and tests on pushes and pull requests. The workflow will execute after these changes are pushed; it has not run on GitHub yet.
- Local equivalent: `powershell -File tool/verify.ps1 -BuildAndroid`. This stops immediately when a check fails. Keep the checks enabled and update dependencies deliberately; no tool can guarantee that future changes will never introduce new issues.
- Production release is still blocked by the absent trained model/inference integration, release signing setup, the placeholder support mailbox, and live device/backend verification. The app intentionally retains the requested, clearly labeled demo mode. Passing analysis does not turn sample predictions into a validated diagnosis.

Migration reference: [Flutter's official Material UI migration guide](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui).
Toolchain compatibility: [Kotlin Gradle compatibility matrix](https://kotlinlang.org/docs/gradle-configure-project.html).

## November 21 update
- Added profile crop/preview and editable details, location permission/manual entry, persistent light/dark/system themes, and English/Urdu with bundled fonts and RTL layouts.
- The Android debug build succeeds with the new cropper and location plugins. No Android device is connected for native camera/gallery/crop/GPS verification.
- All 109 tests pass, including 88 combinations of 11 screens, two languages, two themes, and 320/390px widths. Analysis reports no errors or warnings; informational notices remain.
- Demo scans, community posts and notifications are explicitly labeled. Demo scans stay local and do not trigger real treatment reminders; trained diagnosis remains unavailable until model integration.
- Scan/profile images use Cloudinary. The Firebase Storage setup requirement below now applies only to community photo uploads. Email support uses a visible reserved placeholder pending the official mailbox.

The following records the earlier November 14 verification.

## Completed
- Deployed Firestore collection permission fix. On the connected vivo 1938, community loading returned HTTP 200 (previously 403). Existing legacy posts rules were preserved.
- Render startup immediately and wait for session readiness before leaving splash.
- Refresh REST login tokens before community/history operations; preserve the remember-me choice.
- Protect post fields with an explicit update mask during likes, add request timeouts, and guard repeated likes.
- Implement authenticated Storage multipart uploads in user-owned folders, validate JPEG/PNG and a 10 MB limit, and surface actionable upload errors. Regression-tested the request using a mock server.
- Fix native gallery selection being invalidated when Android backgrounds the scan screen, and camera restart after retake.
- Clear cached history on account change; remove fabricated demo notifications.
- Prevent the demo byte heuristic from producing a diagnosis through the analysis repository while the trained model is absent.

## Verification
- Flutter test suite: 88 tests passed, followed by the new notification regression test passing (89 total).
- Flutter analyze --no-fatal-infos: successful, with 48 existing Material import deprecation notices. This is not a clean zero-notice analysis.
- Latest debug APK built successfully: build/app/outputs/flutter-apk/app-debug.apk.
- Physical device: installed debug APK, confirmed saved session restoration, Home screen, and community HTTP 200. Initial Android launch wait timed out, but subsequent inspection confirmed the activity running and the Home screen displayed.
- git diff --check passed.

## Still required before calling the app production-ready
1. Owner must complete Firebase billing/Storage setup. Storage deployment failed because no Storage bucket has been set up. storage.rules and firebase.json are ready; see FIREBASE_RULES.md. Live photo upload/download remains unverified.
2. Supply the trained model, labels, input normalization and output class mapping. No .tflite model exists in this repository. A real interpreter and accuracy validation still need implementation; changing usesFallbackModel alone is not sufficient.
3. Profile/release-mode performance measurement on the device. Debug startup still reports skipped frames; no claim of eliminating all frame drops is made.
4. Build-tool and plugin migration warnings remain (Gradle/AGP/Kotlin and built-in Kotlin). Current debug build passes. Release signing and store deployment have not been configured or verified.
5. Full end-to-end coverage of posting, concurrent likes/comments, camera/gallery permissions and offline flows remains beyond the smoke checks performed here. Existing comment counts are updated locally and are not a server-maintained aggregate.

No user posts or comments were published during verification.
