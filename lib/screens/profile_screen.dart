import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_preferences.dart';
import '../services/auth_service.dart';
import '../screens/onboarding/preference_onboarding_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';
import 'login_screen.dart';

/// Profile screen showing user account info, reading stats, and preferences.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  User? _user;
  UserPreferences? _prefs;
  bool _isSigningOut = false;

  // Stats (fetched from Supabase)
  int _totalScans = 0;
  int _bookmarked = 0;

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _user = _authService.currentUser;
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final client = _client;
      final userId = _user?.id;
      if (client == null || userId == null) return;

      // Load prefs & stats
      final prefs = await _authService.fetchUserPreferences();
      final entriesData = await client
          .from('reading_entries')
          .select('id, is_bookmarked')
          .eq('user_id', userId);
      final entries = entriesData as List;

      setState(() {
        _prefs = prefs;
        _totalScans = entries.length;
        _bookmarked = entries.where((e) => e['is_bookmarked'] == true).length;
      });
    } catch (e) {
      debugPrint('ProfileScreen._loadData error: $e');
    }
  }

  Future<void> _signOut() async {
    setState(() => _isSigningOut = true);
    await _authService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final metadata = _user?.userMetadata ?? {};
    final name = (metadata['full_name'] ?? metadata['name'] ?? 'Reader') as String;
    final email = _user?.email ?? '';
    final avatarUrl = (metadata['avatar_url'] ?? metadata['picture']) as String?;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.accentGold,
        backgroundColor: AppColors.surfaceContainer,
        onRefresh: _loadData,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Avatar + Name ─────────────────────────────────
                      Row(
                        children: [
                          _Avatar(url: avatarUrl, name: name),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: AppTypography.headlineMedium.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  style: AppTypography.bodySans.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // ── Stats row ─────────────────────────────────────
                      Row(
                        children: [
                          _StatTile(label: 'Total Scans', value: '$_totalScans'),
                          const SizedBox(width: 12),
                          _StatTile(label: 'Bookmarked', value: '$_bookmarked'),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const Divider(),
                      const SizedBox(height: 20),

                      // ── Reading Preferences ───────────────────────────
                      _SectionHeader(
                        title: 'Reading Preferences',
                        actionLabel: 'Edit',
                        onAction: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PreferenceOnboardingScreen(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      if (_prefs == null)
                        _EmptyPrefTile(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const PreferenceOnboardingScreen()),
                          ),
                        )
                      else
                        _PreferencesSummary(prefs: _prefs!),

                      const SizedBox(height: 28),
                      const Divider(),
                      const SizedBox(height: 20),

                      // ── Account Actions ───────────────────────────────
                      _SectionHeader(title: 'Account'),
                      const SizedBox(height: 14),

                      _ActionTile(
                        icon: Icons.logout_rounded,
                        label: 'Sign Out',
                        isDestructive: true,
                        isLoading: _isSigningOut,
                        onTap: _signOut,
                      ),

                      const SizedBox(height: 40),

                      // ── App version ───────────────────────────────────
                      Center(
                        child: Text(
                          'Unstuck · AI Reading Companion',
                          style: AppTypography.labelCaps.copyWith(
                            color: AppColors.outlineVariant,
                            fontSize: 10,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 120),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  const _Avatar({this.url, required this.name});
  final String? url;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primaryContainer,
        border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.4), width: 2),
        image: url != null
            ? DecorationImage(image: NetworkImage(url!), fit: BoxFit.cover)
            : null,
      ),
      child: url == null
          ? Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: AppTypography.headlineMedium.copyWith(
                  color: AppColors.onPrimaryContainer,
                  fontSize: 26,
                ),
              ),
            )
          : null,
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: AppSpacing.borderRadiusLg,
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTypography.displayLarge.copyWith(
                fontSize: 32,
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTypography.labelCaps.copyWith(
                color: AppColors.onSurfaceVariant,
                fontSize: 10,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title.toUpperCase(),
          style: AppTypography.labelCaps.copyWith(
            color: AppColors.onSurfaceVariant,
            letterSpacing: 1.5,
            fontSize: 11,
          ),
        ),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              actionLabel!,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
      ],
    );
  }
}

class _EmptyPrefTile extends StatelessWidget {
  const _EmptyPrefTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: AppSpacing.borderRadiusLg,
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.tune_rounded, color: AppColors.onSurfaceVariant, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Set up your reading preferences',
                style: AppTypography.bodySans.copyWith(color: AppColors.onSurfaceVariant),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant, size: 20),
          ],
        ),
      ),
    );
  }
}

class _PreferencesSummary extends StatelessWidget {
  const _PreferencesSummary({required this.prefs});
  final UserPreferences prefs;

  @override
  Widget build(BuildContext context) {
    final items = <String, String?>{
      'Age': prefs.ageRange?.label,
      'Style': prefs.readerPersonality?.label,
      'Reading time': prefs.readingDuration?.label,
      'Language': SupportedLanguage.nameForCode(prefs.preferredLanguage),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: items.entries
            .where((e) => e.value != null)
            .map((e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        e.key,
                        style: AppTypography.bodySans.copyWith(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        e.value!,
                        style: AppTypography.bodySans.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
    this.isLoading = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? Colors.redAccent : AppColors.onSurface;
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: AppSpacing.borderRadiusLg,
          border: Border.all(
            color: isDestructive
                ? Colors.redAccent.withValues(alpha: 0.25)
                : AppColors.cardBorder,
          ),
        ),
        child: Row(
          children: [
            isLoading
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.redAccent),
                  )
                : Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Text(label, style: AppTypography.bodySans.copyWith(color: color, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
