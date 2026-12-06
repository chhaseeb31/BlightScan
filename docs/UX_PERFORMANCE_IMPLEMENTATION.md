# BlightScan UX and performance update — 1.1.0+2

## Image storage

All new user-selected images use `CloudinaryService`: scan photos, profile photos, and community photos. Firebase stores app metadata and Cloudinary HTTPS URLs; Firebase Storage is no longer used by these upload paths. The shared uploader has no Cloudinary API secret. Scan history keeps a local image copy for offline use and upload retry. Old Firestore records with Firebase Storage URLs remain readable.

## Home and navigation

- Home and Community use the shared 24 dp horizontal page gutter. Other page-level surfaces should use `AppSpacing.pageHorizontal` when touched.
- The Quick Guidance carousel spans the display width and softly fades cards at both edges so partial cards read as scroll content. It remains horizontally swipeable.
- First-time users can continue as a guest. Guest scans are local; Profile offers account creation or sign-in later. Authenticated community posting remains account-only.
- The Android native launch window uses the app's green brand color while Flutter starts, replacing the white flash. It cannot shorten a cold install's first native build or model initialization.

## Weather

The Home card requests foreground location permission, then fetches current temperature, relative humidity, precipitation, and wind from Open-Meteo's forecast API. Permission denial, disabled GPS, network errors, or incomplete responses show a retry state. The card offers general moisture-aware crop-care reminders only; it is not a late-blight diagnosis and never recommends a pesticide from weather alone. Weather requires a location fix and internet access.

## Performance work

The existing model image decoding and resize run off the UI isolate. Cloud images now request decode dimensions near the rendered size in the community feed and scan/profile thumbnails, lowering avoidable memory use on lower-memory phones. This is an optimization, not a measured performance guarantee; release-mode startup, scrolling, image upload, and scan latency still need measurements on target low-end devices.

## Input gate and release status

The current photo check assesses file validity, image dimensions, and extreme brightness. It does **not** recognize plant species or reliably distinguish leaves from arbitrary objects. The bundled V3 classifier has the classes Healthy, Late Blight, and Other Tomato Conditions; its Other class is not a validated non-leaf detector. Ambiguous model results remain review-needed and should not be treated as a diagnosis. Do not claim that marigold or arbitrary plant leaves are supported by a tomato disease model.

Before a public deployment, verify the Cloudinary preset and all three upload paths on a real phone; evaluate false positives on non-leaf and non-tomato photos; measure startup/scroll/inference in profile or release mode on the vivo 1938 and another low-end device; and confirm release signing, privacy disclosures, and weather/location consent in the final build. The repository's existing QA reports describe which automated checks were run and which physical-device checks remain outstanding.
