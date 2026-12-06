# BlightScan V3 internal evaluation handover

**4 December 2026.** The Flutter host suite passed 122 tests. Physical-device acceptance and prediction agreement between Python and Android are pending. The observed field-development results warrant describing this as an experimental demonstration.

## Inputs and rollback

- Project root: `C:\Users\CC\develop\projects\fyp\BlightScan`, identified by its `pubspec.yaml`.
- The parent folder contains `BlightScan_Next_Step_Input_Gate_And_Model_Plan (1).md` and `v3_08_internal_demo_export-20261203T172701Z-1-001.zip`. The latter contains the model, metadata, export record and nested `BlightScan_V3_Internal_Demo_Flutter_Patch.zip`. Only the relevant model assets and compatible changes were integrated.
- Pre-edit source checkpoint: `C:\workspace\BlightScan-pre-V3-20261203-225252.zip`. CRC verification succeeded for all 295 archive entries. It contains tracked working files and untracked, nonignored project files, including uncommitted changes. Git history, ignored credentials, device data and generated build caches are outside this checkpoint. Restore into a separate directory for comparison. The old Model B file also remains under `assets/models`.
- Exported model: `assets/models/blightscan_v3_demo_float32.tflite`, version `V3_internal_demo`, 3,909,764 bytes. SHA-256 `c2363ded7782920b0af5793cde1b53d4fbea8189e43eac6cf72ea8a69b9e02a2`. The source and Flutter asset bundle agree with the supplied export record.

## Scan behaviour

The live project already used a native TFLite interpreter. The production scan path now selects V3. Camera and gallery submit the chosen photo to the same quality check. Accepted photos are decoded with orientation correction and fitted to a black 224 × 224 canvas. Float32 RGB pixels retain their original 0–255 scale. The binary declares input shape `[1,224,224,3]` and output shape `[1,3]`. The native loader checks tensor types and shapes before use. The service reuses its interpreter, serializes inference, validates scores, and surfaces failures.

Outputs in index order are Healthy, Late Blight and Other Tomato Conditions. Scores below the provisional 0.60 maximum-score threshold receive an uncertain result. The detail view shows the submitted photo and the three scores, with separate general guidance. New local records preserve the scores when reopened. Historical records lacking scores retain their original information. The camera-error screen offers gallery access. The scan controller checks operation identity after asynchronous quality assessment and attempts recovery of Android lost-picker data.

See [the input validation report](BlightScan_InputGate_Integration_Report.md) for exact acceptance rules. A separate suitability classifier is optional and disabled. No V4 training took place.

## Verification

| Check | Result and evidence |
| --- | --- |
| Dependencies | PASS. `flutter pub get --offline` resolved the project using the existing package cache. |
| Static analysis | PASS. `flutter analyze --no-pub` reported no issues. |
| Host regression suite | PASS. `flutter test --no-pub --reporter expanded` ended with `+122: All tests passed!`. Covers input decoding and padding, score order, model initialization failure, overlapping requests, local History, navigation and 320/390-pixel English/Urdu light/dark layouts. |
| Invalid photos | PASS on host fixtures. Solid black/white and tiny images were rejected. Small readable photos retained their dimensions in the warning. Synthetic green, brown and yellow inputs passed exposure checks. |
| Model identity and packaging | PASS for source and compiled Flutter asset bundle. SHA-256 and FlatBuffer shape/type inspection agree with export metadata. |
| Physical phone, camera/gallery permissions, fresh airplane-mode scan, lifecycle and three-second response | NOT RUN. `adb devices` listed no connected device. |
| Python/Flutter score comparison | NOT RUN. The installed Python lacked TensorFlow and no compatible LiteRT distribution was available in this environment. No Android device was available to produce native scores. The supplied Colab Keras-to-TFLite maximum difference was 0.0000025332. It measures a different comparison. |

For the three-file comparison, run `python tool/reference_scores.py --parity-output parity.json` in a TensorFlow environment, then `flutter test integration_test/offline_model_test.dart -d DEVICE_ID --dart-define-from-file=parity.json`. The integration test consumes the **same PNG bytes**, outputs their identifiers, reference/device scores and absolute differences, and checks each score within 0.0001. These synthetic fixtures test integration. Use separate real phone photos to assess field behaviour.

## Changed files

| Area | Files |
| --- | --- |
| Assets/configuration | `pubspec.yaml`, `assets/models/blightscan_v3_demo_float32.tflite` (new), `assets/models/flutter_model_metadata.json`, `lib/core/config/app_config.dart`. The supplied labels matched the existing label file. |
| Core services | `lib/core/services/{tomato_model_input,ml_disease_detection_service,image_quality_checker,image_quality_classifier,image_quality_config,scan_history_service}.dart` |
| Camera, results, history and language | `lib/features/scan/domain/models/scan_result.dart`, `lib/features/scan/presentation/providers/scan_controller.dart`, `lib/features/scan/presentation/screens/scan_screen.dart`, `lib/features/result/presentation/screens/result_screen.dart`, `lib/features/history/domain/models/scan_history_record.dart`, `lib/core/localization/urdu_strings.dart` |
| Verification | `test/core/services/image_quality_checker_test.dart`, `test/ml_model_contract_test.dart`, `test/offline_workflow_test.dart`, `test/widget_test.dart`, `integration_test/offline_model_test.dart`, `tool/reference_scores.py` |
| Documentation | This report, the input validation report and the FYP master log checkpoint. |

## Evaluation limits

V3 reached 91.85% accuracy on 356 detached-leaf development images and 64.66% on 116 reused Pakistan field-development images. It recognized 7 of 15 field Late Blight cases and missed 8. High scores can occur on the wrong crop or an unfamiliar image. Before the demonstration, compare reference scores and try new real tomato-leaf photographs using both camera and gallery in airplane mode. Check History after an app restart and record latency, phone model, Android version and any failures.

## Android build evidence

The standalone debug asset bundle built with Flutter 3.50.0. Gradle generated the new debug APK from the current project. The handover copy is `build/app/outputs/flutter-apk/BlightScan-V3-debug.apk`, SHA-256 `cfa8ba8c1c0ed4c044c666012eda775f961bbd5cdef3151ec9a9e15a707aba57`. Android build-tools verified its signature and package ID `com.example.blightscan`. Its signing certificate matches the previous local BlightScan-Scan-Update.apk. Minimum Android API is 26. The APK contains the expected V3 model and native TFLite libraries for arm64-v8a, armeabi-v7a and x86_64. A phone installation or upgrade was not exercised.

The local updated master log is `C:/workspace/Tomato_Late_Blight_FYP_Master_Log.md`. Remote synchronization failed during DNS lookup. The local report and archive remain available. Build and QA logs are under `C:/workspace/` (`blight-tests-final.log`, `blight-analyze-final.log`, `blight-gradle-apks.log`).
