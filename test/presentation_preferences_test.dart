import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:blightscan/core/services/auth_session_service.dart';
import 'package:blightscan/core/services/notification_service.dart';
import 'package:blightscan/core/services/preferences_service.dart';
import 'package:blightscan/core/services/scan_history_service.dart';
import 'package:blightscan/core/repositories/scan_history_repository.dart';
import 'package:blightscan/core/data_sources/scan_history_local_data_source.dart';
import 'package:blightscan/core/data_sources/scan_history_remote_data_source.dart';
import 'package:blightscan/core/theme/app_theme.dart';
import 'package:blightscan/features/community/data/services/community_service.dart';
import 'package:blightscan/features/community/presentation/screens/community_screen.dart';
import 'package:blightscan/features/home/presentation/screens/home_screen.dart';
import 'package:blightscan/features/history/presentation/screens/history_screen.dart';
import 'package:blightscan/features/profile/presentation/screens/profile_screen.dart';
import 'package:blightscan/features/profile/presentation/screens/personal_information_screen.dart';
import 'package:blightscan/features/auth/presentation/screens/signup_screen.dart';
import 'package:blightscan/features/settings/presentation/screens/settings_screen.dart';
import 'package:blightscan/features/help/presentation/screens/help_screen.dart';
import 'package:blightscan/features/notifications/presentation/screens/notification_screen.dart';
import 'package:blightscan/features/history/domain/models/scan_history_record.dart';
import 'package:blightscan/features/result/presentation/screens/result_screen.dart';
import 'package:blightscan/features/result/presentation/screens/treatment_plan_screen.dart';

class PreviewHistory extends ScanHistoryService {
  PreviewHistory(AuthSessionService auth)
    : super(
        authSession: auth,
        repository: ScanHistoryRepository(
          localDataSource: ScanHistoryLocalDataSource(),
          remoteDataSource: ScanHistoryRemoteDataSource(),
        ),
      );
  @override
  Future<void> loadScans() async {}
  @override
  List<ScanHistoryRecord> get scans => [
    ScanHistoryRecord(
      id: 'sample',
      userId: 'guest',
      imagePath: '',
      diseaseName: 'Tomato Late Blight',
      cropName: 'Tomato',
      confidenceScore: .92,
      severity: 'high',
      status: 'diseased',
      description: 'Sample result — not a diagnosis',
      createdAt: DateTime(2026, 11, 21),
      treatmentPlan: [
        'Sample plan: inspect the leaves and consult an agricultural expert.',
      ],
      isDemo: true,
    ),
  ];
}

class PreviewCommunity extends CommunityService {
  PreviewCommunity(AuthSessionService auth)
    : super(authSession: auth, enableDemo: true);
  @override
  Future<void> loadPosts() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/geolocator'),
          (call) async => false,
        );
  });
  testWidgets(
    'settings immediately switches the whole app theme and Urdu direction',
    (tester) async {
      appPreferences.themeMode = ThemeMode.light;
      appPreferences.locale = const Locale('en');
      await tester.pumpWidget(
        ListenableBuilder(
          listenable: appPreferences,
          builder: (context, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: appPreferences.themeMode,
            locale: appPreferences.locale,
            supportedLocales: const [Locale('en'), Locale('ur')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
        Brightness.dark,
      );
      await tester.tap(find.text('App Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Urdu'));
      await tester.pumpAndSettle();
      expect(find.text('ترتیبات'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(Scaffold))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  test('theme and language survive reload', () async {
    final first = PreferencesService();
    await first.setTheme(ThemeMode.dark);
    await first.setLanguage('ur');
    await first.setQualityAlerts(false);
    final restored = PreferencesService();
    await restored.load();
    expect(restored.themeMode, ThemeMode.dark);
    expect(restored.locale.languageCode, 'ur');
    expect(restored.scanQualityAlerts, false);
  });
  for (final language in ['en', 'ur']) {
    for (final dark in [false, true]) {
      for (final width in [390.0, 320.0]) {
        testWidgets(
          'screens fit $width px in $language ${dark ? "dark" : "light"}',
          (tester) async {
            tester.view.physicalSize = Size(width, 844);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            await tester.runAsync(() async {
              final loader = FontLoader('JameelNoori')
                ..addFont(
                  rootBundle.load(
                    'assets/fonts/Jameel Noori Nastaleeq Kasheeda - [UrduFonts.com].ttf',
                  ),
                );
              await loader.load();
              await (FontLoader('MaterialIcons')..addFont(
                    rootBundle.load('fonts/MaterialIcons-Regular.otf'),
                  ))
                  .load();
              await (FontLoader(
                'DMSans',
              )..addFont(rootBundle.load('assets/fonts/DMSans.ttf'))).load();
            });
            final auth = AuthSessionService();
            final history = PreviewHistory(auth);
            final community = PreviewCommunity(auth);
            final notifications = NotificationService(
              authSession: auth,
              enableDemo: true,
            );
            await notifications.loadNotifications();
            final screens = <String, Widget>{
              'home': const HomeScreen(),
              'history': const HistoryScreen(),
              'community': const CommunityScreen(),
              'profile': const ProfileScreen(),
              'personal': const PersonalInformationScreen(),
              'signup': const SignupScreen(),
              'settings': const SettingsScreen(),
              'help': const HelpScreen(),
              'notifications': const NotificationScreen(),
              'result': ResultScreen(
                scanResult: history.scans.first.toScanResult(),
              ),
              'treatment': TreatmentPlanScreen(
                scanResult: history.scans.first.toScanResult(),
              ),
            };
            for (final entry in screens.entries) {
              final boundary = GlobalKey();
              await tester.pumpWidget(
                MultiProvider(
                  providers: [
                    ChangeNotifierProvider<AuthSessionService>.value(
                      value: auth,
                    ),
                    ChangeNotifierProvider<ScanHistoryService>.value(
                      value: history,
                    ),
                    ChangeNotifierProvider<CommunityService>.value(
                      value: community,
                    ),
                    ChangeNotifierProvider<NotificationService>.value(
                      value: notifications,
                    ),
                  ],
                  child: MaterialApp(
                    locale: Locale(language),
                    supportedLocales: const [Locale('en'), Locale('ur')],
                    localizationsDelegates:
                        GlobalMaterialLocalizations.delegates,
                    theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
                    home: RepaintBoundary(key: boundary, child: entry.value),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull, reason: entry.key);
              expect(
                Directionality.of(tester.element(find.byType(Scaffold).first)),
                language == 'ur' ? TextDirection.rtl : TextDirection.ltr,
              );
              if (width == 390 &&
                  const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
                await tester.runAsync(() async {
                  final render =
                      boundary.currentContext!.findRenderObject()
                          as RenderRepaintBoundary;
                  final image = await render.toImage();
                  final bytes = await image.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  final file = File(
                    'build/ui-previews/${entry.key}_${language}_${dark ? "dark" : "light"}.png',
                  );
                  await file.parent.create(recursive: true);
                  await file.writeAsBytes(bytes!.buffer.asUint8List());
                  image.dispose();
                });
              }
              await tester.pumpWidget(const SizedBox());
            }
            history.dispose();
            community.dispose();
            notifications.dispose();
            auth.dispose();
          },
        );
      }
    }
  }
}
