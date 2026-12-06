import 'package:blightscan/core/localization/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/app_routes.dart';
import '../../../../core/widgets/gs_button.dart';
import '../../../../core/widgets/gs_logo.dart';

class GetStartedScreen extends StatelessWidget {
  const GetStartedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette(context).background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageHorizontal,
          ),
          child: Column(
            children: [
              const Spacer(),
              // Logo/Illustration
              const Center(child: GSLogo(size: 120)),
              const SizedBox(height: 40),
              AppText(
                'Detect Tomato Late Blight Early',
                textAlign: TextAlign.center,
                style: AppTypography(context).headlineLarge,
              ),
              const SizedBox(height: 16),
              AppText(
                'Scan tomato leaf images, view confidence-based results, and get practical treatment and prevention guidance.',
                textAlign: TextAlign.center,
                style: AppTypography(context).bodyMedium
                    .copyWith(color: AppPalette(context).textSecondary),
              ),
              const Spacer(),
              GSButton(
                label: 'Sign Up',
                onPressed: () => context.push(AppRoutes.signup),
              ),
              const SizedBox(height: 12),
              GSButton(
                label: 'Log In',
                isPrimary: false,
                onPressed: () => context.push(AppRoutes.login),
              ),
              TextButton(
                onPressed: () => context.go(AppRoutes.main),
                child: const AppText('Continue as guest'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
