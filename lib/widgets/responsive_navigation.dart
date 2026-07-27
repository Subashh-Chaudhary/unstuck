import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';

class ResponsiveNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final Widget child;

  const ResponsiveNavigation({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 900;
    final isTablet = width >= 600 && width < 900;

    if (isDesktop || isTablet) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            // Left Desktop/Tablet Side Navigation Rail
            NavigationRail(
              selectedIndex: currentIndex,
              onDestinationSelected: onTabSelected,
              backgroundColor: AppColors.surfaceContainerLow,
              indicatorColor: AppColors.primaryContainer,
              extended: isDesktop,
              minExtendedWidth: 210,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        color: AppColors.onPrimaryContainer,
                        size: 22,
                      ),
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
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.auto_awesome_outlined, size: 22),
                  selectedIcon: Icon(Icons.auto_awesome, size: 22, color: AppColors.onPrimaryContainer),
                  label: Text('Explain', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.center_focus_weak, size: 22),
                  selectedIcon: Icon(Icons.center_focus_strong, size: 22, color: AppColors.onPrimaryContainer),
                  label: Text('Camera Scan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.bookmark_outline, size: 22),
                  selectedIcon: Icon(Icons.bookmark, size: 22, color: AppColors.onPrimaryContainer),
                  label: Text('Saved History', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const VerticalDivider(width: 1, thickness: 1, color: AppColors.cardBorder),
            Expanded(child: child),
          ],
        ),
      );
    }

    // Mobile Bottom Floating Bar Layout (Slightly Taller & Clearer Typography)
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          child,
          // Floating Bottom Navigation Bar
          Positioned(
            left: 12,
            right: 12,
            bottom: 22,
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 400),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer.withValues(alpha: 0.96),
                  borderRadius: AppSpacing.borderRadiusFull,
                  border: Border.all(color: AppColors.cardBorder, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black87,
                      blurRadius: 28,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Tab 0: Explain
                    Flexible(
                      child: _NavItemPill(
                        activeIcon: Icons.auto_awesome,
                        inactiveIcon: Icons.auto_awesome_outlined,
                        label: 'Explain',
                        isActive: currentIndex == 0,
                        onTap: () => onTabSelected(0),
                      ),
                    ),

                    // Tab 1: Center Camera Scan Button
                    Flexible(
                      child: GestureDetector(
                        onTap: () => onTabSelected(1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: currentIndex == 1
                                ? AppColors.accentGold
                                : AppColors.surfaceContainerHighest,
                            borderRadius: AppSpacing.borderRadiusFull,
                            border: Border.all(
                              color: currentIndex == 1
                                  ? AppColors.accentGold
                                  : AppColors.cardBorder,
                              width: 1.5,
                            ),
                            boxShadow: [
                              if (currentIndex == 1)
                                BoxShadow(
                                  color: AppColors.accentGold.withValues(alpha: 0.4),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                currentIndex == 1 ? Icons.camera_alt : Icons.camera_alt_outlined,
                                color: currentIndex == 1
                                    ? Colors.black87
                                    : AppColors.onSurfaceVariant,
                                size: 21,
                              ),
                              const SizedBox(width: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Scan',
                                  style: AppTypography.labelSmall.copyWith(
                                    fontSize: 13.5,
                                    color: currentIndex == 1
                                        ? Colors.black87
                                        : AppColors.onSurfaceVariant,
                                    fontWeight: currentIndex == 1
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Tab 2: Saved
                    Flexible(
                      child: _NavItemPill(
                        activeIcon: Icons.bookmark,
                        inactiveIcon: Icons.bookmark_border,
                        label: 'Saved',
                        isActive: currentIndex == 2,
                        onTap: () => onTabSelected(2),
                      ),
                    ),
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
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primaryContainer
              : Colors.transparent,
          borderRadius: AppSpacing.borderRadiusFull,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? activeIcon : inactiveIcon,
              color: isActive
                  ? AppColors.onPrimaryContainer
                  : AppColors.onSurfaceVariant,
              size: 21,
            ),
            const SizedBox(width: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 13.5,
                  color: isActive
                      ? AppColors.onPrimaryContainer
                      : AppColors.onSurfaceVariant,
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
