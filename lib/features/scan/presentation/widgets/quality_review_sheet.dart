import 'package:blightscan/core/localization/app_text.dart';

import 'dart:ui';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/preferences_service.dart';
import '../../../../core/widgets/demo_banner.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/image_quality_classifier.dart';
import '../providers/scan_controller.dart';

class QualityReviewSheet extends StatelessWidget {
  final ScanController controller;
  final VoidCallback onStartAnalysis;

  const QualityReviewSheet({
    super.key,
    required this.controller,
    required this.onStartAnalysis,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final classification = controller.qualityClassification;

    if (classification == null) {
      return _buildLoadingCard(context);
    }

    final level = classification.level;
    final showAlerts =
        appPreferences.scanQualityAlerts || !classification.isAcceptable;
    final accentColor = showAlerts ? _getAccentColor(level) : AppColors.primary;
    final icon = showAlerts ? _getIcon(level) : Icons.image_outlined;
    final title = showAlerts ? _getTitle(level) : 'Review your photo';
    final subtitle = showAlerts
        ? _getSubtitle(level)
        : 'Check that the leaf is clearly visible.';
    final isAcceptable = classification.isAcceptable;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (AppConfig.enableDemoMode && AppConfig.usesFallbackModel)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: DemoBanner(),
                ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: accentColor, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          title,
                          style: AppTypography(context).titleMedium
                              .copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        AppText(
                          subtitle,
                          style: AppTypography(context).bodySmall.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.74,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const AppText(
                'Photo checks review image size and lighting. They cannot identify a leaf or plant type. Scan tomato leaves; other images may be misclassified.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (showAlerts ? classification.suggestions : <String>[])
                    .map((s) => _SuggestionChip(label: s))
                    .toList(),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (level != ImageQualityLevel.poor || isAcceptable)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: controller.isBusy ? null : controller.retake,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const AppText('Retake'),
                      ),
                    ),
                  if (level != ImageQualityLevel.poor || isAcceptable)
                    const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: controller.isBusy
                          ? null
                          : !isAcceptable
                          ? controller.retake
                          : onStartAnalysis,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: AppColors.textOnPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: AppText(
                        (level == ImageQualityLevel.poor && !isAcceptable)
                            ? 'Retake'
                            : (level == ImageQualityLevel.good
                                  ? 'Analyze'
                                  : 'Analyze Anyway'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingCard(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface
                .withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant
                  .withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'Checking quality...',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    AppText(
                      'Analyzing your capture',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getAccentColor(ImageQualityLevel level) {
    switch (level) {
      case ImageQualityLevel.good:
        return AppColors.success;
      case ImageQualityLevel.moderate:
        return AppColors.warning;
      case ImageQualityLevel.poor:
        return AppColors.error;
    }
  }

  IconData _getIcon(ImageQualityLevel level) {
    switch (level) {
      case ImageQualityLevel.good:
        return Icons.verified_rounded;
      case ImageQualityLevel.moderate:
        return Icons.warning_amber_rounded;
      case ImageQualityLevel.poor:
        return Icons.error_outline_rounded;
    }
  }

  String _getTitle(ImageQualityLevel level) {
    switch (level) {
      case ImageQualityLevel.good:
        return 'Size and lighting look OK';
      case ImageQualityLevel.moderate:
        return 'Review photo';
      case ImageQualityLevel.poor:
        return 'Photo needs attention';
    }
  }

  String _getSubtitle(ImageQualityLevel level) {
    switch (level) {
      case ImageQualityLevel.good:
        return 'Check that the leaf is clearly visible.';
      case ImageQualityLevel.moderate:
        return 'You can analyze this photo or choose a clearer one.';
      case ImageQualityLevel.poor:
        return 'Try capturing a clearer image';
    }
  }
}

class _SuggestionChip extends StatelessWidget {
  final String label;
  const _SuggestionChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: AppText(
        label,
        style: AppTypography(context).bodySmall.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.86),
        ),
      ),
    );
  }
}
