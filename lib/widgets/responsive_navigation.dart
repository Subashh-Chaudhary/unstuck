import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';

/// Responsive navigation shell supporting 5 tabs.
///
/// Tab indices:
/// - 0: Library
/// - 1: Discover
/// - 2: Scan (gold center pill — special handling)
/// - 3: Bookshelf
/// - 4: Profile
///
/// The Scan tab (index 2) is intercepted via [onScanTap] before switching
/// so the [MainShell] can show the pre-scan context sheet first.
class ResponsiveNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  /// Called specifically when the Scan tab is tapped.
  /// The shell handles the pre-scan sheet in this callback instead of
  /// simply switching tabs.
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
      return _buildDesktopRail(isDesktop);
    }

    return _buildMobileBar();
  }

  // ─── Desktop / Tablet Side Rail ──────────────────────────────────────────

  Widget _buildDesktopRail(bool isDesktop) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: currentIndex == 2 ? 0 : currentIndex > 2 ? currentIndex - 1 : currentIndex,
            onDestinationSelected: (i) {
              if (i >= 2) {
                onTabSelected(i + 1);
              } else {
                onTabSelected(i);
              }
            },
            backgroundColor: AppColors.surfaceContainerLow,
            indicatorColor: AppColors.primaryContainer,
            extended: isDesktop,
            minExtendedWidth: 210,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.auto_awesome, color: AppColors.onPrimaryContainer, size: 22),
                      ),
                      if (isDesktop) ...[
                        const SizedBox(width: 12),
                        Text(
                          'Unstuck',
                          style: AppTypography.headlineSmall.copyWith(
                            color: AppColors.primary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Scan button in rail
                  GestureDetector(
                    onTap: onScanTap,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 20 : 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentGold,
                        borderRadius: AppSpacing.borderRadiusFull,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.camera_alt, color: Colors.black87, size: 18),
                          if (isDesktop) ...[
                            const SizedBox(width: 8),
                            Text('Scan', style: AppTypography.labelSmall.copyWith(
                              color: Colors.black87,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            )),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.menu_book_outlined, size: 22),
                selectedIcon: Icon(Icons.menu_book, size: 22, color: AppColors.onPrimaryContainer),
                label: Text('Library', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.explore_outlined, size: 22),
                selectedIcon: Icon(Icons.explore, size: 22, color: AppColors.onPrimaryContainer),
                label: Text('Discover', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.auto_stories_outlined, size: 22),
                selectedIcon: Icon(Icons.auto_stories, size: 22, color: AppColors.onPrimaryContainer),
                label: Text('Bookshelf', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.person_outline, size: 22),
                selectedIcon: Icon(Icons.person, size: 22, color: AppColors.onPrimaryContainer),
                label: Text('Profile', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const VerticalDivider(width: 1, thickness: 1, color: AppColors.cardBorder),
          Expanded(child: child),
        ],
      ),
    );
  }

  // ─── Mobile Floating Bottom Bar ──────────────────────────────────────────

  Widget _buildMobileBar() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          child,
          Positioned(
            left: 12,
            right: 12,
            bottom: 22,
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 440),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer.withValues(alpha: 0.97),
                  borderRadius: AppSpacing.borderRadiusFull,
                  border: Border.all(color: AppColors.cardBorder, width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Colors.black87, blurRadius: 28, offset: Offset(0, 10)),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // 0: Library
                    Flexible(child: _NavItemPill(
                      activeIcon: Icons.menu_book,
                      inactiveIcon: Icons.menu_book_outlined,
                      label: 'Library',
                      isActive: currentIndex == 0,
                      onTap: () => onTabSelected(0),
                    )),

                    // 1: Discover
                    Flexible(child: _NavItemPill(
                      activeIcon: Icons.explore,
                      inactiveIcon: Icons.explore_outlined,
                      label: 'Discover',
                      isActive: currentIndex == 1,
                      onTap: () => onTabSelected(1),
                    )),

                    // 2: Scan — prominent gold center pill
                    Flexible(
                      child: GestureDetector(
                        onTap: onScanTap,
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: currentIndex == 2
                                ? AppColors.accentGold
                                : AppColors.surfaceContainerHighest,
                            borderRadius: AppSpacing.borderRadiusFull,
                            border: Border.all(
                              color: currentIndex == 2 ? AppColors.accentGold : AppColors.cardBorder,
                              width: 1.5,
                            ),
                            boxShadow: [
                              if (currentIndex == 2)
                                BoxShadow(
                                  color: AppColors.accentGold.withValues(alpha: 0.4),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                currentIndex == 2 ? Icons.camera_alt : Icons.camera_alt_outlined,
                                color: currentIndex == 2 ? Colors.black87 : AppColors.onSurfaceVariant,
                                size: 20,
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Scan',
                                  style: AppTypography.labelSmall.copyWith(
                                    fontSize: 10,
                                    color: currentIndex == 2 ? Colors.black87 : AppColors.onSurfaceVariant,
                                    fontWeight: currentIndex == 2 ? FontWeight.w700 : FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 3: Bookshelf
                    Flexible(child: _NavItemPill(
                      activeIcon: Icons.auto_stories,
                      inactiveIcon: Icons.auto_stories_outlined,
                      label: 'Shelf',
                      isActive: currentIndex == 3,
                      onTap: () => onTabSelected(3),
                    )),

                    // 4: Profile
                    Flexible(child: _NavItemPill(
                      activeIcon: Icons.person,
                      inactiveIcon: Icons.person_outline,
                      label: 'Profile',
                      isActive: currentIndex == 4,
                      onTap: () => onTabSelected(4),
                    )),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Nav Item Pill ────────────────────────────────────────────────────────────

class _NavItemPill extends StatelessWidget {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItemPill({
    required this.activeIcon,
    required this.inactiveIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryContainer : Colors.transparent,
          borderRadius: AppSpacing.borderRadiusFull,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : inactiveIcon,
              color: isActive ? AppColors.onPrimaryContainer : AppColors.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 10,
                  color: isActive ? AppColors.onPrimaryContainer : AppColors.onSurfaceVariant,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
