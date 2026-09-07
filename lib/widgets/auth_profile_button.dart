import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';

/// Interactive button displaying active Google profile or Google Sign-In trigger.
class AuthProfileButton extends StatefulWidget {
  const AuthProfileButton({super.key});

  @override
  State<AuthProfileButton> createState() => _AuthProfileButtonState();
}

class _AuthProfileButtonState extends State<AuthProfileButton> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      await _authService.signInWithGoogle();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF1B5E20),
            content: Text('Successfully signed in with Google!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Sign-in failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showProfileSheet(User user) {
    final metadata = user.userMetadata ?? {};
    final fullName = metadata['full_name'] ?? metadata['name'] ?? 'Reader';
    final email = user.email ?? '';
    final avatarUrl = metadata['avatar_url'] ?? metadata['picture'];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.accentGold,
              backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
              child: avatarUrl == null
                  ? Text(
                      fullName.isNotEmpty ? fullName[0].toUpperCase() : 'U',
                      style: AppTypography.displayLarge.copyWith(color: AppColors.background),
                    )
                  : null,
            ),
            const SizedBox(height: 12),
            Text(
              fullName,
              style: AppTypography.headlineMedium.copyWith(color: AppColors.onSurface),
            ),
            const SizedBox(height: 4),
            Text(
              email,
              style: AppTypography.bodySans.copyWith(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHighest,
                borderRadius: AppSpacing.borderRadiusFull,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, size: 16, color: Color(0xFF4CAF50)),
                  const SizedBox(width: 6),
                  Text(
                    'Google Account Linked',
                    style: AppTypography.labelSmall.copyWith(color: AppColors.accentGold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w600)),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _authService.signOut();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Signed out successfully.')),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _authService.authStateChanges,
      builder: (context, snapshot) {
        final user = _authService.currentUser;

        if (_isLoading) {
          return const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accentGold),
          );
        }

        if (user != null) {
          final metadata = user.userMetadata ?? {};
          final avatarUrl = metadata['avatar_url'] ?? metadata['picture'];
          final fullName = metadata['full_name'] ?? metadata['name'] ?? 'User';

          return GestureDetector(
            onTap: () => _showProfileSheet(user),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.6), width: 1.5),
              ),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.surfaceContainerHighest,
                backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                child: avatarUrl == null
                    ? Text(
                        fullName.isNotEmpty ? fullName[0].toUpperCase() : 'U',
                        style: AppTypography.labelSmall.copyWith(color: AppColors.accentGold),
                      )
                    : null,
              ),
            ),
          );
        }

        return InkWell(
          onTap: _handleGoogleSignIn,
          borderRadius: AppSpacing.borderRadiusFull,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHighest,
              borderRadius: AppSpacing.borderRadiusFull,
              border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_circle_outlined, size: 16, color: AppColors.accentGold),
                const SizedBox(width: 6),
                Text(
                  'Sign In',
                  style: AppTypography.labelCaps.copyWith(color: AppColors.accentGold),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
