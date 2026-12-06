import 'package:material_ui/material_ui.dart';

import '../localization/app_text.dart';

enum FeedbackKind { success, info, warning, error }

void showAppFeedback(BuildContext context, String message, FeedbackKind kind) {
  final colors = Theme.of(context).colorScheme;
  final (icon, background, foreground) = switch (kind) {
    FeedbackKind.success => (
      Icons.check_circle_outline,
      colors.primaryContainer,
      colors.onPrimaryContainer,
    ),
    FeedbackKind.error => (
      Icons.error_outline,
      colors.errorContainer,
      colors.onErrorContainer,
    ),
    FeedbackKind.warning => (
      Icons.warning_amber_rounded,
      colors.tertiaryContainer,
      colors.onTertiaryContainer,
    ),
    FeedbackKind.info => (
      Icons.info_outline,
      colors.secondaryContainer,
      colors.onSecondaryContainer,
    ),
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            Icon(icon, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: AppText(message, style: TextStyle(color: foreground)),
            ),
          ],
        ),
      ),
    );
}
