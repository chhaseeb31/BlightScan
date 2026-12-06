# BlightScan offline AI and viva guide

## A one-minute explanation

A grower can choose **Continue offline**, take a picture or select one from the gallery, and review it before scanning. The app checks the photo on the phone, runs a bundled TensorFlow Lite classifier, displays an assessment and saves the result locally. A signed-in grower can separately choose **Upload photo and result** in History. Guest history belongs to the guest profile on that phone.

## What happens to a photograph?

1. The scan controller owns camera state, the selected file and the active operation. It ignores repeated submissions and checks whether the screen or account changed before saving. The preview uses image dimensions and average brightness sampled from a thumbnail. Users should also check focus and confirm that the photo shows a tomato leaf.
2. The preprocessor accepts single-frame JPEG and PNG images within the file and pixel limits. It applies EXIF orientation, preserves the aspect ratio, samples RGB channels with floating-point bilinear interpolation and pads with black. The resulting tensor has shape 1 × 224 × 224 × 3. Pixel values stay in the 0–255 range.
3. The native adapter opens Model B from the app bundle, checks its input and output shapes and types, and reuses the interpreter. Flutter sends preprocessing and inference work off the interface isolate. TensorFlow Lite lets the model run locally without sending a photograph to a prediction server.
4. The output is three scores in the order Healthy, Late Blight, Other Tomato Conditions. A suspected Late Blight result recommends local expert confirmation. Other conditions get general review guidance. The existing 0.60 review boundary is provisional. A high score can still occur for a non-tomato object.
5. The app copies the photo into its documents directory. It serializes writes to per-user history in SharedPreferences, including the capture time, class, score and model identifier. It presents a saved record after the local write succeeds. Local photos remain available when offline after sync. Optional uploads use Cloudinary for the photo and Firebase for the record.

## Where to look during the viva

| File or folder | Responsibility |
| --- | --- |
| lib/main.dart | Connects the native model loader and the existing Provider services at startup |
| lib/features/scan/presentation/providers/scan_controller.dart | Coordinates capture, review, inference and save |
| lib/core/services/tomato_model_input.dart | Converts the selected file into the exact input tensor |
| lib/core/services/native_tomato_model.dart | Loads the native interpreter, validates tensor types and runs inference |
| lib/core/services/ml_disease_detection_service.dart | Reuses the loaded model, guards concurrent calls and interprets scores |
| lib/features/result/domain/models/scan_guidance.dart | Supplies shared guidance to Result and Treatment screens |
| lib/core/services/scan_history_service.dart | Coordinates local history, account changes and explicit uploads |
| lib/core/data_sources/ | Implements local persistence and optional remote operations |
| lib/core/localization/ and lib/core/widgets/ | Provide English/Urdu display, RTL presentation and shared feedback |

## Questions an evaluator may ask

**What does 98% mean?** The supplied evaluation reported approximately 98.00% accuracy on a screened PlantVillage cohort of 3,597 images. It reported 100% Late Blight recall on 364 Late Blight examples. Some other conditions were classified as Late Blight. Field accuracy, farmer usability and phone latency still require separate measurement.

**What happens if I photograph something else?** The classifier always scores its three learned classes. Lighting and size checks catch some unusable photos. They cannot establish that the subject is a tomato leaf.

**What happens when the network drops?** Classification and local saving use the phone. Cloud uploads need connectivity. An unsuccessful upload keeps the local record available for retry. A device reset, clearing app storage or uninstalling can remove local records.

**What does deleting an uploaded scan do?** The current Firestore path deletes the record. Cloudinary asset erasure requires a separate authorized backend operation. The app cannot promise erasure of every photo copy. Local history is app-private. Review Android backup policy and move remembered Firebase refresh tokens from preferences into Keystore-backed storage before a public rollout.

**Where does treatment guidance come from?** The screens provide general crop-care guidance and direct growers to a local agricultural adviser for diagnosis and locally approved control options. Background reference: [University of Minnesota Extension, Late blight of tomato and potato](https://extension.umn.edu/disease-management/late-blight).
