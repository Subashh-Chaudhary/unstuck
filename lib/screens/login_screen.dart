import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../main.dart';
import 'onboarding/preference_onboarding_screen.dart';

/// Official Google multi-color "G" vector SVG according to Google Identity Branding guidelines.
const String _googleSvg = '''
<svg viewBox="0 0 24 24" width="24" height="24">
  <path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"/>
  <path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"/>
  <path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.06H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.94l2.85-2.22.81-.63z"/>
  <path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.06l3.66 2.84c.87-2.6 3.3-4.52 6.16-4.52z"/>
</svg>
''';

/// Bespoke literary authentication screen featuring authentic branding and Google login.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _isEmailLoading = false;
  bool _isGoogleLoading = false;
  bool get _isAnyLoading => _isEmailLoading || _isGoogleLoading || _isOtpSubmitting || _isResendingOtp;
  String? _errorMessage;
  String? _successMessage;

  // In-App OTP Verification State
  bool _isVerifyingOtp = false;
  String _otpEmail = '';
  Timer? _resendTimer;
  int _resendCountdown = 0;
  bool _isOtpSubmitting = false;
  bool _isResendingOtp = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _otpController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _setAuthMode(bool isSignUp) {
    if (_isSignUp == isSignUp) return;
    setState(() {
      _isSignUp = isSignUp;
      _emailController.clear();
      _passwordController.clear();
      _nameController.clear();
      _errorMessage = null;
      _successMessage = null;
    });
  }

  String _formatAuthError(dynamic error) {
    final raw = error.toString();
    if (raw.contains('Invalid login credentials') ||
        raw.contains('invalid_credentials')) {
      return 'Invalid email or password. Please check your details or create an account.';
    }
    if (raw.contains('User already registered') ||
        raw.contains('user_already_exists') ||
        raw.contains('already exists')) {
      return 'An account with this email already exists. If you previously used Google, tap "Continue with Google", or sign in with your password.';
    }
    if (raw.contains('Password should be at least 6 characters')) {
      return 'Password must be at least 6 characters long.';
    }
    if (raw.contains('Email not confirmed') ||
        raw.contains('email_not_confirmed')) {
      return 'Email confirmation is pending. Please verify your email before signing in.';
    }
    if (raw.contains('SocketException') || raw.contains('network')) {
      return 'Network connection error. Please check your internet connection.';
    }

    return raw
        .replaceAll('AuthApiException(message: ', '')
        .replaceAll('AuthException: ', '')
        .replaceAll('Exception: ', '')
        .replaceAll(RegExp(r', statusCode:.*$'), '')
        .replaceAll(RegExp(r'\)$'), '')
        .trim();
  }

  Future<void> _routeAfterAuth() async {
    final hasOnboarded = await _authService.hasCompletedOnboarding();
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => hasOnboarded
            ? const MainHomeScreen()
            : const PreferenceOnboardingScreen(),
      ),
    );
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isGoogleLoading = true;
      _isEmailLoading = false;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      await _authService.signInWithGoogle();
      if (!mounted) return;
      await _routeAfterAuth();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _formatAuthError(e);
      });
    } finally {
      if (mounted) {
        setState(() => _isGoogleLoading = false);
      }
    }
  }

  Future<void> _handleEmailAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter both email and password.';
        _successMessage = null;
      });
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      setState(() {
        _errorMessage = 'Please enter a valid email address.';
        _successMessage = null;
      });
      return;
    }

    if (password.length < 6) {
      setState(() {
        _errorMessage = 'Password must be at least 6 characters.';
        _successMessage = null;
      });
      return;
    }

    setState(() {
      _isEmailLoading = true;
      _isGoogleLoading = false;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      if (_isSignUp) {
        final response = await _authService.signUpWithEmailPassword(
          email: email,
          password: password,
          fullName: name.isNotEmpty ? name : null,
        );

        if (!mounted) return;

        // If Supabase immediately logged the user in:
        if (response.session != null) {
          await _routeAfterAuth();
          return;
        }

        // Try direct sign-in in case auto-confirmation occurred:
        try {
          final signInRes = await _authService.signInWithEmailPassword(
            email: email,
            password: password,
          );
          if (signInRes.session != null) {
            if (!mounted) return;
            await _routeAfterAuth();
            return;
          }
        } catch (signInErr) {
          final errStr = signInErr.toString();
          if (errStr.contains('Email not confirmed') ||
              errStr.contains('email_not_confirmed')) {
            if (!mounted) return;
            setState(() {
              _isVerifyingOtp = true;
              _otpEmail = email;
              _otpController.clear();
              _errorMessage = null;
              _successMessage = 'A verification code was sent to $email.';
            });
            _startResendTimer();
            return;
          }
        }

        if (!mounted) return;
        setState(() {
          _isVerifyingOtp = true;
          _otpEmail = email;
          _otpController.clear();
          _errorMessage = null;
          _successMessage = 'A verification code was sent to $email.';
        });
        _startResendTimer();
      } else {
        try {
          await _authService.signInWithEmailPassword(
            email: email,
            password: password,
          );
          if (!mounted) return;
          await _routeAfterAuth();
        } catch (signInErr) {
          final errStr = signInErr.toString();
          if (errStr.contains('Email not confirmed') ||
              errStr.contains('email_not_confirmed')) {
            if (!mounted) return;
            setState(() {
              _isVerifyingOtp = true;
              _otpEmail = email;
              _otpController.clear();
              _errorMessage = null;
              _successMessage = 'Please enter your verification code.';
            });
            _startResendTimer();
            return;
          }
          rethrow;
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _formatAuthError(e);
      });
    } finally {
      if (mounted) {
        setState(() => _isEmailLoading = false);
      }
    }
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _resendCountdown = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCountdown <= 1) {
        timer.cancel();
        setState(() => _resendCountdown = 0);
      } else {
        setState(() => _resendCountdown--);
      }
    });
  }

  Future<void> _verifyOtp([String? explicitCode]) async {
    final code = (explicitCode ?? _otpController.text).trim();
    if (code.length < 6 || code.length > 8) {
      setState(() {
        _errorMessage = 'Please enter your verification code (6 to 8 digits).';
      });
      return;
    }

    setState(() {
      _isOtpSubmitting = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final response = await _authService.verifyEmailOtp(
        email: _otpEmail,
        token: code,
      );

      if (!mounted) return;

      if (response.session != null) {
        await _routeAfterAuth();
      } else {
        // Try sign in with stored password if session wasn't auto-returned
        final password = _passwordController.text.trim();
        if (password.isNotEmpty) {
          final signInRes = await _authService.signInWithEmailPassword(
            email: _otpEmail,
            password: password,
          );
          if (signInRes.session != null) {
            if (!mounted) return;
            await _routeAfterAuth();
            return;
          }
        }
        setState(() {
          _isVerifyingOtp = false;
          _isSignUp = false;
          _successMessage = 'Email verified! Please sign in with your password.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Invalid or expired code. Please check your email or request a new code.';
      });
    } finally {
      if (mounted) {
        setState(() => _isOtpSubmitting = false);
      }
    }
  }

  Future<void> _resendOtp() async {
    if (_resendCountdown > 0 || _isResendingOtp) return;
    setState(() {
      _isResendingOtp = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      await _authService.resendSignupOtp(email: _otpEmail);
      if (!mounted) return;
      _startResendTimer();
      setState(() {
        _successMessage = 'A new verification code has been sent to $_otpEmail.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _formatAuthError(e);
      });
    } finally {
      if (mounted) {
        setState(() => _isResendingOtp = false);
      }
    }
  }

  void _cancelOtpVerification() {
    _resendTimer?.cancel();
    setState(() {
      _isVerifyingOtp = false;
      _otpController.clear();
      _errorMessage = null;
      _successMessage = null;
    });
  }

  void _continueAsGuest() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainHomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: _isVerifyingOtp
                  ? _buildOtpVerificationView()
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                  // Elegant Logo in Subtle Circular Halo
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.accentGold.withValues(alpha: 0.22),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accentGold.withValues(alpha: 0.08),
                          blurRadius: 28,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Stately Editorial Brand Title
                  Text(
                    'UNSTUCK',
                    style: AppTypography.displayLarge.copyWith(
                      color: AppColors.primary,
                      fontSize: 30,
                      letterSpacing: 4.5,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),

                  // Refined Editorial Headline & Subtitle
                  Text(
                    'Read difficult books with clarity.',
                    style: AppTypography.headlineSmall.copyWith(
                      color: AppColors.primary,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Untangle complex passages and archaic prose into clear, plain language.',
                    style: AppTypography.bodySans.copyWith(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.85),
                      fontSize: 13,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 22),

                  // Mode Switcher: Sign In vs Create Account
                  Container(
                    height: 44,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _setAuthMode(false),
                            child: Container(
                              decoration: BoxDecoration(
                                color: !_isSignUp
                                    ? AppColors.surfaceContainerHigh
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Sign In',
                                style: AppTypography.labelSmall.copyWith(
                                  color: !_isSignUp
                                      ? AppColors.primary
                                      : AppColors.outline,
                                  fontWeight: !_isSignUp
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _setAuthMode(true),
                            child: Container(
                              decoration: BoxDecoration(
                                color: _isSignUp
                                    ? AppColors.surfaceContainerHigh
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Create Account',
                                style: AppTypography.labelSmall.copyWith(
                                  color: _isSignUp
                                      ? AppColors.primary
                                      : AppColors.outline,
                                  fontWeight: _isSignUp
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Error Message Banner (if any)
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.error),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: AppTypography.labelSmall.copyWith(color: AppColors.error, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Success Message Banner (if any)
                  if (_successMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF4CAF50).withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_outline_rounded, size: 18, color: Color(0xFF4CAF50)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _successMessage!,
                              style: AppTypography.labelSmall.copyWith(color: const Color(0xFF81C784), fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Email & Password Form Inputs
                  if (_isSignUp) ...[
                    _buildInputField(
                      controller: _nameController,
                      hintText: 'Full Name',
                      icon: Icons.person_outline_rounded,
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 12),
                  ],

                  _buildInputField(
                    controller: _emailController,
                    hintText: 'Email address',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),

                  _buildInputField(
                    controller: _passwordController,
                    hintText: _isSignUp ? 'Password (min. 6 characters)' : 'Password',
                    icon: Icons.lock_outline_rounded,
                    obscureText: _obscurePassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: AppColors.outline,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Manual Email/Password Action Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isAnyLoading ? null : _handleEmailAuth,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentGold,
                        foregroundColor: const Color(0xFF131315),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: _isEmailLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Color(0xFF131315),
                              ),
                            )
                          : Text(
                              _isSignUp ? 'Create Account' : 'Sign In with Email',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                                color: Color(0xFF131315),
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Editorial Divider
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 1,
                          color: AppColors.cardBorder,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          'OR',
                          style: AppTypography.labelCaps.copyWith(
                            fontSize: 10.5,
                            color: AppColors.outline.withValues(alpha: 0.7),
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 1,
                          color: AppColors.cardBorder,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Official Google Sign-In Pill Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isAnyLoading ? null : _handleGoogleSignIn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        disabledBackgroundColor: Colors.white.withValues(alpha: 0.8),
                        foregroundColor: const Color(0xFF1F1F1F),
                        disabledForegroundColor: const Color(0xFF1F1F1F).withValues(alpha: 0.6),
                        elevation: 1.5,
                        shadowColor: Colors.black38,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: _isGoogleLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Color(0xFF1F1F1F),
                              ),
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SvgPicture.string(
                                    _googleSvg,
                                    width: 20,
                                    height: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'Continue with Google',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.1,
                                      color: Color(0xFF1F1F1F),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Guest Mode Action
                  TextButton(
                    onPressed: _isAnyLoading ? null : _continueAsGuest,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.onSurfaceVariant,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Explore as Guest',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.arrow_forward,
                          size: 14,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Trust & Encryption Footnote
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 13,
                        color: AppColors.outline.withValues(alpha: 0.6),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Private & secure • Encrypted library',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 11.5,
                            color: AppColors.outline.withValues(alpha: 0.6),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    Widget? suffixIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        style: AppTypography.bodySans.copyWith(
          color: AppColors.onSurface,
          fontSize: 14,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTypography.bodySans.copyWith(
            color: AppColors.outline.withValues(alpha: 0.7),
            fontSize: 13.5,
          ),
          prefixIcon: Icon(
            icon,
            size: 18,
            color: AppColors.accentGold.withValues(alpha: 0.75),
          ),
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildOtpVerificationView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Mail Badge in Subtle Circular Halo
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.accentGold.withValues(alpha: 0.3),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.accentGold.withValues(alpha: 0.1),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(
            Icons.mark_email_read_outlined,
            size: 34,
            color: AppColors.accentGold,
          ),
        ),
        const SizedBox(height: 20),

        // Title
        Text(
          'Check Your Email',
          style: AppTypography.displayLarge.copyWith(
            color: AppColors.primary,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),

        Text(
          'We sent a verification code to:',
          style: AppTypography.bodySans.copyWith(
            color: AppColors.onSurfaceVariant.withValues(alpha: 0.85),
            fontSize: 13.5,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),

        // Target Email Chip with Edit button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  _otpEmail,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _cancelOtpVerification,
                child: const Icon(
                  Icons.edit_outlined,
                  size: 15,
                  color: AppColors.accentGold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Error Message Banner (if any)
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.error),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: AppTypography.labelSmall.copyWith(color: AppColors.error, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Success Message Banner (if any)
        if (_successMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF4CAF50).withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline_rounded, size: 18, color: Color(0xFF4CAF50)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _successMessage!,
                    style: AppTypography.labelSmall.copyWith(color: const Color(0xFF81C784), fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Verification Code Input (supports 6 to 8 digits)
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.accentGold.withValues(alpha: 0.4),
              width: 1.2,
            ),
          ),
          child: TextField(
            controller: _otpController,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: 6,
              fontFamily: 'Courier',
            ),
            decoration: InputDecoration(
              hintText: '••••••••',
              hintStyle: TextStyle(
                color: AppColors.outline.withValues(alpha: 0.4),
                fontSize: 24,
                letterSpacing: 6,
                fontFamily: 'Courier',
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
            onChanged: (val) {
              final len = val.trim().length;
              if (len == 8) {
                _verifyOtp(val.trim());
              }
            },
          ),
        ),
        const SizedBox(height: 18),

        // Primary "Verify & Continue" button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _isOtpSubmitting ? null : () => _verifyOtp(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: const Color(0xFF131315),
              disabledBackgroundColor: AppColors.surfaceContainerHigh,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: _isOtpSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF131315)),
                    ),
                  )
                : Text(
                    'Verify & Continue',
                    style: AppTypography.labelMedium.copyWith(
                      color: const Color(0xFF131315),
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      letterSpacing: 0.2,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 18),

        // Resend row
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Didn't receive the code? ",
              style: AppTypography.bodySans.copyWith(
                color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                fontSize: 13,
              ),
            ),
            if (_resendCountdown > 0)
              Text(
                'Resend in ${_resendCountdown}s',
                style: AppTypography.bodySans.copyWith(
                  color: AppColors.accentGold,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              )
            else
              GestureDetector(
                onTap: _isResendingOtp ? null : _resendOtp,
                child: _isResendingOtp
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.accentGold),
                        ),
                      )
                    : Text(
                        'Resend Code',
                        style: AppTypography.bodySans.copyWith(
                          color: AppColors.accentGold,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          decoration: TextDecoration.underline,
                        ),
                      ),
              ),
          ],
        ),
        const SizedBox(height: 14),

        // Back to login/signup
        TextButton(
          onPressed: _cancelOtpVerification,
          child: Text(
            'Back to sign in',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.outline,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}
