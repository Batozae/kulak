import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/approval/presentation/controllers/approval_controller.dart';
import '../../features/notification/presentation/widgets/notification_bell_button.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/glass_container.dart';

/// Shell navigasi utama untuk peran Pemilik (Owner).
/// Memiliki maksimal 5 tab: Dasbor, Inventori, Prediksi, Laporan, Lainnya.
/// Responsif: Bottom navigation berbingkai Glass untuk layar <= 900 px, NavigationRail untuk layar > 900 px.
class OwnerShell extends ConsumerWidget {
  const OwnerShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: 'Dasbor',
    ),
    NavigationDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2),
      label: 'Inventori',
    ),
    NavigationDestination(
      icon: Icon(Icons.trending_up_outlined),
      selectedIcon: Icon(Icons.trending_up),
      label: 'Prediksi',
    ),
    NavigationDestination(
      icon: Icon(Icons.assessment_outlined),
      selectedIcon: Icon(Icons.assessment),
      label: 'Laporan',
    ),
    NavigationDestination(
      icon: Icon(Icons.more_horiz_outlined),
      selectedIcon: Icon(Icons.more_horiz),
      label: 'Lainnya',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width > AppSpacing.dualPanelBreakpoint;
    final pendingApprovals = ref.watch(
      approvalListControllerProvider.select((s) => s.value?.pendingCount ?? 0),
    );

    Widget wrapMoreIcon(Widget icon, int index) {
      if (index != 4 || pendingApprovals <= 0) return icon;
      return Badge(backgroundColor: AppColors.danger, child: icon);
    }

    if (isDesktop) {
      return NotificationPollingScope(
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Row(
            children: [
              NavigationRail(
                backgroundColor: AppColors.surface,
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: (index) =>
                    navigationShell.goBranch(index),
                labelType: NavigationRailLabelType.all,
                selectedIconTheme: const IconThemeData(
                  color: AppColors.secondary,
                ),
                unselectedIconTheme: const IconThemeData(
                  color: AppColors.textMuted,
                ),
                selectedLabelTextStyle: AppTextStyles.captionBold.copyWith(
                  color: AppColors.secondary,
                ),
                unselectedLabelTextStyle: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                ),
                trailing: const Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.lg),
                      child: NotificationBellButton(),
                    ),
                  ),
                ),
                destinations: [
                  for (var i = 0; i < _destinations.length; i++)
                    NavigationRailDestination(
                      icon: wrapMoreIcon(_destinations[i].icon, i),
                      selectedIcon: wrapMoreIcon(
                        _destinations[i].selectedIcon ?? _destinations[i].icon,
                        i,
                      ),
                      label: Text(_destinations[i].label),
                    ),
                ],
              ),
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: AppColors.outline,
              ),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      );
    }

    return NotificationPollingScope(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: navigationShell,
        bottomNavigationBar: GlassContainer(
          blur: true,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusSheet),
          ),
          child: BottomNavigationBar(
            currentIndex: navigationShell.currentIndex,
            onTap: (index) => navigationShell.goBranch(index),
            backgroundColor: AppColors.transparent,
            elevation: 0,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppColors.secondary,
            unselectedItemColor: AppColors.textMuted,
            selectedLabelStyle: AppTextStyles.captionBold,
            unselectedLabelStyle: AppTextStyles.caption,
            items: [
              for (var i = 0; i < _destinations.length; i++)
                BottomNavigationBarItem(
                  icon: wrapMoreIcon(_destinations[i].icon, i),
                  activeIcon: wrapMoreIcon(
                    _destinations[i].selectedIcon ?? _destinations[i].icon,
                    i,
                  ),
                  label: _destinations[i].label,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
