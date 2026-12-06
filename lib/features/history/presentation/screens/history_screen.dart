import '../../../../core/widgets/app_feedback.dart';

import 'package:blightscan/core/localization/app_text.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/scan_history_service.dart';
import '../../../../core/utils/app_routes.dart';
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
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppPalette(context).primarySurface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    'Your crop journal',
                    style: AppTypography(context).headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  const AppText('Track every leaf, notice every change.'),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Chip(
                        avatar: const Icon(Icons.eco_outlined, size: 18),
                        label: AppText(
                          '${tr(context, 'Total scans')}: ${service.scans.length}',
                        ),
                      ),
                      Chip(
                        avatar: const Icon(
                          Icons.check_circle_outline,
                          size: 18,
                        ),
                        label: AppText(
                          '${tr(context, 'Healthy')}: ${service.scans.where((s) => s.isHealthy).length}',
                        ),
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

    return Dismissible(
      key: ValueKey('dismiss-${item.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        final shouldDelete = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const AppText('Delete scan?'),
            content: const AppText('This scan will be removed from history.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const AppText('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const AppText('Delete'),
              ),
            ],
          ),
        );
        if (shouldDelete == true) await onDelete();
        return false;
      },
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 20),
        child: const Icon(Icons.delete_outline, color: AppColors.error),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Container(
          decoration: BoxDecoration(
            color: AppPalette(context).surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppPalette(context).border.withValues(alpha: 0.6),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () =>
                context.push(AppRoutes.result, extra: item.toScanResult()),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: _HistoryImage(
                      path: item.displayImage,
                      statusColor: statusColor,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          item.diseaseName,
                          style: AppTypography(context).titleSmall
                              .copyWith(fontWeight: FontWeight.w700),
                        ),
                        _StatusChip(
                          label: item.status.toLowerCase() == 'diseased'
                              ? 'Suspected'
                              : item.status,
                          color: statusColor,
                        ),
                        const SizedBox(height: 6),
                        AppText(
                          '${tr(context, 'Model score')} · ${(item.confidenceScore * 100).round()}% · ${tr(context, item.cropName)}',
                          style: AppTypography(context).bodySmall.copyWith(
                            color: AppPalette(context).textSecondary,
                          ),
                        ),
                        if (item.isDemo)
                          const AppText(
                            'Sample result — not a diagnosis',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        if (!item.synced) const AppText('Saved on this device'),
                        if (!item.synced &&
                            !item.isDemo &&
                            item.userId != 'guest')
                          TextButton(
                            onPressed:
                                context.watch<ScanHistoryService>().syncing(
                                  item.id,
                                )
                                ? null
                                : () async {
                                    final service = context
                                        .read<ScanHistoryService>();
                                    bool uploaded;
                                    try {
                                      uploaded = await service.uploadScan(item);
                                    } catch (_) {
                                      uploaded = false;
                                    }
                                    if (context.mounted) {
                                      showAppFeedback(
                                        context,
                                        uploaded ? 'Scan uploaded' : 'Upload failed. Your local scan is safe.',
                                        uploaded
                                            ? FeedbackKind.success
                                            : FeedbackKind.warning,
                                      );
                                    }
                                  },
                            child: const AppText('Upload photo and result'),
                          ),
                        if (item.treatmentPlan.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          AppText(
                            'Treatment plan',
                            style: AppTypography(context).titleSmall,
                          ),
                          AppText(
                            item.treatmentPlan
                                .map((line) => tr(context, line))
                                .join('\n'),
                            style: AppTypography(context).bodySmall,
                          ),
                        ],
                        const SizedBox(height: 4),
                        AppText(
                          _formatTime(item.createdAt),
                          style: AppTypography(context).labelSmall.copyWith(
                            color: AppPalette(context).textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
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
        width: 72,
        height: 72,
        fit: BoxFit.cover,
        cacheWidth: (72 * MediaQuery.devicePixelRatioOf(context)).round(),
        errorBuilder: (_, __, ___) => const SizedBox(
          width: 72,
          height: 72,
          child: Icon(Icons.broken_image_outlined),
        ),
      );
    }
    final file = File(path);
    if (path.isNotEmpty && file.existsSync()) {
      final cacheSize = (72 * MediaQuery.devicePixelRatioOf(context)).round();
      return Image.file(
        file,
        width: 72,
        height: 72,
        fit: BoxFit.cover,
        cacheWidth: cacheSize,
      );
    }
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: statusColor,
          size: 28,
        ),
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
