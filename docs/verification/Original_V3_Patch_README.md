# BlightScan — V3 internal demonstration patch

**Scope:** FYP internal presentation and engineering integration, NOT a field-deployed disease diagnostic.

This overlay was prepared against the `BlightScan_Offline_AI_Integrated.zip` Flutter project. Copy its `BlightScan/` contents over that project, preserving your **own original assets/fonts/** and all other source. Keep a backup before overlaying.

The `assets/models/blightscan_v3_demo_float32.tflite` model is built from saved V3 checkpoint `fine_epoch_05.keras` by Colab script `BlightScan_V3_Step08_Demo_Export.py` and MUST pass Keras/TFLite parity checks. All scores are uncalibrated softmax outputs. `mlConfidenceThreshold` remains 0.60 (not an independently validated diagnostic threshold).

Model V3 field-development validation (n=116): 64.66% accuracy, Late Blight recall 7/15 (46.67%), Healthy recall 12/20 (60%). New detached-leaf validation (n=356): 91.85% accuracy, Late Blight recall 69/74 (93.24%). Test evaluation and independent physical-phone field validation are not completed for V3. Do NOT claim 91.85% real-world accuracy.

After overlay: run `flutter pub get`, `dart format lib/core/config/app_config.dart lib/core/services/ml_disease_detection_service.dart lib/features/result/presentation/screens/result_screen.dart test/ml_model_contract_test.dart`, `flutter analyze`, `flutter test`, and `flutter run` with a connected Android device. Airplane-mode test: **new** gallery photo -> predict and save history, then reopen. The model should not need network; cloud/community functions may need it. Before final university demonstration, capture screenshots or actual results from physical testing, not simulations. If overlay has any incompatible source changes, back up and diff before replacing.

Field-image misses mean a Healthy result MUST NOT be treated as proof of health, and a Late result is merely possible; use neutral guidance. Human expert review of the 35-image package was deferred due to project schedule; record that limitation openly. Ensure the original Model B ZIP stays backed up and do not overwrite its model file.
