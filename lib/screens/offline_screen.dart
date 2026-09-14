import 'dart:async';
import 'package:flutter/material.dart';
import '../services/connectivity_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// A boutique, editorial screen displayed when the device has lost internet connectivity.
///
/// Features animated breathing halo icon, actionable troubleshooting steps,
/// live reconnection testing, and optional offline fallback navigation.
class OfflineScreen extends StatefulWidget {
  /// Callback invoked when the user successfully reconnects and connection is confirmed.
  final VoidCallback? onReconnected;

  /// Whether the user can dismiss this screen to browse cached/offline content.
  final bool canContinueOffline;

  /// Optional custom message to display in the subtitle.
  final String? customMessage;

  const OfflineScreen({
    super.key,
    this.onReconnected,
    this.canContinueOffline = true,
    this.customMessage,
  });

  /// Pushes [OfflineScreen] onto the navigation stack with a smooth fade transition.
  static Future<bool?> push(
    BuildContext context, {
    VoidCallback? onReconnected,
    bool canContinueOffline = true,
    String? customMessage,
  }) {
    return Navigator.of(context).push<bool>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => OfflineScreen(
          onReconnected: onReconnected,
          canContinueOffline: canContinueOffline,
          customMessage: customMessage,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen>
    with SingleTickerProviderStateMixin {
  final ConnectivityService _connectivityService = ConnectivityService();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  StreamSubscription<bool>? _connectivitySub;
  bool _isChecking = false;
  String? _statusMessage;
  bool _isStatusSuccess = false;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    // Auto-listen to connectivity restoration
    _connectivitySub =
        _connectivityService.onConnectivityChanged.listen((isConnected) {
      if (isConnected && mounted) {
        _onSuccessfulReconnect();
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _connectivitySub?.cancel();
    super.dispose();
  }

  void _onSuccessfulReconnect() {
    setState(() {
      _statusMessage = 'Internet connection restored!';
      _isStatusSuccess = true;
    });

    widget.onReconnected?.call();

    // Give the user a brief visual feedback before dismissing
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    });
  }

  Future<void> _handleRetry() async {
    if (_isChecking) return;

    setState(() {
      _isChecking = true;
      _statusMessage = null;
    });

    final hasInternet = await _connectivityService.checkConnection();

    if (!mounted) return;

    setState(() {
      _isChecking = false;
    });

    if (hasInternet) {
      _onSuccessfulReconnect();
    } else {
      setState(() {
        _statusMessage =
            'Still offline. Please check your Wi-Fi or cellular network.';
        _isStatusSuccess = false;
      });
    }
  }

  void _handleContinueOffline() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 12),

                  // 1. Animated Breathing Halo with Offline Icon
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _pulseAnimation.value,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accentGold.withValues(alpha: 0.28),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accentGold.withValues(alpha: 0.14),
                            blurRadius: 36,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.wifi_off_rounded,
                          size: 44,
                          color: AppColors.accentGold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 2. Kicker Badge
                  Text(
                    'CONNECTION STATUS',
                    style: AppTypography.labelCaps.copyWith(
                      color: AppColors.accentGold,
                      fontSize: 11,
                      letterSpacing: 2.2,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 8),

                  // 3. Editorial Stately Title
                  Text(
                    'No Internet Connection',
                    style: AppTypography.headlineMedium.copyWith(
                      color: colorScheme.onSurface,
                      fontSize: 28,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 10),

                  // 4. Subtitle Message
                  Text(
                    widget.customMessage ??
                        'Unstuck requires an internet connection to analyze passages with AI, sync your reading bookshelf, and retrieve saved entries.',
                    style: AppTypography.bodySans.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 14.5,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24),

                  // 5. Status Feedback Banner (if user retried)
                  if (_statusMessage != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: _isStatusSuccess
                            ? const Color(0xFF4CAF50).withValues(alpha: 0.14)
                            : AppColors.error.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _isStatusSuccess
                              ? const Color(0xFF4CAF50).withValues(alpha: 0.35)
                              : AppColors.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _isStatusSuccess
                                ? Icons.check_circle_outline_rounded
                                : Icons.error_outline_rounded,
                            size: 18,
                            color: _isStatusSuccess
                                ? const Color(0xFF4CAF50)
                                : AppColors.error,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _statusMessage!,
                              style: AppTypography.labelSmall.copyWith(
                                color: _isStatusSuccess
                                    ? (isDark
                                        ? const Color(0xFF81C784)
                                        : const Color(0xFF2E7D32))
                                    : AppColors.error,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // 6. Actionable Troubleshooting Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? AppColors.cardBorder
                            : colorScheme.outlineVariant.withValues(alpha: 0.6),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.bolt_rounded,
                              size: 16,
                              color: AppColors.accentGold,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'PLEASE CONNECT TO THE INTERNET',
                              style: AppTypography.labelCaps.copyWith(
                                color: colorScheme.onSurface,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildTipItem(
                          icon: Icons.wifi_rounded,
                          title: 'Check Wi-Fi or Mobile Data',
                          desc: 'Ensure your device has an active network signal.',
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 12),
                        _buildTipItem(
                          icon: Icons.airplanemode_active_rounded,
                          title: 'Toggle Airplane Mode',
                          desc: 'Turn on Airplane Mode for a few seconds, then turn it off.',
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 12),
                        _buildTipItem(
                          icon: Icons.router_rounded,
                          title: 'Verify Router Connection',
                          desc: 'Restart your Wi-Fi router or reconnect to your hotspot.',
                          colorScheme: colorScheme,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // 7. Retry Connection Primary Action Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isChecking ? null : _handleRetry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentGold,
                        foregroundColor: const Color(0xFF131315),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: _isChecking
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Color(0xFF131315),
                              ),
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.refresh_rounded, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Retry Connection',
                                    style: AppTypography.bodySans.copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.2,
                                      color: const Color(0xFF131315),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),

                  // 8. Continue Offline Secondary Button (if allowed)
                  if (widget.canContinueOffline) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _handleContinueOffline,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: Text(
                          'Continue in Offline Mode',
                          style: AppTypography.bodySans.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTipItem({
    required IconData icon,
    required String title,
    required String desc,
    required ColorScheme colorScheme,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.accentGold.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Icon(
              icon,
              size: 16,
              color: AppColors.accentGold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.labelSmall.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: AppTypography.labelSmall.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
