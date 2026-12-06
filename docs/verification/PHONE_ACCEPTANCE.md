# Physical Android acceptance — NOT RUN in this handover

Use the actual phone and an APK generated from this revised source. Do not treat an older APK as evidence of this revision. Preserve existing device history and use the same signing key for upgrades. If Android refuses the upgrade, do not uninstall without backing up data.

1. Record date, device model, Android version, APK hash, app version, and model SHA-256.
2. Fresh app launch in airplane mode: select Continue offline; open Scan and History.
3. Gallery: use a new, clearly visible real tomato-leaf JPEG/PNG. Record all three scores, result state, time to result, and screenshot. Repeat with another distinctly different real leaf.
4. Camera: grant permission and capture a new leaf. Deny permission in settings and verify gallery fallback. Test cancel, retake, repeated scans, flash, background/resume during camera initialization and during inference.
5. Invalid photos: black, white, corrupt/unreadable, tiny, over-size, unsupported. Must show error/retake and must not create an AI result. Severe blur rejection is not enabled; record behavior. Brown/yellow/pale valid leaves should not be rejected for color.
6. Non-tomato/irrelevant photo: app must explicitly state crop identity is unverified. The closed-set model can still return high scores; this is a known limitation, not a verified rejection capability.
7. Verify all three scores and measured brightness, actual submitted image, educational guidance and warning on results. Review uncertain output; no specific chemical recommendation.
8. Reopen History after process restart in airplane mode; check image, score/brightness retention, delete local record, navigation, theme changes, and Urdu RTL on small display.
9. Optional online sync: use a test account and explicit upload only. Verify local score/brightness data remains after remote merge. Remote-only old records may lack these fields.
10. Reference parity: in a TensorFlow-capable Python environment from project root run `python tool/reference_scores.py --parity-output parity.json`. Then with device connected run `flutter test integration_test/offline_model_test.dart -d DEVICE_ID --dart-define-from-file=parity.json`. Save actual reference/device values and absolute deltas. These synthetic PNG fixtures validate numerical integration only, not disease accuracy.

| Case | Actual result | Evidence | PASS / FAIL / NOT RUN |
| --- | --- | --- | --- |
| Fresh airplane-mode gallery | | | NOT RUN |
| Fresh airplane-mode camera | | | NOT RUN |
| Permission denied / gallery cancel | | | NOT RUN |
| Invalid input checks | | | NOT RUN |
| Repeated scans / lifecycle | | | NOT RUN |
| History survives restart | | | NOT RUN |
| Urdu / dark-light / navigation | | | NOT RUN |
| Three-file reference parity | | | NOT RUN |
| Latency (target approx. 3 seconds, record actual) | | | NOT RUN |
