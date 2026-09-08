import 'package:flutter/material.dart';
import '../../models/user_preferences.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../main.dart';

/// Multi-step preference onboarding wizard shown to first-time users.
///
/// Flow:
///   Step 1 — Book Genres   (multi-select chips)
///   Step 2 — Age Range     (single-select cards)
///   Step 3 — Personality   (single-select cards)
///   Step 4 — Language      (single-select list)
///   Step 5 — Reading Time  (single-select cards)
///
/// Every step is skippable. On "Done" (or skip-all), preferences are
/// saved to Supabase and the user is routed to [MainHomeScreen].
class PreferenceOnboardingScreen extends StatefulWidget {
  const PreferenceOnboardingScreen({super.key});

  @override
  State<PreferenceOnboardingScreen> createState() => _PreferenceOnboardingScreenState();
}

class _PreferenceOnboardingScreenState extends State<PreferenceOnboardingScreen>
    with TickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final PageController _pageController = PageController();

  int _currentStep = 0;
  static const int _totalSteps = 5;

  bool _isSaving = false;

  // ─── Local preference state ───────────────────────────────────

  /// Genre data loaded from Supabase [id, name, icon_name]
  List<Map<String, dynamic>> _availableGenres = [];
  final Set<String> _selectedGenreIds = {};

  AgeRange? _selectedAgeRange;
  ReaderPersonality? _selectedPersonality;
  ReadingDuration? _selectedDuration;
  String _selectedLanguage = 'en';

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
    _loadGenres();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadGenres() async {
    final genres = await _authService.fetchAllGenres();
    if (mounted) setState(() => _availableGenres = genres);
  }

  // ─── Navigation ───────────────────────────────────────────────

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _fadeController.reverse().then((_) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeInOut,
        );
        _fadeController.forward();
      });
    } else {
      _finishOnboarding();
    }
  }

  Future<void> _finishOnboarding() async {
    setState(() => _isSaving = true);
    try {
      final user = _authService.currentUser;
      if (user != null) {
        final prefs = UserPreferences(
          userId: user.id,
          ageRange: _selectedAgeRange,
          readerPersonality: _selectedPersonality,
          readingDuration: _selectedDuration,
          preferredLanguage: _selectedLanguage,
          selectedGenreIds: _selectedGenreIds.toList(),
          selectedGenreNames: _availableGenres
              .where((g) => _selectedGenreIds.contains(g['id']))
              .map((g) => g['name'] as String)
              .toList(),
        );
        await _authService.saveUserPreferences(prefs);
      }
      await _authService.markOnboardingComplete();
    } catch (e) {
      debugPrint('Onboarding save error: $e');
      // Don't block navigation on error
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            // ignore: unnecessary_underscores
            pageBuilder: (_, __, ___) => const MainHomeScreen(),
            transitionsBuilder: (context, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      }
    }
  }

  // ─── Build ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildProgressBar(),
            Expanded(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (i) => setState(() => _currentStep = i),
                  children: [
                    _buildGenresStep(),
                    _buildAgeRangeStep(),
                    _buildPersonalityStep(),
                    _buildLanguageStep(),
                    _buildReadingDurationStep(),
                  ],
                ),
              ),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ─── Header & Progress ────────────────────────────────────────

  Widget _buildHeader() {
    final stepTitles = [
      'What do you love reading?',
      'How old are you?',
      "What's your reading style?",
      'Preferred language?',
      'How long do you read?',
    ];
    final stepSubtitles = [
      'Pick your favourite genres — select as many as you like.',
      'We\'ll tailor explanations to your reading level.',
      'We\'ll match the depth of AI explanations to your style.',
      'Gemini will explain passages in your chosen language.',
      'Helps us understand your reading habits.',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Step indicator pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accentGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.accentGold.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Text(
                  '${_currentStep + 1} of $_totalSteps',
                  style: AppTypography.labelCaps.copyWith(
                    color: AppColors.accentGold,
                    fontSize: 10,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              const Spacer(),
              // Skip button
              TextButton(
                onPressed: _isSaving ? null : _nextStep,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.onSurfaceVariant,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _currentStep == _totalSteps - 1 ? 'Skip & Done' : 'Skip',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            stepTitles[_currentStep],
            style: AppTypography.headlineMedium.copyWith(
              color: AppColors.primary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            stepSubtitles[_currentStep],
            style: AppTypography.bodySans.copyWith(
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
      child: Row(
        children: List.generate(_totalSteps, (i) {
          final isActive = i <= _currentStep;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 3,
              margin: EdgeInsets.only(right: i < _totalSteps - 1 ? 4 : 0),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.accentGold
                    : AppColors.outlineVariant.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ─── Footer ───────────────────────────────────────────────────

  Widget _buildFooter() {
    final isLast = _currentStep == _totalSteps - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _isSaving ? null : _nextStep,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accentGold,
            foregroundColor: const Color(0xFF1A1200),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Color(0xFF1A1200),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isLast ? 'Done — Start Reading' : 'Continue',
                      style: AppTypography.labelSmall.copyWith(
                        color: const Color(0xFF1A1200),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      isLast ? Icons.check_rounded : Icons.arrow_forward_rounded,
                      size: 18,
                      color: const Color(0xFF1A1200),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ─── Step 1: Genres ───────────────────────────────────────────

  Widget _buildGenresStep() {
    if (_availableGenres.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accentGold),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: SingleChildScrollView(
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _availableGenres.map((genre) {
            final id = genre['id'] as String;
            final name = genre['name'] as String;
            final isSelected = _selectedGenreIds.contains(id);

            return GestureDetector(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedGenreIds.remove(id);
                  } else {
                    _selectedGenreIds.add(id);
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.accentGold.withValues(alpha: 0.15)
                      : AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.accentGold
                        : AppColors.outlineVariant,
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected) ...[
                      const Icon(Icons.check_rounded, size: 14, color: AppColors.accentGold),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      name,
                      style: AppTypography.bodySans.copyWith(
                        color: isSelected ? AppColors.accentGold : AppColors.onSurfaceVariant,
                        fontSize: 13.5,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ─── Step 2: Age Range ────────────────────────────────────────

  Widget _buildAgeRangeStep() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        children: AgeRange.values.map((range) {
          final isSelected = _selectedAgeRange == range;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SelectableCard(
              label: range.label,
              isSelected: isSelected,
              onTap: () => setState(() => _selectedAgeRange = range),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Step 3: Reader Personality ───────────────────────────────

  Widget _buildPersonalityStep() {
    final Map<ReaderPersonality, IconData> icons = {
      ReaderPersonality.curiousStudent: Icons.school_outlined,
      ReaderPersonality.deepThinker: Icons.psychology_outlined,
      ReaderPersonality.casualReader: Icons.weekend_outlined,
      ReaderPersonality.academic: Icons.science_outlined,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        children: ReaderPersonality.values.map((p) {
          final isSelected = _selectedPersonality == p;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SelectableCard(
              label: p.label,
              subtitle: p.description,
              icon: icons[p],
              isSelected: isSelected,
              onTap: () => setState(() => _selectedPersonality = p),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Step 4: Language ─────────────────────────────────────────

  Widget _buildLanguageStep() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: SingleChildScrollView(
        child: Column(
          children: SupportedLanguage.all.map((lang) {
            final isSelected = _selectedLanguage == lang.code;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () => setState(() => _selectedLanguage = lang.code),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.accentGold.withValues(alpha: 0.12)
                        : AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? AppColors.accentGold : AppColors.outlineVariant,
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lang.name,
                              style: AppTypography.bodySans.copyWith(
                                color: isSelected ? AppColors.accentGold : AppColors.primary,
                                fontSize: 14,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                              ),
                            ),
                            Text(
                              lang.nativeName,
                              style: AppTypography.bodySans.copyWith(
                                color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        const Icon(Icons.check_circle_rounded,
                            size: 20, color: AppColors.accentGold),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ─── Step 5: Reading Duration ─────────────────────────────────

  Widget _buildReadingDurationStep() {
    final Map<ReadingDuration, IconData> icons = {
      ReadingDuration.under15: Icons.bolt_rounded,
      ReadingDuration.min1530: Icons.hourglass_bottom_rounded,
      ReadingDuration.min3060: Icons.timer_outlined,
      ReadingDuration.over60: Icons.local_library_outlined,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        children: ReadingDuration.values.map((d) {
          final isSelected = _selectedDuration == d;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SelectableCard(
              label: d.label,
              subtitle: d.subtitle,
              icon: icons[d],
              isSelected: isSelected,
              onTap: () => setState(() => _selectedDuration = d),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Reusable Selectable Card Widget ─────────────────────────────

class _SelectableCard extends StatelessWidget {
  const _SelectableCard({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
    this.icon,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.accentGold.withValues(alpha: 0.12)
              : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.accentGold : AppColors.outlineVariant,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.accentGold.withValues(alpha: 0.18)
                      : AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: isSelected ? AppColors.accentGold : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.bodySans.copyWith(
                      color: isSelected ? AppColors.accentGold : AppColors.primary,
                      fontSize: 14.5,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: AppTypography.bodySans.copyWith(
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.accentGold : Colors.transparent,
                border: Border.all(
                  color: isSelected ? AppColors.accentGold : AppColors.outline,
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check_rounded, size: 13, color: Color(0xFF1A1200))
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
