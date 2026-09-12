import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';

/// Responsive navigation shell supporting 5 tabs with rock-solid stability,
/// luxurious boutique aesthetics, and zero layout jitter during tab switches.
///
/// Tab indices:
/// - 0: Library
/// - 1: Discover
/// - 2: Scan (Hero gold action — triggers [onScanTap])
/// - 3: Bookshelf
/// - 4: Profile
class ResponsiveNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  /// Intercepts tap on the Scan button (index 2) to show the context sheet.
  final VoidCallback onScanTap;
  final Widget child;

  const ResponsiveNavigation({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onScanTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 900;
    final isTablet = width >= 600 && width < 900;

    if (isDesktop || isTablet) {
      return _buildDesktopRail(context, isDesktop);
    }

    return _buildMobileBar(context);
  }

  // ─── Desktop / Tablet Side Rail ──────────────────────────────────────────

  Widget _buildDesktopRail(BuildContext context, bool isDesktop) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: currentIndex == 2
                ? 0
                : currentIndex > 2
                    ? currentIndex - 1
                    : currentIndex,
            onDestinationSelected: (i) {
              if (i >= 2) {
                onTabSelected(i + 1);
              } else {
                onTabSelected(i);
              }
            },
            backgroundColor: colorScheme.surfaceContainerLow,
            indicatorColor: colorScheme.primaryContainer.withValues(alpha: 0.5),
            extended: isDesktop,
            minExtendedWidth: 220,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFFD57C), Color(0xFFD4972E)],
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accentGold.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.auto_awesome, color: Color(0xFF1B1B1D), size: 20),
                      ),
                      if (isDesktop) ...[
                        const SizedBox(width: 12),
                        Text(
                          'Unstuck',
                          style: AppTypography.headlineSmall.copyWith(
                            color: colorScheme.primary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Hero Scan CTA in Rail
                  GestureDetector(
                    onTap: onScanTap,
                    child: Container(
                      width: isDesktop ? 186 : 50,
                      height: 48,
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 16 : 0,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFD57C), Color(0xFFD4972E)],
                        ),
                        borderRadius: AppSpacing.borderRadiusFull,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accentGold.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.camera_alt, color: Color(0xFF1B1B1D), size: 19),
                          if (isDesktop) ...[
                            const SizedBox(width: 8),
                            Text(
                              'Scan',
                              style: AppTypography.labelSmall.copyWith(
                                color: const Color(0xFF1B1B1D),
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            destinations: [
              NavigationRailDestination(
                icon: Icon(Icons.menu_book_outlined, size: 22, color: colorScheme.onSurfaceVariant),
                selectedIcon: Icon(Icons.menu_book, size: 22, color: colorScheme.primary),
                label: Text('Library', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colorScheme.onSurface)),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.explore_outlined, size: 22, color: colorScheme.onSurfaceVariant),
                selectedIcon: Icon(Icons.explore, size: 22, color: colorScheme.primary),
                label: Text('Discover', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colorScheme.onSurface)),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.auto_stories_outlined, size: 22, color: colorScheme.onSurfaceVariant),
                selectedIcon: Icon(Icons.auto_stories, size: 22, color: colorScheme.primary),
                label: Text('Bookshelf', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colorScheme.onSurface)),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.person_outline, size: 22, color: colorScheme.onSurfaceVariant),
                selectedIcon: Icon(Icons.person, size: 22, color: colorScheme.primary),
                label: Text('Profile', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colorScheme.onSurface)),
              ),
            ],
          ),
          VerticalDivider(width: 1, thickness: 1, color: colorScheme.outlineVariant),
          Expanded(child: child),
        ],
      ),
    );
  }

  // ─── Mobile Floating Bottom Bar ──────────────────────────────────────────

  Widget _buildMobileBar(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final barColor = isDark
        ? const Color(0xEE161619)
        : colorScheme.surfaceContainer.withValues(alpha: 0.94);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : colorScheme.outlineVariant.withValues(alpha: 0.6);
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.6)
        : const Color(0xFF2C2722).withValues(alpha: 0.12);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          child,
          Positioned(
            left: 14,
            right: 14,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 440),
                  height: 70,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(35),
                    border: Border.all(
                      color: borderColor,
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: shadowColor,
                        blurRadius: isDark ? 30 : 20,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: AppColors.accentGold.withValues(alpha: 0.04),
                        blurRadius: 20,
                        spreadRadius: -2,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(35),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          children: [
                            // 0: Library — Strict 20% width slot
                            Expanded(
                              child: _BoutiqueNavItem(
                                activeIcon: Icons.menu_book,
                                inactiveIcon: Icons.menu_book_outlined,
                                label: 'Library',
                                isActive: currentIndex == 0,
                                onTap: () => onTabSelected(0),
                              ),
                            ),

                            // 1: Discover — Strict 20% width slot
                            Expanded(
                              child: _BoutiqueNavItem(
                                activeIcon: Icons.explore,
                                inactiveIcon: Icons.explore_outlined,
                                label: 'Discover',
                                isActive: currentIndex == 1,
                                onTap: () => onTabSelected(1),
                              ),
                            ),

                            // 2: Scan Hero Medallion — Strict 20% width slot
                            Expanded(
                              child: _CenterScanMedallion(
                                onTap: onScanTap,
                                isActive: currentIndex == 2,
                              ),
                            ),

                            // 3: Bookshelf — Strict 20% width slot
                            Expanded(
                              child: _BoutiqueNavItem(
                                activeIcon: Icons.auto_stories,
                                inactiveIcon: Icons.auto_stories_outlined,
                                label: 'Shelf',
                                isActive: currentIndex == 3,
                                onTap: () => onTabSelected(3),
                              ),
                            ),

                            // 4: Profile — Strict 20% width slot
                            Expanded(
                              child: _BoutiqueNavItem(
                                activeIcon: Icons.person,
                                inactiveIcon: Icons.person_outline,
                                label: 'Profile',
                                isActive: currentIndex == 4,
                                onTap: () => onTabSelected(4),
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
          ),
        ],
      ),
    );
  }
}

// ─── Boutique Nav Item (Rock-Solid Mathematical Alignment) ──────────────────

class _BoutiqueNavItem extends StatelessWidget {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _BoutiqueNavItem({
    required this.activeIcon,
    required this.inactiveIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = theme.colorScheme.primary;
    final inactiveColor = theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.65);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      splashColor: activeColor.withValues(alpha: 0.08),
      highlightColor: Colors.transparent,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Static 24x24 icon viewport — prevents any position shift
            SizedBox(
              width: 24,
              height: 24,
              child: Center(
                child: Icon(
                  isActive ? activeIcon : inactiveIcon,
                  key: ValueKey(isActive),
                  size: 21,
                  color: isActive ? activeColor : inactiveColor,
                ),
              ),
            ),
            const SizedBox(height: 3),
            // Static 14px label box — prevents any height or font-weight shift
            SizedBox(
              height: 14,
              child: Center(
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 0.2,
                    color: isActive ? activeColor : inactiveColor,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            // Subtle warm gold glow dot indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: isActive ? 12 : 0,
              height: 2,
              decoration: BoxDecoration(
                color: isActive ? AppColors.accentGold : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: AppColors.accentGold.withValues(alpha: 0.6),
                          blurRadius: 4,
                          spreadRadius: 0.5,
                        ),
                      ]
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Center Scan Hero Medallion ─────────────────────────────────────────────

class _CenterScanMedallion extends StatelessWidget {
  final VoidCallback onTap;
  final bool isActive;

  const _CenterScanMedallion({
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFD57C),
                    Color(0xFFE5A93C),
                    Color(0xFFC78B28),
                  ],
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.4),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentGold.withValues(alpha: 0.45),
                    blurRadius: 14,
                    offset: const Offset(0, 3),
                    spreadRadius: 1.2,
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.camera_alt,
                  size: 22,
                  color: Color(0xFF1B1B1D),
                ),
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 15,
              child: Center(
                child: Text(
                  'Scan',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                    color: AppColors.accentGold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
          ],
        ),
      ),
    );
  }
}
