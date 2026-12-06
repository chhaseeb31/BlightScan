# Cloudinary image integration

BlightScan uses Cloudinary for user-uploaded scan photos, profile pictures, and community post photos. The unsigned image preset is configured in `lib/core/services/cloudinary_service.dart`. Firebase stores the resulting HTTPS URLs and the surrounding app records; it does not store the image bytes. Firebase continues to handle authentication and app data.

The shared uploader sends multipart `file` and `upload_preset` fields, optionally adds an owner-scoped folder, checks the returned `secure_url`, and never embeds a Cloudinary API secret. Current folders include `community_posts/{uid}`. Scan photos keep a durable on-device copy so History can retry a failed upload. Profile and community flows surface upload errors before saving a URL.

Successful scan history records are written to `/scan_history/{scanId}` with `userId`, `imageUrl`, `prediction`, `confidence`, `treatmentPlan`, and a server timestamp. Legacy `/users/{uid}/scans` records remain readable. Existing community records with Firebase Storage URLs remain displayable; new photos use Cloudinary.

## Operational checks

- Confirm the unsigned preset is enabled for image uploads and has a strict upload-size/format policy in Cloudinary.
- Run one real upload each for a scan, profile picture, and community post on a device with network access.
- Verify the URLs are HTTPS and render after an app restart and on another signed-in device.
- Deleting a Firestore record does not delete its Cloudinary asset. Secure asset deletion needs a trusted backend; never put an API secret in Flutter.

Automated uploader checks use mocked HTTP responses and do not verify the account's live preset. Offline classification does not require Cloudinary; history synchronization and community/profile uploads do require network access.
