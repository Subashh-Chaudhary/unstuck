import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'onboarding/preference_onboarding_screen.dart';
import '../main.dart';


/// A sleek, minimalist splash screen for Unstuck.
class SplashScreen extends StatefulWidget {
  final Widget? nextScreen;
  final Duration minDuration;
  final Future<void> Function()? onInitialize;

  const SplashScreen({
    super.key,
    this.nextScreen,
    this.minDuration = const Duration(milliseconds: 1800),
    this.onInitialize,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  final AuthService _authService = AuthService();

  bool _hasNavigated = false;
  Timer? _delayTimer;

  static const String _svgPath = 'assets/images/logo.svg';
  static const String _pngPath = 'assets/images/logo.png';

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller.forward();
    _startInitialization();
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _delayTimer = null;
    _controller.dispose();
    super.dispose();
  }

  Future<void> _startInitialization() async {
    final Stopwatch stopwatch = Stopwatch()..start();

    try {
      await _precacheAssets();

      if (widget.onInitialize != null) {
        await widget.onInitialize!();
      }

      final elapsed = stopwatch.elapsed;
      final remaining = widget.minDuration - elapsed;
      if (remaining > Duration.zero && !_hasNavigated) {
        final completer = Completer<void>();
        _delayTimer = Timer(remaining, () {
          if (!completer.isCompleted) completer.complete();
        });
        await completer.future;
      }
    } catch (e) {
      debugPrint('SplashScreen initialization notice: $e');
    } finally {
      _navigateToNextScreen();
    }
  }

  Future<void> _precacheAssets() async {
    try {
      await precacheImage(const AssetImage(_pngPath), context);
    } catch (_) {
      // Ignore asset precache failure if SVG asset is used
    }
  }

  void _navigateToNextScreen() async {
    _delayTimer?.cancel();
    _delayTimer = null;

    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    Widget targetScreen;
    if (widget.nextScreen != null) {
      targetScreen = widget.nextScreen!;
    } else if (_authService.isAuthenticated) {
      // Check if the authenticated user still needs onboarding
      final hasOnboarded = await _authService.hasCompletedOnboarding();
      targetScreen = hasOnboarded
          ? const MainHomeScreen()
          : const PreferenceOnboardingScreen();
    } else {
      targetScreen = const LoginScreen();
    }

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => targetScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _navigateToNextScreen, // Tap anywhere to proceed immediately
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Perfectly aligned, un-clipped Brand Logo
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: SvgPicture.asset(
                      _svgPath,
                      fit: BoxFit.contain,
                      placeholderBuilder: (context) => Image.asset(
                        _pngPath,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Brand Title
                  Text(
                    'UNSTUCK',
                    textAlign: TextAlign.center,
                    style: AppTypography.headlineMedium.copyWith(
                      color: AppColors.primary,
                      fontSize: 30,
                      letterSpacing: 4.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Subtle Tagline
                  Text(
                    'AI READING COMPANION',
                    textAlign: TextAlign.center,
                    style: AppTypography.labelCaps.copyWith(
                      color: AppColors.accentGold.withValues(alpha: 0.85),
                      fontSize: 11,
                      letterSpacing: 2.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
