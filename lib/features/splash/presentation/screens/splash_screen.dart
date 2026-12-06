import 'package:blightscan/core/localization/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/app_state_service.dart';
import '../../../../core/services/auth_session_service.dart';
import '../../../../core/utils/app_routes.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;
  bool _animationComplete = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    authSession.addListener(_onSessionChanged);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _scaleAnim = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    // Start animation immediately
    _controller.forward();

    // Navigate after animation completes
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationComplete = true;
        _onSessionChanged();
      }
    });
  }

  void _onSessionChanged() {
    if (_animationComplete && authSession.isReady && !_navigating) {
      _navigating = true;
      _navigateToNext();
    }
  }

  Future<void> _navigateToNext() async {
    if (!mounted) return;

    await AppStateService().loadSavedState();

    if (mounted) {
      final restoredRoute = AppStateService().getRouteToRestore();
      // With no saved page, AppStateService falls back to the initial route
      // (the splash route). A signed-in user must continue to the main screen
      // instead of navigating back to the splash screen indefinitely.
      final destination = authSession.isSignedIn
          ? (restoredRoute == AppRoutes.splash ? AppRoutes.main : restoredRoute)
          : AppRoutes.onboarding;
      context.go(destination);
    }
  }

  @override
  void dispose() {
    authSession.removeListener(_onSessionChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Prevent back during splash
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.splashGradient),
          child: SafeArea(
            child: Center(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: ScaleTransition(
                  scale: _scaleAnim,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const _BlightScanLogo(size: 112),
                      const SizedBox(height: 24),
                      AppText(
                        'BlightScan',
                        style: AppTypography(context).displayLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AppText(
                        'Detect Tomato Late Blight Early',
                        style: AppTypography(context).bodyMedium.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 80),
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BlightScanLogo extends StatelessWidget {
  final double size;
  const _BlightScanLogo({this.size = 60});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/blightscan_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}
