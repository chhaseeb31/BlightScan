import 'package:blightscan/core/localization/app_text.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/auth_session_service.dart';
import '../../../../core/services/cloudinary_service.dart';

class ProfilePhotoAvatar extends StatefulWidget {
  const ProfilePhotoAvatar({super.key, required this.radius});
  final double radius;
  @override
  State<ProfilePhotoAvatar> createState() => _ProfilePhotoAvatarState();
}

class _ProfilePhotoAvatarState extends State<ProfilePhotoAvatar> {
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await context.read<AuthSessionService>().loadProfileDetails();
      } catch (_) {
        /* Keep the avatar usable when offline. */
      }
    });
  }

  Future<void> _showOptions() async {
    final url = context.read<AuthSessionService>().photoUrl;
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: AppText(
                'Profile picture',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            if (url != null)
              ListTile(
                leading: const Icon(Icons.fullscreen),
                title: const AppText('View picture'),
                onTap: () => Navigator.pop(context, 'view'),
              ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const AppText('Choose from gallery'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const AppText('Take a photo'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (!mounted || source == null) return;
    if (source == 'view' && url != null) {
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog.fullscreen(
          child: Scaffold(
            appBar: AppBar(title: const AppText('Profile picture')),
            body: Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4,
                child: Image.network(
                  url,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.broken_image_outlined, size: 64),
                ),
              ),
            ),
          ),
        ),
      );
      return;
    }
    await _pickPhoto(
      source == 'camera' ? ImageSource.camera : ImageSource.gallery,
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final session = context.read<AuthSessionService>();
    final uid = session.currentUser?.uid;
    if (_busy || uid == null) return;
    setState(() => _busy = true);
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (image == null || !mounted || session.currentUser?.uid != uid) return;
      final cropped = await ImageCropper().cropImage(
        sourcePath: image.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        maxWidth: 1000,
        maxHeight: 1000,
        compressQuality: 88,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: tr(context, 'Adjust profile picture'),
            toolbarColor: AppColors.primary,
            backgroundColor: Theme.of(context).colorScheme.surface,
            toolbarWidgetColor: Colors.white,
            lockAspectRatio: true,
            hideBottomControls: false,
          ),
          IOSUiSettings(
            title: 'Adjust profile picture',
            aspectRatioLockEnabled: true,
          ),
        ],
      );
      if (cropped == null || !mounted || session.currentUser?.uid != uid) {
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const AppText('Preview profile picture'),
          content: ClipOval(
            child: Image.file(
              File(cropped.path),
              width: 220,
              height: 220,
              fit: BoxFit.cover,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const AppText('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const AppText('Save picture'),
            ),
          ],
        ),
      );
      if (confirmed != true || session.currentUser?.uid != uid) return;
      final url = await CloudinaryService().uploadImage(File(cropped.path));
      if (url == null) throw StateError('Image upload failed.');
      await session.saveProfilePhoto(uid, url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('Profile picture updated.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText(
              'Could not save your profile picture. Check your connection and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = context.watch<AuthSessionService>().photoUrl;
    final fallback = Icon(
      Icons.person,
      size: widget.radius,
      color: AppColors.primary,
    );
    return Tooltip(
      message: tr(context, 'Change profile picture'),
      child: InkWell(
        onTap: _busy ? null : _showOptions,
        customBorder: const CircleBorder(),
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            CircleAvatar(
              radius: widget.radius,
              backgroundColor: AppPalette(context).primarySurface,
              child: ClipOval(
                child: url == null
                    ? fallback
                    : Image.network(
                        url,
                        width: widget.radius * 2,
                        height: widget.radius * 2,
                        fit: BoxFit.cover,
                        cacheWidth:
                            (widget.radius *
                                    2 *
                                    MediaQuery.devicePixelRatioOf(context))
                                .round(),
                        errorBuilder: (_, __, ___) => fallback,
                      ),
              ),
            ),
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primary,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.edit, size: 18, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
