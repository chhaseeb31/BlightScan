# BlightScan V4-10 integration and verification

**Date** 10 December 2026, Pakistan time
**Status** Experimental V4 source integrated. V3 remains the default release configuration. Physical Android verification remains pending.

## Source and rollback

- Project: `C:\Users\CC\develop\projects\fyp\BlightScan`. The working tree already contained user changes. The snapshot at `C:\workspace\BlightScan-pre-V4-10-20261210` preserves tracked and non-ignored untracked working files, the original Git status, and the original HEAD. It excludes generated caches and ignored files. No reset, stash, commit, or push was performed.
- Source: inner `BlightScan_V4_Experimental_Dual_TFLite_Integration_Pack.zip`, inside `C:\Users\CC\Downloads\Compressed\v4_09_dual_tflite_export-20261210T104300Z-1-001.zip`. Python's ZIP reader verified the CRC of every entry in both archives. SHA-256, byte count, filenames, label orders, input/output shapes, and dtypes were cross-checked against both export JSON files where recorded. The published export report is retained verbatim under `docs`.
- Enable V4 with `--dart-define=BLIGHTSCAN_V4=true`. Omit the flag (or set it to `false`) to build the existing V3 path. A V4 loading or inference failure produces an explicit error and never silently switches to V3. The V3 demo asset and older Model B remain at their original paths, and the History database format stays compatible.

## Verified exported contract

| Model | Asset and byte count | SHA-256 | Outputs in exact index order |
| --- | --- | --- | --- |
| A, head-only gate | `blightscan_v4_model_a_tomato_leaf_gate_fp32.tflite` (3,986,108) | `fcddd1831b503cbead77d23256014231984582b02aa9a372f048ec41772f76ed` | 0 NON_TOMATO_LEAF, 1 TOMATO_LEAF |
| B, fine-tuned disease classifier | `blightscan_v4_model_b_10class_disease_fp32.tflite` (4,063,592) | `5de1f6b2a46780fe81ede4cfec0cedc5f152e235d723cabb95fa72b91387f7e0` | 0 Healthy, 1 Late Blight, 2 Early Blight, 3 Bacterial Spot, 4 Septoria Leaf Spot, 5 Leaf Mold, 6 Target Spot, 7 Tomato Yellow Leaf Curl Virus, 8 Tomato Mosaic Virus, 9 Spider Mites |

Both graphs take a single RGB float32 input `[1,224,224,3]`, with values from 0 through 255 and MobileNetV3 Small internal preprocessing. Both outputs are float32, `[1,2]` and `[1,10]`. V4 app startup validates packaged metadata, class order, model SHA-256 and both interpreters' tensor descriptors. Host tests validated the packaged assets and independently read the serialized descriptors. Native interpreter startup on Android remains unverified.

## Implementation

Camera and Gallery use the existing guarded scanner. JPEG, PNG and single-frame WebP are decoded with EXIF orientation applied. V4 contains the photo with separable Lanczos-3 sampling, preserves aspect ratio, centers it in a `224×224` canvas with RGB `127,127,127`, and copies RGB values to FP32 without a scale or channel swap. The Dart implementation uses nearest-even contain sizing and rounded, clipped 8-bit passes. It approximates Pillow's implementation. Actual JPEG decode and interpolation/rounding differences are measured below.

The quality review screens for undecodable photos, oversize inputs, tiny photos, and extreme exposure. For V4 it rejects sampled mean RGB-channel variance below 4 and gives a nonblocking detail warning for mean sampled horizontal luminance contrast below 1.5. A dark or brown leaf can pass if it has visible detail. The warning is a heuristic with no phone-blur calibration. Visible previews use contain, and the review sheet can scroll within the available viewport.

The Model A tomato score must be at least **0.75** to call Model B. A score at or below **0.25** shows a possible different-plant retake prompt. Scores in between show an uncertain tomato-leaf retake prompt. These provisional thresholds reserve the disease model for stronger gate evidence. Compared with choosing the larger output score on identical inputs, the higher accept threshold can send more true tomato leaves to retake and can reduce non-tomato accepts. The effect on device photos is unknown. Model A was trained on plant leaves and may accept textured walls, animals or other objects outside its training scope.

Model B reports all ten scores from that request. If the highest score is below **0.65**, the app reports an uncertain result and skips saving it. Other disease labels are shown as possible conditions. Accepted results can use the existing local History save flow, with V4 identified in the existing model-version field. Disease education is generic, gives symptoms to look for and nonchemical next steps, and includes the named reference organization. The classifier does not locate lesions, assess severity or confirm a field diagnosis. English and Urdu messages are available for the new states.

The scan controller guards stale completions with an operation counter. A separate increasing diagnostic ID distinguishes inference attempts in debug logs. Log output includes raw score vectors and stage elapsed milliseconds, without image paths. A failed model initialization or invocation displays “Unable to analyze image” and yields no disease score. V4 interpreters are kept for the app lifetime and close after active work finishes.

## Host commands and verification

Windows host, Flutter **3.50.1**, Dart **3.14.0**, Microsoft OpenJDK **17.0.20.1**, Gradle wrapper **9.5.0**. Existing `tflite_flutter 0.12.1` and its LiteRT-backed Android implementation were checked against the installed Dart API. The only dependency declaration change makes existing `crypto 3.0.8` direct for SHA-256. No Firebase configuration was edited. Flutter ran from a writable copy of the installed SDK.

| Command or check | Outcome | Evidence |
| --- | --- | --- |
| `flutter pub get --offline` | PASS | Offline retry resolved app dependencies after the first writable-SDK attempt failed to resolve the SDK package `dwds`. |
| `dart format` on edited Dart files | PASS | All 18 edited Dart files checked, zero pending format changes. The initial command formatted files and then hit a per-user telemetry path permission error. A writable application-data directory resolved it. |
| `flutter analyze --no-pub` | PASS | No issues found after correcting initial lints. The final result-screen edit was also checked with `dart analyze` and had no issues. |
| `flutter test --no-pub --reporter expanded` | PASS | 134 tests passed, including V4 contract, RGB, landscape, portrait, square, EXIF-orientation, quality, and threshold tests. Existing history, widget layout, theme, localization and back-navigation tests also passed on the host. |
| Focused rerun of V4 contract, gallery and presentation tests after final UI edit | PASS | 22 tests passed. |
| `flutter build apk --debug --no-pub --dart-define=BLIGHTSCAN_V4=true` | FAIL | Gradle exited 1 after 372.6 s at `:app:processDebugNavigationResources`. Required Flutter engine debug artifacts and AndroidX versions (including Lifecycle 2.6.1/2.6.2 and Fragment 1.3.6) were unavailable to offline Gradle. |
| `flutter build apk --release --no-pub` | FAIL | The first attempt timed out on the cache lock. A sequential retry exited 1 after 54.8 s at `:camera_android_camerax:compileReleaseKotlin`. Offline Gradle could not resolve the Flutter embedding or required AndroidX artifacts including Core 1.1.0, Lifecycle 2.3.1 and Arch Core Runtime 2.1.0. |
| `flutter build bundle --debug --no-pub --dart-define=BLIGHTSCAN_V4=true` | PASS | Flutter compiled the debug bundle. The two model binaries in the bundle match the source SHA-256 values. The bundle is not an installable APK. |
| `adb devices -l` | PASS | Device discovery produced an empty list. **DEVICE TEST NOT RUN.** |

No APK was produced in either build. The other local Gradle cache had the matching Flutter debug engine, but only POM metadata for some required AndroidX dependencies and lacked others. A direct connection to Google Maven failed at DNS resolution. Build configuration and dependency versions were preserved.

Captured build, test, format, analysis and parity logs are under `C:\workspace\BlightScan-V4-10-input`.

## Matched photos and parity

This is a comparison of **inputs** between the app's Dart preprocessor and the Python Pillow reference on identical JPEG bytes. The photos are visually identified candidates from the available local material. Independent labels and provenance were unavailable. Mean and maximum deviations are in RGB levels on the 0–255 scale. The measured error includes differences from JPEG decoding, resizing and RGB rounding.

| Candidate | Original → contained dimensions | RGB mean / max absolute deviation | Changed channel values, of 150,528 | Model A / B score vectors, top labels and score deltas |
| --- | --- | ---: | ---: | --- |
| Visually healthy tomato, SHA-256 `65153c02a10de00b8054016ceac82531a5e797556fd563b515ba450fdfa1aeef` | 1600×1071 → 224×150 | 0.471786 / 6 | 59,503 | NOT RUN |
| Possibly diseased tomato, SHA-256 `edd2f7b4c48a463df20f4067cf694c2adad8476e8efbc876c05acee0461bcf04` | 400×532 → 168×224 | 1.470105 / 21 | 88,238 | NOT RUN |
| Labeled non-tomato leaf | No verified candidate found | NOT RUN | NOT RUN | NOT RUN |

To isolate resize and rounding from the JPEG decoders, both preprocessors also received identical, lossless RGB copies of those two photos after a shared decode and orientation step. The healthy candidate differed in **4 of 150,528** channels (MAE **0.00002657**, max **1**). The possible disease candidate differed in **6** channels (MAE **0.00003986**, max **1**). The original JPEG comparison is the one that reflects the app's gallery input.

**Full three-photo cross-runtime inference parity: NOT RUN.** The handset was absent, the available Python installation has no TensorFlow/LiteRT interpreter, and a third labeled fixture was unavailable. The installed Python had Pillow and NumPy. A package lookup did not find TensorFlow or LiteRT for this environment. No inference times were measured. The embedded field for per-stage milliseconds is diagnostic code only.

For a reproducible parity run, use `tool/v4_reference_parity.py --healthy <photo> --possible-disease <photo> --non-tomato <photo> --output <fixture-path>` in a Python environment with Pillow, NumPy and LiteRT or TensorFlow. On a private verification copy only, place the generated file at `assets/models/v4/v4_parity_cases.json`. Run `flutter test integration_test/v4_offline_model_test.dart -d <device-id> --dart-define=BLIGHTSCAN_V4_PARITY=true`. It reports original file hashes, pixel differences, raw score vectors, top labels, timing and gate decisions. The diagnostic runs Model B independently to compare both engines on all photos. The actual scanner runs Model B only after gate acceptance. Keep the bundled fixture out of ordinary app builds.

## Test cases and demonstration boundaries

| Test case | Status and scope |
| --- | --- |
| Startup contract | PASS for package metadata, hashes and FlatBuffer shapes/dtypes. Native Android startup NOT RUN. |
| Black, white, uniform and corrupt frames | PASS in host synthetic quality tests. Handset NOT RUN. |
| Dark textured sample | PASS in host quality test. Actual diseased-leaf quality screening NOT RUN. |
| Wall, non-tomato leaf and real blur | NOT RUN. False accept and false reject counts on phone photos were unavailable. |
| Healthy and possibly diseased tomato | PASS for measured preprocessing execution on the two matched photos. Model result and gate decision NOT RUN. |
| Ambiguity, rejection, ten score positions and invalid scores | PASS in host decision tests. Native/UI end-to-end NOT RUN. |
| Fresh inference on two distinct photos in airplane mode | NOT RUN. |
| Camera, gallery access, permission denial and back navigation on Android | NOT RUN. Host back navigation passed. |
| History persistence, loading, localization, themes and app relaunch on Android | NOT RUN. Host History and presentation regression tests passed. |
| Native LiteRT allocating and invoking the two models | NOT RUN. An Android integration test is included. |
| Device latency target and independent field accuracy | NOT RUN. |

## V4-09 evidence, kept separate from Android verification

V4-09 exported development checkpoints only. For eight synthetic inputs per model, maximum Keras/TFLite score deltas were **9.5367431640625e-07** (A) and **6.67572021484375e-06** (B). V4-09 performed no new training, independent field evaluation, or Flutter integration. The TensorFlow interpreter deprecation notice did not stop export.

V4-08B Model A recorded **89.17%** dev-validation accuracy on 120 leaf images, with **4/40** non-tomato accepts and **9/80** tomato rejects at the development decision rule. V4-08A Model B recorded **87.88%** dev-validation accuracy, macro F1 **0.8177**, and Late Blight recall **0.9091** on 965 images. Those figures are from separate development sets. They cannot be used as field accuracy, combined pipeline accuracy, calibrated confidence, or performance at the V4-10 gate thresholds.

## Changed files

- Dependencies and assets: `pubspec.yaml`, `pubspec.lock`, `assets/models/v4/`, `docs/v4_09_dual_export_report.json`.
- Inference and integration: `lib/main.dart`, `lib/core/repositories/plant_disease_repository.dart`, `lib/core/services/{native_tomato_model,tomato_model_input,image_quality_classifier,v4_model_contract,v4_model_input,v4_scan_service}.dart`.
- UI/history/localization: `lib/core/localization/urdu_strings.dart`, `lib/core/services/scan_history_service.dart`, `lib/features/history/domain/models/scan_history_record.dart`, `lib/features/scan/domain/models/scan_result.dart`, `lib/features/scan/presentation/providers/scan_controller.dart`, `lib/features/scan/presentation/screens/scan_screen.dart`, `lib/features/result/domain/models/scan_guidance.dart`, `lib/features/result/presentation/screens/result_screen.dart`.
- Verification: `test/v4_model_contract_test.dart`, `integration_test/v4_offline_model_test.dart`, `tool/v4_reference_parity.py`.

## Educational references

- University of Minnesota Extension, [Late blight](https://extension.umn.edu/agriculture/specialty-crops/vegetable-farming/disease-management/late-blight), [tomato leaf spot diseases](https://extension.umn.edu/garden-and-home/yard-and-garden/gardening-in-minnesota/yard-and-garden-problems/tomato-leaf-spot-diseases), [leaf mold](https://extension.umn.edu/agriculture/specialty-crops/vegetable-farming/disease-management/tomato-leaf-mold), and [tomato viruses](https://extension.umn.edu/agriculture/specialty-crops/vegetable-farming/disease-management/tomato-viruses).
- University of Florida IFAS Extension, [tomato disease management, including target spot](https://ipm.ifas.ufl.edu/pdfs/Chapter5-Disease_Mgmt.pdf#page=29).
- UC Statewide IPM Program, [tomato yellow leaf curl](https://ipm.ucanr.edu/agriculture/tomato/tomato-yellow-leaf-curl/).
- University of Connecticut IPM, [spider mites in tomatoes](https://ipm.cahnr.uconn.edu/tomato-spider-mites/).
