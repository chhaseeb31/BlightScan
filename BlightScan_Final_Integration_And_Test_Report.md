# BlightScan V3-08 — final integration handover (source revision)

**Date:** 4 December 2026  
**Status:** Modified source delivered; **Android deployment readiness NOT verified.** The current environment has no Flutter/Dart/Android toolchain or TensorFlow runtime. No APK was created here. Do not present the earlier Codex build as a build of these new changes.

## 1. Inputs and recoverable checkpoint

The actual project was found at `/mnt/data/work/BlightScan/pubspec.yaml` after extracting the uploaded `BlightScan_02.zip`. Its Git HEAD was `f5351ff` (Fix Android back navigation and add Cloudinary image persistence), with numerous tracked modifications and untracked files already present. The original ZIP was retained untouched as the pre-edit checkpoint, including its Git metadata and uncommitted working files. SHA-256: `46d4821a956d0ca713b14e8ed5f0bb3988bc0f6034a0d2652539013ebd477384`. The updated package preserves the supplied project structure and original Git history; no destructive reset, checkout or forced commit was performed.

Read the complete supplied Next-Step Markdown brief and inspected the outer `v3_08_internal_demo_export-20261203T172701Z-1-001.zip` and its nested Flutter patch. All three archives passed CRC checks. The inner patch's model, labels, and metadata are byte-identical to the assets already present in the actual project. The patch source was not copied wholesale over Codex's newer project. The existing Model B asset is unchanged and retained for rollback. No V4 training or backend/auth configuration changes were performed. The separate master FYP progress log mentioned in the prior report was not uploaded; the existing project `CHANGELOG.md` and readiness records were updated instead.

## 2. What Codex had already completed in the supplied snapshot

- Native `tflite_flutter` interpreter loader and reuse; genuine three-output V3 inference with float32 RGB 0–255, bilinear aspect-preserving resize, black padding and EXIF orientation correction.
- Pixel luminance/exposure and minimum dimensions checks, JPEG/PNG/WebP decoding, conservative size warnings; no compressed-byte disease fallback in the actual `lib/` source.
- Three-score results, uncertainty threshold, local History with saved scores, gallery fallback, Urdu/localized UI, dark/light themes, optional suitability-model interface, previous host and integration tests.
- The incoming Codex report claims 122 passing host tests, clean analyzer output, and a debug APK on a Windows host. These are **historical reported results only**; neither the APK nor original execution logs were in the upload. The report is preserved in `docs/verification/Previous_Codex_Handover.md`.

## 3. Model identity and contract — verified in this session

| Field | Value |
| --- | --- |
| Export step | V3-08; metadata version `V3_internal_demo` |
| Asset | `assets/models/blightscan_v3_demo_float32.tflite` |
| SHA-256 | `c2363ded7782920b0af5793cde1b53d4fbea8189e43eac6cf72ea8a69b9e02a2` |
| File size | 3,909,764 bytes |
| Serialized input | `[1,224,224,3]`, float32 |
| Serialized output | `[1,3]`, float32 |
| Labels | 0 Healthy; 1 Late Blight; 2 Other Tomato Conditions |
| Export preprocessing | RGB 0–255, zero letterbox, no divide by 255 |
| Operator count | 109 |
| Old model SHA-256 | `c52ece0bd13116013175902b829b00f2f26e60fce80a6f4c816877f781fe990b` |

`python tool/verify_model_asset.py` read the actual serialized FlatBuffer's input/output tensors and compared them against the label file, metadata and export hash. **PASS.** The native loader also contains runtime tensor checks; those checks were not executed in this environment. Serialized tensor inspection is not native inference or numerical parity testing.

## 4. Actual continuation changes

- Camera: generation guard invalidates late initialization; camera release is serialized; resume retries after stale initialization; failed candidate controllers are disposed; rear camera preferred; flash state reset. Lost-image recovery blocks concurrent operations, gallery cancellation and retake respect busy state, and image preview has an error placeholder. These changes require physical-device validation.
- Scan: hold the exact accepted photo byte snapshot from the pixel gate through inference and History save; do not reread the potentially changed picker/cache file. Direct repository calls without an already accepted snapshot perform the pixel gate. Normal scan avoids an extra quality decode. Stale operations do not navigate to a result. A completed save after interruption remains in History instead of automatically rerunning. Raw exception details are no longer printed in the changed scan path in release mode.
- History: save exact submitted bytes with matching JPEG/PNG/WebP extension; results link to persistent History copy, not temporary picker path. New local records retain measured brightness. Older cloud payload merges no longer erase local model scores, quality values or associated result fields. No remote schema/rules changes. Remote-only records can still lack these fields. No automatic image upload was added.
- Result: explicit experimental diagnosis warning, unverified tomato identity and model-score-not-probability wording; neutral Healthy pattern heading and assumed crop label; measured brightness from pixel gate, retained on reopened History. General educational guidance remains distinct; automatic treatment reminder based solely on suspected blight removed to avoid implying confirmed disease/recovery. Existing notifications feature retained.
- Suitability gate: optional model interface remains; an explicit default-off switch prevents fake detection. If enabled without a real model, it fails closed. Existing pixel checks retained; no arbitrary color, uncalibrated blur, noise, or compression rejection added. Config defaults reflect unavailable checks.
- Model lifecycle: root teardown requests disposal; model load failure does not prevent cleanup. Existing serialized interpreter calls and no-fallback behavior retained.
- Existing app design, Flutter dependencies/lockfile, Firebase configuration/rules, online community flow, and both model assets preserved. Natural Urdu strings added for new text; minor responsive layout and busy-state controls updated. Full UI retest still required.
- Four targeted regression tests added (invalid input does not reach model, fresh photos trigger separate inference, optional suitability fails closed, history scores/brightness survive remote merge). Test doubles exist only in test source. Existing tests retained.

## 5. Actual verification and blockers

| Check | Current session |
| --- | --- |
| Input ZIP / nested patch CRC and original checkpoint | PASS |
| Exact model/metadata/labels match with nested patch | PASS |
| FlatBuffer tensor shape/type, label order, version, SHA-256 | PASS |
| Source inspection of no fallback; original assets/config/lockfile byte comparison | PASS (static only) |
| Python model verification script | PASS |
| Flutter/Dart format and dependencies | NOT RUN — commands unavailable (exit 127) |
| `flutter analyze` | NOT RUN — Flutter missing |
| `flutter test` (existing + new regression tests) | NOT RUN — Flutter missing |
| Debug APK | NOT BUILT — Flutter/Android SDK missing |
| Release APK | NOT BUILT — same blocker; release signing also must be configured locally |
| Python TFLite reference inference | NOT RUN — TensorFlow unavailable; LiteRT pip discovery failed due DNS |
| Python–Flutter scores on three identical PNG files | NOT RUN — neither reference nor device execution available |
| Android camera/gallery permissions, lifecycle, repeated scans | NOT RUN |
| Airplane-mode fresh photo, actual inference latency | NOT RUN |
| History persistence, theme/Urdu, navigation, UI overflow | NOT RUN on revised source |

Actual command outputs: `docs/verification/toolchain_attempts.txt`, `docs/verification/model_asset_check.txt`. The container has OpenJDK 21, but `flutter`, `dart`, `adb` and Android SDK are absent. Attempts to reach the SDK download host failed DNS resolution. No device was accessible. No test result or screenshot has been fabricated. See `docs/verification/CHANGE_MANIFEST.md` for the changed file inventory. Dart formatting/analyzer errors are possible until the local build gates are run.

## 6. Build and internal evaluation instructions

Extract the updated archive into a separate directory, open the inner `BlightScan` folder in your existing Flutter/Android development environment (the supplied project declares Flutter >= 3.50.0 and Dart >= 3.14.0). Preserve existing signing keys and installed app data. Windows `android/local.properties` was retained from the source; if moved to another machine, regenerate it using the local SDK configuration.

From project root, PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\tool\build_internal_demo.ps1
```

The script runs `flutter doctor -v`, dependency retrieval, Dart formatting, strict analyzer, existing/new Flutter tests, then debug build with explicit demo sample mode disabled. Stop on failure. Expected debug path **after successful local build**: `build/app/outputs/flutter-apk/app-debug.apk`. To build release too, run with `-Release` only after configuring the existing signing key; expected release path `build/app/outputs/flutter-apk/app-release.apk`. No APK exists in this handover.

After connecting the Android phone, follow `docs/verification/PHONE_ACCEPTANCE.md`. To compare actual scores, run `python tool/reference_scores.py --parity-output parity.json` in a Python environment with TensorFlow, NumPy, and Pillow, then `flutter test integration_test/offline_model_test.dart -d DEVICE_ID --dart-define-from-file=parity.json`. Keep reference/device scores and deltas, and test new real photos separately. The three-file parity fixtures are synthetic, not disease-evaluation evidence. Test offline via Continue offline and new camera/gallery captures in airplane mode. Do not delete the old app or history merely to make installation succeed.

## 7. Known limitations and remaining work

- V3 detached-leaf development accuracy 91.85% (356 images); reused Pakistan field-development accuracy 64.66% (116 images); field Late Blight recall 7/15 = 46.67%. Eight late-blight field cases were missed. The supplied Colab Keras/TFLite parity error 2.5331974e-06 is historical and is not Flutter/device parity.
- A high model score is not a calibrated disease probability or a validated crop identification. Non-tomato images can be misclassified; the app tells users that crop identity is unverified. No separate trained suitability model is available. Blur rejection is disabled pending calibrated real-photo tests.
- 0.60 maximum-score uncertainty threshold is provisional and not a real-world confidence guarantee. No severity/lesion localization or confirmed treatment prediction.
- Field/generalization limits, full device flow, update signing, local history persistence, release logging, and the ~3-second performance target require real-phone verification. No independent agricultural/expert validation.
- Do not call this source revision production-ready or fully evaluation-ready until local build and device checks pass. No APK, external master-log sync, or independent reference score comparison was possible here.
