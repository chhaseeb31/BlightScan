import 'package:blightscan/core/localization/app_text.dart';
import 'package:material_ui/material_ui.dart';

import 'personal_information_screen.dart';
import '../widgets/profile_photo_avatar.dart';

import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/auth_session_service.dart';
import '../../../../core/utils/app_routes.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthSessionService>();
    final profile = _UserProfile.fromSession(session);
    return Scaffold(
      backgroundColor: AppPalette(context).background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverAppBar(context, profile),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageHorizontal,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppSpacing.xl),
                  _buildAccountSection(context, session.isSignedIn),
                  const SizedBox(height: AppSpacing.xl),
                  _buildAppSection(context),
                  const SizedBox(height: AppSpacing.xl),
                  if (session.isSignedIn)
                    _buildLogoutButton(context)
                  else
                    _buildGuestAccountActions(context),
                  const SizedBox(height: AppSpacing.xxxl),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, _UserProfile profile) {
    return SliverAppBar(
      expandedHeight: 260,
      pinned: true,
      backgroundColor: AppPalette(context).surface,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(45)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              // Profile avatar with edit button
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const ProfilePhotoAvatar(radius: 50),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AppText(
                profile.displayName,
                style: AppTypography(context).headlineSmall
                    .copyWith(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              AppText(
                profile.displayEmail,
                style: AppTypography(context).bodyMedium
                    .copyWith(color: Colors.white.withValues(alpha: 0.8)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountSection(BuildContext context, bool isSignedIn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText('Account Settings', style: AppTypography(context).titleMedium),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppPalette(context).background,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppPalette(context).border),
          ),
          child: Column(
            children: [
              if (!isSignedIn)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: AppText(
                    'You are exploring as a guest. Your scans stay on this device until you create an account.',
                    style: AppTypography(context).bodyMedium
                        .copyWith(color: AppPalette(context).textSecondary),
                  ),
                ),
              if (isSignedIn) ...[
                _buildMenuTile(
                  context,
                  icon: Icons.person_outline_rounded,
                  label: 'Personal Information',
                  onTap: () => context.push(AppRoutes.myProfile),
                ),
                _buildMenuTile(
                  context,
                  icon: Icons.history_rounded,
                  label: 'Scan History',
                  onTap: () => context.go(AppRoutes.history),
                ),
                _buildMenuTile(
                  context,
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifications',
                  onTap: () => context.push(AppRoutes.notifications),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGuestAccountActions(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton(
        onPressed: () => context.push(AppRoutes.signup),
        child: const AppText('Create account'),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: () => context.push(AppRoutes.login),
        child: const AppText('Log in to your account'),
      ),
    ],
  );

  Widget _buildAppSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText('Preferences', style: AppTypography(context).titleMedium),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppPalette(context).background,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppPalette(context).border),
          ),
          child: Column(
            children: [
              _buildMenuTile(
                context,
                icon: Icons.settings_outlined,
                label: 'App Settings',
                onTap: () => context.push(AppRoutes.settings),
              ),
              _buildMenuTile(
                context,
                icon: Icons.help_outline_rounded,
                label: 'Help & Support',
                onTap: () => context.push(AppRoutes.help),
              ),
              _buildMenuTile(
                context,
                icon: Icons.info_outline_rounded,
                label: 'About BlightScan',
                onTap: () => context.push(AppRoutes.about),
                showDivider: false,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () => _showLogoutDialog(context),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: const BorderSide(color: AppColors.error),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
        child: const AppText(
          'Log Out',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildMenuTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? trailing,
    required VoidCallback onTap,
    bool showDivider = true,
  }) {
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: Ink(
            child: ListTile(
              onTap: onTap,
              leading: Icon(icon, color: AppColors.primary, size: 22),
              title: AppText(label, style: AppTypography(context).bodyMedium),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (trailing != null)
                    AppText(
                      trailing,
                      style: AppTypography(context).bodySmall
                          .copyWith(color: AppPalette(context).textSecondary),
                    ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppPalette(context).iconDefault,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 56,
            endIndent: 16,
            color: AppPalette(context).border,
          ),
      ],
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
        ),
        title: AppText('Log Out', style: AppTypography(context).headlineSmall),
        content: const AppText('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: AppText(
              'Cancel',
              style: TextStyle(color: AppPalette(context).textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final navigator = Navigator.of(context, rootNavigator: true);
              if (navigator.canPop()) {
                navigator.pop();
              }

              await context.read<AuthSessionService>().signOut();
              if (context.mounted) {
                context.go(AppRoutes.login);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
            ),
            child: const AppText(
              'Log Out',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// My Profile detail screen
class MyProfileScreen extends StatelessWidget {
  const MyProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => const PersonalInformationScreen();
}

class _UserProfile {
  final String? name;
  final String? email;

  const _UserProfile({this.name, this.email});

  factory _UserProfile.fromSession(AuthSessionService session) {
    final user = session.currentUser;
    if (user == null) {
      return const _UserProfile(name: 'Guest grower', email: 'Guest access');
    }
    return _UserProfile(name: session.displayName, email: user.email);
  }

  String get displayName =>
      name?.trim().isNotEmpty == true ? name!.trim() : 'Guest grower';

  String get displayEmail =>
      email?.trim().isNotEmpty == true ? email!.trim() : 'Guest access';
}
