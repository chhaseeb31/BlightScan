import 'dart:io';

import 'package:blightscan/core/localization/app_text.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/scan_history_service.dart';
import '../../../../core/utils/app_routes.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/gs_app_bar.dart';
import '../../../../core/widgets/gs_input_field.dart';
import '../../domain/models/scan_history_record.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reload();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    try {
      await context.read<ScanHistoryService>().loadScans();
    } catch (_) {
      if (mounted) {
        showAppFeedback(
          context,
          'Could not refresh history.',
          FeedbackKind.error,
        );
      }
    }
  }

  Future<bool> _delete(ScanHistoryRecord record) async {
    try {
      await context.read<ScanHistoryService>().deleteScan(record.id);
    } catch (_) {
      if (mounted) {
        showAppFeedback(
          context,
          'Could not delete this scan. Check your connection and try again.',
          FeedbackKind.error,
        );
      }
      return false;
    }
    if (!mounted) return true;
    showAppFeedback(context, 'Scan deleted.', FeedbackKind.success);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<ScanHistoryService>();

    return Scaffold(
      backgroundColor: AppPalette(context).background,
      appBar: const GSAppBar(title: 'Scan History'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              4,
              AppSpacing.pageHorizontal,
              10,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppPalette(context).surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppPalette(context).border.withValues(alpha: 0.7),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          tr(context, 'Your crop journal'),
                          style: AppTypography(context).titleSmall
                              .copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        AppText(
                          'Track & diagnose crop health',
                          style: AppTypography(context).bodySmall.copyWith(
                            color: AppPalette(context).textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    alignment: WrapAlignment.end,
                    children: [
                      _StatBadge(
                        icon: Icons.eco_outlined,
                        label:
                            '${tr(context, 'Total scans')}: ${service.scans.length}',
                        color: AppColors.primary,
                      ),
                      _StatBadge(
                        icon: Icons.check_circle_outline_rounded,
                        label:
                            '${tr(context, 'Healthy')}: ${service.scans.where((s) => s.isHealthy).length}',
                        color: AppColors.success,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageHorizontal,
              vertical: AppSpacing.sm,
            ),
            child: GSSearchBar(
              hint: 'Search by result or date...',
              controller: _searchController,
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (service.isLoading && service.scans.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                final query = _searchController.text.trim().toLowerCase();
                final records = service.scans.where((item) {
                  if (query.isEmpty) return true;
                  return item.diseaseName.toLowerCase().contains(query) ||
                      item.status.toLowerCase().contains(query) ||
                      item.cropName.toLowerCase().contains(query) ||
                      tr(context, item.diseaseName).contains(query) ||
                      item.createdAt.toIso8601String().contains(query);
                }).toList();

                if (records.isEmpty && query.isNotEmpty) {
                  return Center(
                    child: TextButton(
                      onPressed: () => setState(_searchController.clear),
                      child: const AppText('No matching scans. Clear search'),
                    ),
                  );
                }
                if (records.isEmpty) {
                  return _EmptyState(
                    onStart: () => context.push(AppRoutes.scan),
                  );
                }

                final grouped = _groupByDate(records);
                final rows = _buildRows(grouped);
                return RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.pageHorizontal,
                      vertical: AppSpacing.md,
                    ),
                    itemCount: rows.length,
                    itemBuilder: (context, index) => rows[index],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Map<DateTime, List<ScanHistoryRecord>> _groupByDate(
    List<ScanHistoryRecord> items,
  ) {
    final map = <DateTime, List<ScanHistoryRecord>>{};
    for (final item in items) {
      final key = DateTime(
        item.createdAt.year,
        item.createdAt.month,
        item.createdAt.day,
      );
      map.putIfAbsent(key, () => []).add(item);
    }
    return map;
  }

  List<Widget> _buildRows(Map<DateTime, List<ScanHistoryRecord>> grouped) {
    final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final rows = <Widget>[];
    for (final date in keys) {
      rows.add(_DateHeader(label: _formatDateLabel(date)));
      for (final item in grouped[date]!) {
        rows.add(
          _HistoryTile(
            key: ValueKey('history-${item.id}'),
            item: item,
            onDelete: () => _delete(item),
          ),
        );
      }
    }
    rows.add(const SizedBox(height: AppSpacing.massive));
    return rows;
  }

  String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    if (date == today) return 'Today';
    if (date == yesterday) return 'Yesterday';
    return '${_monthName(date.month)} ${date.day}, ${date.year}';
  }

  String _monthName(int month) {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return names[month - 1];
  }
}

class _DateHeader extends StatelessWidget {
  final String label;

  const _DateHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.md),
      child: Row(
        children: [
          AppText(
            label,
            style: AppTypography(context).labelMedium.copyWith(
              color: AppPalette(context).textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(height: 1, color: AppPalette(context).border),
          ),
        ],
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          AppText(
            label,
            style: AppTypography(context).labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final ScanHistoryRecord item;
  final Future<bool> Function() onDelete;

  const _HistoryTile({super.key, required this.item, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette(context);
    final statusColor = item.isHealthy
        ? palette.primaryDark
        : item.status.toLowerCase() == 'diseased'
        ? Theme.of(context).colorScheme.error
        : palette.textSecondary;

    final statusText = item.status.toLowerCase() == 'diseased'
        ? tr(context, 'Suspected')
        : tr(context, item.status);

    return Dismissible(
      key: ValueKey('dismiss-${item.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        final shouldDelete = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: AppText(tr(context, 'Delete scan?')),
            content: AppText(
              tr(context, 'This scan will be removed from history.'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: AppText(tr(context, 'Cancel')),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: AppText(tr(context, 'Delete')),
              ),
            ],
          ),
        );
        if (shouldDelete == true) await onDelete();
        return false;
      },
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 20),
        child: const Icon(Icons.delete_outline, color: AppColors.error),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Container(
          decoration: BoxDecoration(
            color: AppPalette(context).surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppPalette(context).border.withValues(alpha: 0.65),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () =>
                context.push(AppRoutes.result, extra: item.toScanResult()),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _HistoryImage(
                      path: item.displayImage,
                      statusColor: statusColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: AppText(
                                tr(context, item.diseaseName),
                                style: AppTypography(context).titleSmall
                                    .copyWith(fontWeight: FontWeight.w700),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _StatusChip(label: statusText, color: statusColor),
                          ],
                        ),
                        const SizedBox(height: 4),
                        AppText(
                          '${tr(context, 'Model score')} · ${(item.confidenceScore * 100).round()}% · ${tr(context, item.cropName)}',
                          style: AppTypography(context).bodySmall.copyWith(
                            color: AppPalette(context).textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 12,
                              color: AppPalette(context).textTertiary,
                            ),
                            const SizedBox(width: 4),
                            AppText(
                              _formatTime(item.createdAt),
                              style: AppTypography(context).labelSmall.copyWith(
                                color: AppPalette(context).textTertiary,
                                fontSize: 10,
                              ),
                            ),
                            if (item.isDemo) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 3,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: AppPalette(context).textTertiary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              AppText(
                                tr(context, 'Demo'),
                                style: AppTypography(context).labelSmall
                                    .copyWith(
                                      color: AppPalette(context).textTertiary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ] else if (!item.synced) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 3,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: AppPalette(context).textTertiary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.cloud_off_rounded,
                                size: 11,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 2),
                              AppText(
                                tr(context, 'Local'),
                                style: AppTypography(context).labelSmall
                                    .copyWith(
                                      color: AppColors.warning,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppPalette(context).iconDefault,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime date) {
    final hour = date.hour > 12
        ? date.hour - 12
        : (date.hour == 0 ? 12 : date.hour);
    final minute = date.minute.toString().padLeft(2, '0');
    final suffix = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }
}

class _HistoryImage extends StatelessWidget {
  final String path;
  final Color statusColor;

  const _HistoryImage({required this.path, required this.statusColor});

  @override
  Widget build(BuildContext context) {
    if (Uri.tryParse(path)?.scheme == 'https') {
      return Image.network(
        path,
        width: 60,
        height: 60,
        fit: BoxFit.cover,
        cacheWidth: (60 * MediaQuery.devicePixelRatioOf(context)).round(),
        errorBuilder: (_, __, ___) => const SizedBox(
          width: 60,
          height: 60,
          child: Icon(Icons.broken_image_outlined),
        ),
      );
    }
    if (path.isNotEmpty) {
      final cacheSize = (60 * MediaQuery.devicePixelRatioOf(context)).round();
      return Image.file(
        File(path),
        width: 60,
        height: 60,
        fit: BoxFit.cover,
        cacheWidth: cacheSize,
        errorBuilder: (_, __, ___) => Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.image_not_supported_outlined,
            color: statusColor,
            size: 24,
          ),
        ),
      );
    }
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        Icons.image_not_supported_outlined,
        color: statusColor,
        size: 24,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: AppText(
        label,
        style: AppTypography(context).labelSmall
            .copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onStart;

  const _EmptyState({required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.document_scanner_outlined,
              size: 64,
              color: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppText(
              'No scan history yet',
              style: AppTypography(context).headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            AppText(
              'Scan a tomato leaf to save your first diagnosis.',
              style: AppTypography(context).bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: 190,
              child: ElevatedButton(
                onPressed: onStart,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: AppText(
                  'Start Scan',
                  style: AppTypography(context).buttonText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
