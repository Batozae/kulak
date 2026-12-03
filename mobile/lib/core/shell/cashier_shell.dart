import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/notification/presentation/widgets/notification_bell_button.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/glass_container.dart';

/// Shell navigasi utama untuk peran Kasir (Cashier).
/// Memiliki 4 tab: Jual, Riwayat, Shift, Lainnya.
/// Kasir tidak memiliki akses ke rute Prediksi, Laporan, Faktur, atau Stok.
/// Responsif: Bottom navigation berbingkai Glass untuk layar <= 900 px, NavigationRail untuk layar > 900 px.
class CashierShell extends StatelessWidget {
  const CashierShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      icon: Icon(Icons.point_of_sale_outlined),
      selectedIcon: Icon(Icons.point_of_sale),
      label: 'Jual',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: 'Riwayat',
    ),
    NavigationDestination(
      icon: Icon(Icons.schedule_outlined),
      selectedIcon: Icon(Icons.schedule),
      label: 'Shift',
    ),
    NavigationDestination(
      icon: Icon(Icons.more_horiz_outlined),
      selectedIcon: Icon(Icons.more_horiz),
      label: 'Lainnya',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width > AppSpacing.dualPanelBreakpoint;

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
                destinations: _destinations
                    .map(
                      (d) => NavigationRailDestination(
                        icon: d.icon,
                        selectedIcon: d.selectedIcon,
                        label: Text(d.label),
                      ),
                    )
                    .toList(),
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
            items: _destinations
                .map(
                  (d) => BottomNavigationBarItem(
                    icon: d.icon,
                    activeIcon: d.selectedIcon,
                    label: d.label,
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}
