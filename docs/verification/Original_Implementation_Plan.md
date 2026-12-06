# BlightScan — Next-step decision and Codex implementation brief

**Date:** 2026-12-03  
**Status:** Proposal / implementation instructions. **Not implemented or tested on the user's current laptop/phone.**  
**Immediate goal:** Functional offline BSCS FYP Android demo with honest experimental model wording; no further blanket training until the existing inference path is verified.

## Evidence we actually have

- V3 training already combined **1,772** new detached-leaf train photographs + **547** Pakistan raw field-train photographs + **400** earlier Model B training-only replay = **2,719** images. Simply combining everything is *not a new solution*.
- V3 development validation: **91.85% accuracy on 356 detached leaves**, versus **64.66% accuracy and 7/15 = 46.67% Late Blight recall on 116 reused Pakistan field images**. The reused field validation is development data; not an independent field test. Confidence threshold sweep did not improve Late Blight recall.
- V3-08 exported a float32 TFLite model, approximately **3.73 MiB**, with close Keras/TFLite parity in supplied Colab output; phone integration is not established by this alone.
- Inspecting the **shared `BlightScan.zip` snapshot** revealed `lib/core/services/ml_disease_detection_service.dart` with a `_predictWithFallbackClassifier` that heuristically reads compressed JPEG/PNG bytes rather than performing TFLite inference. `image_quality_checker.dart` and `image_quality_classifier.dart` include simplistic image-quality proxies derived from dimensions (e.g., a sharpness score using width, and brightness using `(width + height)/2 % 200 + 30`) rather than pixel measurements. This may have been fixed in a newer laptop branch; inspect the live repository before changing anything.
- User-provided Plantix screenshots show a crop rejection screen, a Healthy result, a Late Blight result, and broadly reusable educational characteristics/symptoms text. The screenshots do not independently prove that a reference app is perfectly accurate.

## Decision

**A. Now: fix real offline inference and image validation, not train V4 yet.** Save a Git commit/backup first. Run tests against the *actual current source and APK*.

**B. Next: add an honest, fast pre-inference image gate.**

1. Decode pixels and apply EXIF orientation. Validate corrupt/unsupported/absurdly tiny files and compute *real* luminance, fraction of dark/white pixels, pixel variance and optional blur estimate. Reject clearly all-black/white or unreadable images with specific retake guidance. Calibrate these checks to avoid discarding brown/blighted or pale leaves. Do NOT use file size, dimensions, or greenness as fake disease/crop detectors.
2. For reliably rejecting walls, pets, people, fruit, grass, non-tomato leaves, etc., train or integrate a separate small **tomato-leaf suitability classifier** (e.g., `tomato leaf`, `other plant/leaf`, `not a leaf`). It requires labeled positive and varied negative images and testing; a handcrafted color gate is not equivalent. Until genuinely working, show **'Unable to verify tomato leaf—please retake a clear close-up'** as an uncertainty path rather than asserting a tomato leaf was detected.
3. Run the **existing V3 TFLite** classifier **only on an accepted photograph**; labels 0 Healthy, 1 Late Blight, 2 Other Tomato Conditions. Note **'Other Tomato Conditions' does not mean 'not a tomato leaf'**.
4. Use RGB **224 x 224 x 3 float32 pixels in 0..255**, preserving aspect ratio with padding, assuming the exported V3 metadata confirms this. No divide-by-255 or red/blue swap. Compare reference Python and Flutter per-class outputs on the exact same photo files.
5. Handle uncertain/ambiguous scores, gate failure and processing errors with **retake/try another image** instead of inventing a diagnosis. Never interpret softmax score as a calibrated disease probability or auto-trigger chemical treatment.

**C. Result screens: real per-image data plus clearly labeled general guidance.**

- Per-image: actual photograph, predicted class, the three raw model scores, suitable/uncertain state and **measured** image-quality explanation (e.g., dark/blurry only when supported by real pixel tests). The dynamic fields should change for different photos.
- Static, sourced content may be used, but label it **'Typical symptoms / General guidance'** instead of 'Symptoms observed in your photo'. Do not claim the model has localized a lesion, knows severity/percent infection, or generated image-specific biological findings unless those are separately implemented and validated.
- For possible blight, use **'Possible Late Blight — AI assessment only, not confirmed'**. For Healthy, use **'No Late Blight pattern identified in this image; monitor and rescan if symptoms appear'** rather than guaranteeing healthy crop.
- Avoid hardcoded prediction results, fixed confidence scores, cached previous image outputs, or silent demo fallbacks.

**D. Only after the app works, one controlled V4 attempt if there is time.**

- Audit *all available* source datasets as a manifest of exact original paths, source, class, SHA-256 and potential physical-leaf group. Exclude mislabeled, duplicate, ambiguous, irrelevant fruit images from the 3-class disease model. Fruit/non-tomato photos may be useful **negative samples for the separate gate**, with labels.
- Split by source/physical leaf/plant/session **before augmentation**. Never migrate old validation or locked test photos into training. Keep one source-domain field test locked. Prior reused Pakistan field validation remains a **development set**, not an independent performance estimate.
- Prefer targeted, source-balanced field photos + augmentation of *training only* over indiscriminately increasing PlantVillage count. The 2026 original archive contains many isolated leaves on plain backgrounds and does not itself fix the field shift.
- Compare candidate V4 against the already frozen V3 using the **same existing development validation sets**; require improved field Healthy and Late Blight recalls with acceptable false alarms and no severe detached-leaf regression. Treat V4 as experimental until actual phone photos are assessed. Do not claim an improvement from training accuracy alone.

## Copy/paste task for Codex / ChatGPT Work

You are working on my **current** BlightScan Flutter project, not an old snapshot. Work in the actual repo only after making a backup/commit. Deliver a functional offline internal-evaluation Android prototype, with minimal, testable changes.

1. Inspect the *current* `lib/core/services/ml_disease_detection_service.dart`, `image_quality_checker.dart`, `image_quality_classifier.dart`, `pubspec.yaml`, existing V3 TFLite metadata, camera/gallery flow, diagnosis/history state, and UI. The older ZIP snapshot used `_predictWithFallbackClassifier` on encoded image bytes and image-quality estimates based on width/height. Verify whether any such code remains; **remove or disable it from the real production prediction path**. Do not assume the snapshot equals the live repo.
2. Confirm genuine offline TFLite V3 inference; decode the chosen image, respect EXIF, letterbox to RGB 224x224 and feed float32 raw 0..255 pixels if and only if verified by model metadata; use labels exactly `Healthy`, `Late Blight`, `Other Tomato Conditions`. Never fake a result if the model cannot be loaded. Benchmark 3 identical input photos in Colab/reference and the actual phone.
3. Implement *real-pixel* cheap image validation. Test solid black, white, very blurry, bright/dark, healthy green, yellowed/diseased brown leaves and gallery versus camera. Use cautious, calibrated retake messages; do not claim a full tomato-leaf detector from image-quality rules. Design an optional independent TFLite tomato-leaf/non-leaf gate behind an explicit feature flag so no untrained gate is presented as functional.
4. Result page: display the actual submitted photo and actual prediction output and an honest 'Experimental AI assessment — not a confirmed diagnosis' label. Distinguish dynamic model/quality measurements from reusable 'Typical symptoms' text. Preserve English/Urdu RTL, light/dark appearance, scan history, navigation and existing community features. Do not invent personalized lesion descriptions or chemical recommendations.
5. Execute `flutter pub get`, `flutter analyze`, `flutter test`, build a debug/release APK if the toolchain allows, and real-phone airplane-mode gallery/camera tests when a device is connected. Record pass/fail/NOT RUN accurately. Validate model performance and app inference separately. Produce `BlightScan_InputGate_Integration_Report.md` containing changed files, commands, actual results, limitations, and evidence (device/version, hashes) plus a short next-step plan. Keep earlier model backups.
6. Do not start V4 retraining, rewrite the whole project, change backend credentials, or claim production/diagnostic approval without explicit instructions.

## Internal demo acceptance checklist

- [ ] Same image -> reference Python & Flutter class scores approximately match (document differences)
- [ ] New gallery photo triggers a new inference; no old cached prediction
- [ ] Camera flow works with permissions granted/denied
- [ ] Airplane mode: **new** photo still gets prediction
- [ ] All-black/white/corrupt photo -> meaningful retake, not 'Healthy/Late Blight'
- [ ] Unknown non-tomato leaf explicitly labeled **unverified** unless a separate tested gate exists
- [ ] Healthy/diseased leaves are not rejected purely for being brown, pale or imperfect
- [ ] Three-way labels, original photo, uncertain text and scores are correct
- [ ] History, RTL/Urdu, light/dark, navigation and error states tested
- [ ] APK produced (or exact blockers documented)
- [ ] FYP results list known source-specific validation metrics and untested claims honestly

**Documentation status:** This brief is a plan only. No new model, actual suitable-image classifier, live APK or independent test has been built by this document.
