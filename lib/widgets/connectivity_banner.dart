import 'dart:async';
import 'package:flutter/material.dart';
import '../services/connectivity_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// A simple, elegant connectivity banner that informs the user when offline.
class ConnectivityBanner extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState>? navigatorKey;

  const ConnectivityBanner({
    super.key,
    required this.child,
    this.navigatorKey,
  });

  @override
  State<ConnectivityBanner> createState() => _ConnectivityBannerState();
}

class _ConnectivityBannerState extends State<ConnectivityBanner>
    with SingleTickerProviderStateMixin {
  final ConnectivityService _connectivity = ConnectivityService();
  late AnimationController _animController;
  late Animation<Offset> _slideAnimation;

  bool _isOffline = false;
  bool _justRestored = false;
  Timer? _restoredTimer;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.0),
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
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Stack(
      children: [
        widget.child,

        // Simple and Elegant Top Banner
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
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: _justRestored
                          ? (isDark
                              ? const Color(0xFF1B2E1E)
                              : const Color(0xFFE8F5E9))
                          : (isDark
                              ? const Color(0xFF201B14)
                              : const Color(0xFFFFF8E1)),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _justRestored
                            ? const Color(0xFF4CAF50).withValues(alpha: 0.6)
                            : AppColors.accentGold.withValues(alpha: 0.6),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        )
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _justRestored
                              ? Icons.wifi_rounded
                              : Icons.wifi_off_rounded,
                          size: 17,
                          color: _justRestored
                              ? const Color(0xFF4CAF50)
                              : AppColors.accentGold,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            _justRestored
                                ? 'Internet connection restored'
                                : 'No internet connection · Please connect to the internet',
                            style: AppTypography.labelSmall.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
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
