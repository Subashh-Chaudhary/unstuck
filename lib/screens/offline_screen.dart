import 'dart:async';
import 'package:flutter/material.dart';
import '../services/connectivity_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// A simple, elegant offline screen for Unstuck.
class OfflineScreen extends StatefulWidget {
  final VoidCallback? onReconnected;
  final bool canContinueOffline;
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
        transitionDuration: const Duration(milliseconds: 250),
      ),
    );
  }

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  final ConnectivityService _connectivityService = ConnectivityService();

  StreamSubscription<bool>? _connectivitySub;
  bool _isChecking = false;
  String? _statusMessage;
  bool _isStatusSuccess = false;

  @override
  void initState() {
    super.initState();

    _connectivitySub =
        _connectivityService.onConnectivityChanged.listen((isConnected) {
      if (isConnected && mounted) {
        _onSuccessfulReconnect();
      }
    });
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }

  void _onSuccessfulReconnect() {
    setState(() {
      _statusMessage = 'Internet connection restored!';
      _isStatusSuccess = true;
    });

    widget.onReconnected?.call();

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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: widget.canContinueOffline
            ? IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: colorScheme.onSurface,
                ),
                onPressed: _handleContinueOffline,
              )
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Elegant Icon Halo
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLow,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.accentGold.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accentGold.withValues(alpha: 0.12),
                          blurRadius: 24,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.wifi_off_rounded,
                        size: 40,
                        color: AppColors.accentGold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Kicker
                  Text(
                    'CONNECTION STATUS',
                    style: AppTypography.labelCaps.copyWith(
                      color: AppColors.accentGold,
                      fontSize: 11,
                      letterSpacing: 2.0,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 8),

                  // Title
                  Text(
                    'No Internet Connection',
                    style: AppTypography.headlineMedium.copyWith(
                      color: colorScheme.onSurface,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 10),

                  // Subtitle
                  Text(
                    widget.customMessage ??
                        'Please connect to the internet to analyze passages with AI and sync your reading library.',
                    style: AppTypography.bodySans.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 14,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24),

                  // Status Message Banner (if user retried)
                  if (_statusMessage != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: _isStatusSuccess
                            ? const Color(0xFF4CAF50).withValues(alpha: 0.14)
                            : AppColors.error.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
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

                  // Primary Retry Button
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

                  // Secondary Button
                  if (widget.canContinueOffline) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _handleContinueOffline,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.6),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
