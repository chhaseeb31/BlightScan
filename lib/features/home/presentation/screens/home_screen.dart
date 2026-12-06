import '../../../../core/widgets/app_feedback.dart';

import 'package:blightscan/core/localization/app_text.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/auth_session_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/scan_history_service.dart';
import '../../../../core/services/weather_service.dart';
import '../../../../core/utils/app_routes.dart';
import '../../../history/domain/models/scan_history_record.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refresh();
      context.read<AuthSessionService>().loadProfileDetails().catchError(
        (_) {},
      );
    });
  }

  Future<void> _refresh() async {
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

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthSessionService>();
    final firstName = session.isSignedIn
        ? session.displayName.split(' ').first
        : 'Farmer';
    final historyService = context.watch<ScanHistoryService>();

    return Scaffold(
      backgroundColor: AppPalette(context).background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.pageVertical,
              AppSpacing.pageHorizontal,
              AppSpacing.xxxl,
            ),
            children: [
              _HomeHeader(firstName: firstName),
              const SizedBox(height: 24),
              const _HeroScanCard(),
              const SizedBox(height: 20),
              const _WeatherCard(),
              const SizedBox(height: 24),
              _LastScanSection(
                scans: historyService.scans,
                isLoading: historyService.isLoading,
              ),
              const SizedBox(height: 24),
              const _GuidanceSection(),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final String firstName;

  const _HomeHeader({required this.firstName});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthSessionService>();
    final notifications = context.watch<NotificationService>();

    return Row(
      children: [
        GestureDetector(
          onTap: () => context.go(AppRoutes.profile),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppPalette(context).primarySurface,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: ClipOval(
              child: session.photoUrl == null
                  ? const Icon(
                      Icons.person_rounded,
                      color: AppColors.primary,
                      size: 26,
                    )
                  : Image.network(
                      session.photoUrl!,
                      fit: BoxFit.cover,
                      cacheWidth: 144,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.person_rounded,
                        color: AppColors.primary,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                'Hello, $firstName',
                style: AppTypography(context).headlineSmall
                    .copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              AppText(
                'Grow healthy tomatoes today',
                style: AppTypography(context).bodySmall
                    .copyWith(color: AppPalette(context).textSecondary),
              ),
            ],
          ),
        ),
        Stack(
          children: [
            IconButton(
              onPressed: () => context.push(AppRoutes.notifications),
              icon: const Icon(Icons.notifications_none_rounded, size: 26),
              color: AppPalette(context).textPrimary,
            ),
            if (notifications.unreadCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: AppText(
                    '${notifications.unreadCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HeroScanCard extends StatelessWidget {
  const _HeroScanCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 10),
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
                  'Detect Tomato Late Blight Early',
                  style: AppTypography(context).headlineMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                AppText(
                  'Scan a clear tomato leaf image and get result, confidence, treatment, and prevention guidance.',
                  style: AppTypography(context).bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () => context.push(AppRoutes.scan),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: const AppText(
                    'Start Scan',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Image.asset(
            'assets/icons/tomato.png',
            width: 86,
            height: 86,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class _GuidanceSection extends StatelessWidget {
  const _GuidanceSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              AppText(
                'Quick Guidance',
                style: AppTypography(context).titleMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Transform.translate(
          offset: const Offset(-AppSpacing.pageHorizontal, 0),
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: MediaQuery.sizeOf(context).width,
            maxWidth: MediaQuery.sizeOf(context).width,
            child: SizedBox(
              width: MediaQuery.sizeOf(context).width,
              height: Localizations.localeOf(context).languageCode == 'ur'
                  ? 220
                  : 185,
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [
                    Colors.transparent,
                    Colors.black,
                    Colors.black,
                    Colors.transparent,
                  ],
                  stops: [0, .055, .945, 1],
                ).createShader(bounds),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: const [
                    _GuidanceCard(
                      icon: Icons.water_drop_rounded,
                      title: 'Watering',
                      subtitle: 'Avoid wet leaves to prevent blight.',
                      color: AppColors.info,
                    ),
                    SizedBox(width: 16),
                    _GuidanceCard(
                      icon: Icons.eco_rounded,
                      title: 'Leaf Care',
                      subtitle: 'Prune bottom leaves for airflow.',
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 16),
                    _GuidanceCard(
                      icon: Icons.health_and_safety_rounded,
                      title: 'Treatment',
                      subtitle: 'Confirm disease before choosing a treatment.',
                      color: AppColors.warning,
                    ),
                    SizedBox(width: 16),
                    _GuidanceCard(
                      icon: Icons.shield_rounded,
                      title: 'Prevention',
                      subtitle: 'Use disease-resistant varieties.',
                      color: AppColors.success,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WeatherCard extends StatefulWidget {
  const _WeatherCard();

  @override
  State<_WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<_WeatherCard> {
  late final WeatherService _service;
  late Future<FarmWeather> _weather;

  @override
  void initState() {
    super.initState();
    _service = WeatherService();
    _weather = _service.currentForDeviceLocation();
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {
    _weather = _service.currentForDeviceLocation();
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: AppPalette(context).surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette(context).border),
      ),
      child: FutureBuilder<FarmWeather>(
        future: _weather,
        builder: (context, snapshot) {
          final weather = snapshot.data;
          final issue = snapshot.error is WeatherLocationException
              ? (snapshot.error! as WeatherLocationException).issue
              : null;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.wb_cloudy_outlined,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppText(
                      'Weather near your farm',
                      style: AppTypography(context).titleSmall
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: tr(context, 'Refresh weather'),
                    visualDensity: VisualDensity.compact,
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const LinearProgressIndicator(minHeight: 2)
              else if (weather == null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppText(
                        'Allow location access to see local weather and crop-care tips.',
                        style: AppTypography(context).bodySmall
                            .copyWith(color: AppPalette(context).textSecondary),
                      ),
                    ),
                    TextButton(
                      onPressed: issue == WeatherLocationIssue.serviceDisabled
                          ? _service.openLocationSettings
                          : issue ==
                                WeatherLocationIssue.permissionPermanentlyDenied
                          ? _service.openAppSettings
                          : _refresh,
                      child: AppText(
                        issue == WeatherLocationIssue.serviceDisabled ||
                                issue ==
                                    WeatherLocationIssue
                                        .permissionPermanentlyDenied
                            ? 'Open settings'
                            : 'Try again',
                      ),
                    ),
                  ],
                )
              else ...[
                Wrap(
                  spacing: 18,
                  runSpacing: 8,
                  children: [
                    _WeatherValue(
                      icon: Icons.thermostat_rounded,
                      value: '${weather.temperatureC.round()} °C',
                    ),
                    _WeatherValue(
                      icon: Icons.water_drop_outlined,
                      value:
                          '${weather.humidityPercent}% ${tr(context, 'humidity')}',
                    ),
                    _WeatherValue(
                      icon: Icons.grain_rounded,
                      value: '${weather.precipitationMm.toStringAsFixed(1)} mm',
                    ),
                    _WeatherValue(
                      icon: Icons.air_rounded,
                      value: '${weather.windKph.round()} km/h',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AppText(
                  weather.wetOrHumid
                      ? 'Wet or humid conditions can favor disease spread. Keep leaves dry and inspect plants; confirm treatment with a local agriculture expert.'
                      : 'Water at soil level and keep checking plants. Weather is a guide, not a disease diagnosis.',
                  style: AppTypography(context).bodySmall.copyWith(
                    color: AppPalette(context).textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 5),
                AppText(
                  'Weather estimate · Open-Meteo',
                  style: AppTypography(context).bodySmall.copyWith(
                    color: AppPalette(context).textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _WeatherValue extends StatelessWidget {
  const _WeatherValue({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: AppPalette(context).textSecondary),
      const SizedBox(width: 4),
      AppText(value, style: AppTypography(context).bodySmall),
    ],
  );
}

class _GuidanceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _GuidanceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 178,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette(context).surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette(context).border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          AppText(
            title,
            style: AppTypography(context).titleSmall
                .copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          AppText(
            subtitle,
            style: AppTypography(context).bodySmall
                .copyWith(fontSize: 11, height: 1.3),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _LastScanSection extends StatelessWidget {
  final List<ScanHistoryRecord> scans;
  final bool isLoading;

  const _LastScanSection({required this.scans, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    final last = scans.isEmpty ? null : scans.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppText('Recent Scan', style: AppTypography(context).titleMedium),
            const Spacer(),
            TextButton(
              onPressed: () => context.go(AppRoutes.history),
              child: const AppText('View all'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (isLoading)
          const _Card(child: Center(child: CircularProgressIndicator()))
        else if (last == null)
          _Card(
            child: Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  color: AppPalette(context).textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppText(
                    'No saved scans yet. Start your first tomato leaf diagnosis.',
                    style: AppTypography(context).bodyMedium
                        .copyWith(color: AppPalette(context).textSecondary),
                  ),
                ),
              ],
            ),
          )
        else
          _LastScanTile(record: last),
      ],
    );
  }
}

class _LastScanTile extends StatelessWidget {
  final ScanHistoryRecord record;

  const _LastScanTile({required this.record});

  @override
  Widget build(BuildContext context) {
    final color = record.isHealthy
        ? AppPalette(context).primaryDark
        : record.status == 'diseased'
        ? Theme.of(context).colorScheme.error
        : AppPalette(context).textSecondary;
    return _Card(
      onTap: () => context.push(AppRoutes.result, extra: record.toScanResult()),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: _HistoryImage(path: record.displayImage),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  record.diseaseName,
                  style: AppTypography(context).titleSmall
                      .copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                AppText(
                  '${tr(context, 'Model score')} · ${(record.confidenceScore * 100).round()}% · ${tr(context, record.cropName)}',
                  style: AppTypography(context).bodySmall
                      .copyWith(color: AppPalette(context).textSecondary),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(100),
            ),
            child: AppText(
              record.isDemo ? 'Demo' : record.status,
              style: AppTypography(context).labelSmall
                  .copyWith(color: color, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryImage extends StatelessWidget {
  final String path;

  const _HistoryImage({required this.path});

  @override
  Widget build(BuildContext context) {
    if (Uri.tryParse(path)?.scheme == 'https') {
      return Image.network(
        path,
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        cacheWidth: (64 * MediaQuery.devicePixelRatioOf(context)).round(),
        errorBuilder: (_, __, ___) => const SizedBox(
          width: 64,
          height: 64,
          child: Icon(Icons.broken_image_outlined),
        ),
      );
    }
    final file = File(path);
    if (path.isNotEmpty && file.existsSync()) {
      final cacheSize = (64 * MediaQuery.devicePixelRatioOf(context)).round();
      return Image.file(
        file,
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        cacheWidth: cacheSize,
      );
    }
    return Container(
      width: 64,
      height: 64,
      color: AppPalette(context).primarySurface,
      child: const Icon(
        Icons.image_not_supported_outlined,
        color: AppColors.primary,
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _Card({required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette(context).surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppPalette(context).border.withValues(alpha: 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: content,
      ),
    );
  }
}
