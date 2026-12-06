> **December 4, 2026 continuation:** The prior implementation was audited, retained, and hardened. The optional gate is explicitly disabled by default, failing closed if enabled without a model. The production controller keeps the accepted byte snapshot for inference and History, with no extra quality decode on that path. The new changes have not been executed in Flutter. See the final integration report for current verification.

# BlightScan photo validation

Camera and gallery submissions enter the same preview controller. A worker decodes a single JPEG, PNG or WebP frame, applies EXIF orientation and samples luminance across the unpadded photograph. The decision uses the image's dimensions, average luminance and fractions of nearly black or white samples. This prevents black model-input padding from triggering an exposure rejection on portrait photographs.

| Input | Behaviour |
| --- | --- |
| Unreadable, unsupported, animated, over 16 MiB or over 16 megapixels | Stop before inference and offer a retake. |
| Either side below 32 pixels | Reject as too small. |
| Readable image below the preferred resolution | Show the actual dimensions and allow analysis. |
| At least 99% of samples below luminance 12 and mean below 13 | Reject with lighting guidance. |
| At least 99% above luminance 247 and mean above 246 | Reject with exposure guidance. |
| Other usable photographs | Allow analysis. Crop identity is unverified. |

The automated checks cover corrupt input, black and white frames, small photos, WebP decoding, portrait/landscape padding and synthetic green, yellow and brown inputs. These fixtures verify engineering rules. A set of expert-reviewed phone photos is still needed to estimate false rejection rates. Blur rejection is disabled pending calibration. A separate optional suitability classifier can be injected through the quality service. No suitability model was supplied.

See [the final report](BlightScan_Final_Integration_And_Test_Report.md) for model identity, commands, device-test status and APK evidence.
