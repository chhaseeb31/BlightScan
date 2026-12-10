# Changelog

## 1.2.0+4 - December 10, 2026


- Add a V4 dual-model scanner behind `BLIGHTSCAN_V4`. V3 remains the default.
- Validate the V4 model checksums and tensor contracts. Gate leaf identity before running the ten-class disease classifier.
- Record Flutter tests, APK build blockers, and pending Android device checks in `BlightScan_V4_10_Integration_Test_Report.md`.

## 1.1.1+3 - December 10, 2026


- Preserve the pre-V4 Home and scan History updates.
- Keep the original fallback model artifact available for rollback. V3 is the active scanner.

## 1.1.0+2 - December 6, 2026

- Route scan, profile, and community photo uploads through one Cloudinary uploader. Firebase keeps HTTPS image URLs and app records, not image bytes.
- Add a location-aware home weather card with temperature, humidity, rainfall, wind, and cautious crop-care context. No pesticide application is recommended from a forecast alone.
- Standardize Home and Community page gutters, extend the guidance carousel to screen edges with a soft fade, and reduce network-image decode sizes for feed and thumbnail images.
- Let growers enter the app as guests and offer sign-up/log-in from Profile. Brand the Android native launch window to remove the white flash before Flutter renders.
- Clarify that the current photo check assesses image quality and does not prove plant identity.
- See `docs/UX_PERFORMANCE_IMPLEMENTATION.md` for implementation details and deployment checks.

## December 4, 2026 — Uploaded snapshot continuation

- Verified the already integrated V3-08 model and matching labels/metadata against the supplied nested patch. Original Model B retained.
- Hardened camera initialization/resume/disposal, same-photo snapshot use for quality/inference/history, result persistence and local History merging.
- Added experimental score/crop warnings, measured brightness and Urdu strings, explicit disabled suitability check, regression tests and an Android acceptance checklist.
- No V4 training, credential changes, or backend rule changes. Current-session model identity and serialized tensor contract passed; Dart/Flutter/Android execution remains NOT RUN because SDKs are unavailable. See `BlightScan_Final_Integration_And_Test_Report.md`.

## November 21, 2026 — Analyzer cleanup and regression gates

- Resolve all 167 reported diagnostics through supported Material UI/localization migration and code fixes; remove deprecation suppressions instead of hiding notices.
- Upgrade `material_ui` to 1.11.1, adopt `RadioGroup` for theme selection, and declare the tested Flutter/Dart minimum versions.
- Add a pinned Flutter 3.50.0 GitHub workflow and a local verification script that enforce formatting, zero analyzer diagnostics and regression tests using locked dependencies.
- Update Android tooling to Gradle 9.5.0, AGP 9.3.1 and Kotlin 2.4.20, and enable built-in Kotlin. Debug APK builds successfully; remaining third-party native notices are recorded in the readiness report.
- Verification: strict analysis reports no issues; all 109 tests pass. See `READINESS_STATUS.md` for remaining production requirements.

## November 21, 2026 — Profile editing, themes, Urdu and demo previews

- Add profile photo viewing/zoom, camera or gallery selection, square crop/rotation, and explicit preview confirmation before Cloudinary upload.
- Keep email/password authentication; require a phone number in signup. Save editable name, phone and farm location with a masked Firestore update, while keeping Tomato read-only and preserving edited names across sign-ins.
- Detect location with foreground permission and reverse geocoding; support manual entry and corrections when permission, GPS or address lookup is unavailable.
- Persist System/Light/Dark theme, English/Urdu language and scan-quality alert preferences. Connect theme and locale to the app root and migrate screens to semantic colors, localized labels and directional layout.
- Bundle the existing Jameel Noori Nastaleeq font for Urdu and official DM Sans with its OFL license for offline English typography.
- Refresh Home guidance cards and profile photo, History summary/cards, and notification presentation. Replace the community hero leaf icon with the existing tomato artwork.
- Consolidate the duplicate account-security/settings menu. Remove the technical profile message and live-chat placeholder. Make help search filter FAQs in either language and provide an email draft flow with an explicitly reserved placeholder address.
- Add clearly labeled on-device sample notifications/community posts and scan results. Sample scans are never uploaded as real Firestore diagnoses and do not schedule treatment reminders. Set `--dart-define=DEMO_MODE=false` to disable new demo content; trained inference still requires the actual model integration.
- Add checks for preference persistence, immediate theme/language switching, required phone fields, masked profile saves, and 11 screens at 320/390px in both languages and themes.
- Verification: 109 tests pass, including 88 screen/language/theme/width combinations. Analysis has no errors or warnings (informational lint/deprecation notices remain). Android debug APK builds successfully.
- Physical camera/crop/GPS and live Cloudinary upload checks remain pending without a connected Android device. Email support requires replacing `support@blightscan.example` with the official address.

## November 21, 2026 — Community refresh and Cloudinary image persistence

### Community experience
- Redesign the community feed with clearer post cards, a composer entry point, search, and Latest, Most liked, My posts, and With photos filters.
- Use the existing BlightScan color palette throughout the redesigned screen.
- Cover compact-screen layout, search, and feed filters with a widget regression test.

### Cloudinary and Firestore
- Add a shared unsigned multipart Cloudinary uploader with secure URL validation, timeout handling, and failure results.
- Upload leaf photos after successful classification and save the image URL, prediction, confidence, treatment steps, user ID, and server-generated timestamp to the top-level scan_history collection.
- Preserve legacy history reads and retain pending scans and durable local photos for retry after upload or sync failures.
- Display network images and saved treatment plans in History, with network image support in Home, Result, and Treatment screens.
- Add editable profile avatars that save Cloudinary photo URLs to the user's Firestore document without overwriting other profile fields.
- Surface history deletion failures and deploy owner-only scan_history rules.
- Document the storage flow, changed files, and verification limits in CLOUDINARY_INTEGRATION.md.

### Dependencies and verification
- Update Flutter metadata and the dependency lockfile, adopt the material_ui entry-point import, and add path_provider as a direct dependency for persistent scan photos. The http package was already available.
- Add regression coverage for Cloudinary multipart uploads and failures, Firestore history fields and user filters, and profile picture persistence.
- November 21 pre-push checks: all 98 tests passed; Flutter analysis completed with no errors or warnings and 59 informational lint/deprecation notices; staged whitespace checks passed.
- Android system Back changes and their regression coverage are detailed in the November 20 entry below.

### Remaining verification
- Confirm a live Cloudinary upload on a device; automated upload checks use mocked HTTP responses.
- Integrate the trained AI model before validating real leaf classification. Fallback diagnoses remain disabled.
- Community post photos still use their existing Firebase Storage flow; the Cloudinary change covers scan and profile images.

## November 20, 2026 — Android system Back

- Handle Android Back at shell tab roots through BackButtonListener because go_router 13 skips the root PopScope callback.
- Community, History, and Profile return to Home and save Home as the restoration destination. Back from Home retains normal Android exit behavior.
- Pushed scan/detail routes and dialogs are handled by the router before tab fallback. Background/resume preserves the current tab.
- Four navigation regression tests pass, covering tab roots, Home exit dispatch, saved restoration destination, nested details, scan, dialogs, and background/resume. Physical device verification is pending because no phone was connected.


## November 2026 — authentication, community, and scan reliability

### Authentication and startup
- Validate Firebase identity responses and provision the canonical user profile before publishing a signed-in session.
- Surface profile/authentication failures and allow sign-in retry after incomplete signup provisioning.
- Refresh expiring ID tokens, coalesce concurrent refreshes, and preserve the remember-me choice.
- Keep saved credentials on temporary restoration network failures.
- Render splash without the previous five-second initialization race, and navigate after session readiness.

### Community and Firebase
- Add deployable Firestore and Storage rules through firebase.json.
- Correct the /posts versus /community_posts permission mismatch while retaining legacy collection access.
- Preserve post fields when liking with a PATCH update mask; constrain changes to the current user's like membership.
- Add loading/error states, timeouts, duplicate-like guards, and rollback on failed updates.
- Upload JPEG/PNG photos using the REST session token under user-owned folders with a 10 MB limit and useful failure messages.
- Add the read-only rules inspection/backup helper and backend setup documentation.

### Scan, history, and notifications
- Preserve gallery selection across Android lifecycle transitions and restart the camera after retake.
- Handle preparation failures in the scan screen.
- Refresh history request tokens and clear cached history when accounts change.
- Remove fabricated demo reminders and prevent delayed reminders from crossing accounts.
- Block unreliable fallback diagnoses until a trained model is integrated.
- Dispose the post caption controller and guard repeated submissions/unmounted picker results.

### Configuration and verification
- Update Android Gradle/Kotlin configuration, Flutter metadata, Firebase dependencies, lockfile, and generated platform plugin registrations.
- Extend tests for identity/profile handling, token refresh, community request authentication and update masks, uploads, missing models, and notifications.
- November 14 checks: 88 suite tests plus one notification regression test passed; debug APK built and installed; saved login, Home screen, and community HTTP 200 verified on vivo 1938.
- Analysis passed with non-fatal Material deprecation notices. Debug frame drops and build-tool migration warnings remain.

### Remaining setup
- Complete billing/default Storage bucket setup, deploy storage.rules, and verify a live upload.
- Supply and integrate the trained model, labels, preprocessing, and output mapping.
- Complete release signing, performance profiling, and broader end-to-end testing. Comment counts are currently local updates rather than a server-maintained aggregate.

Generated build reports and temporary pre-upgrade backup files are local artifacts, not part of this source update.
