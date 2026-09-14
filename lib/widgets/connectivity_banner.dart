import 'dart:async';
import 'package:flutter/material.dart';
import '../screens/offline_screen.dart';
import '../services/connectivity_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// A sleek, non-intrusive connectivity banner that automatically slides down
/// from the top of the viewport whenever internet connection is lost.
class ConnectivityBanner extends StatefulWidget {
  final Widget child;

  const ConnectivityBanner({
    super.key,
    required this.child,
  });

  @override
  State<ConnectivityBanner> createState() => _ConnectivityBannerState();
}

class _ConnectivityBannerState extends State<ConnectivityBanner>
    with SingleTickerProviderStateMixin {
  final ConnectivityService _connectivity = ConnectivityService();
  late AnimationController _animController;
  late Animation<Offset> _slideAnimation;

  StreamSubscription<bool>? _sub;
  bool _isOffline = false;
  bool _justRestored = false;
  Timer? _restoredTimer;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ));

    _isOffline = !_connectivity.isConnected;
    if (_isOffline) {
      _animController.value = 1.0;
    }

    _connectivity.isConnectedNotifier.addListener(_onNotifierChange);
  }

  void _onNotifierChange() {
    _onConnectivityChange(_connectivity.isConnected);
  }

  void _onConnectivityChange(bool isConnected) {
    if (!mounted) return;

    if (!isConnected) {
      _restoredTimer?.cancel();
      setState(() {
        _isOffline = true;
        _justRestored = false;
      });
      _animController.forward();
    } else if (_isOffline) {
      setState(() {
        _justRestored = true;
        _isOffline = false;
      });

      _restoredTimer?.cancel();
      _restoredTimer = Timer(const Duration(milliseconds: 1800), () {
        if (mounted) {
          _animController.reverse().then((_) {
            if (mounted) {
              setState(() {
                _justRestored = false;
              });
            }
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _connectivity.isConnectedNotifier.removeListener(_onNotifierChange);
    _restoredTimer?.cancel();
    _sub?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void _openOfflineScreen() {
    OfflineScreen.push(
      context,
      canContinueOffline: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Stack(
      children: [
        widget.child,

        // Animated Top Banner
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SlideTransition(
            position: _slideAnimation,
            child: Material(
              color: Colors.transparent,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: InkWell(
                    onTap: _isOffline ? _openOfflineScreen : null,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: _justRestored
                            ? (isDark
                                ? const Color(0xFF1B2E1E)
                                : const Color(0xFFE8F5E9))
                            : (isDark
                                ? const Color(0xFF231E18)
                                : const Color(0xFFFFF3E0)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _justRestored
                              ? const Color(0xFF4CAF50).withValues(alpha: 0.5)
                              : AppColors.accentGold.withValues(alpha: 0.5),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _justRestored
                                ? Icons.wifi_rounded
                                : Icons.wifi_off_rounded,
                            size: 18,
                            color: _justRestored
                                ? const Color(0xFF4CAF50)
                                : AppColors.accentGold,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _justRestored
                                  ? 'Connected · Internet connection restored'
                                  : 'Offline · Please connect to the internet',
                              style: AppTypography.labelSmall.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_isOffline) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3.5),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.accentGold.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Details',
                                style: AppTypography.labelCaps.copyWith(
                                  color: AppColors.accentGold,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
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
            ),
          ),
        ),
      ],
    );
  }
}
