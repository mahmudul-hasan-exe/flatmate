import 'package:flutter/material.dart';
import 'package:flatmate/core/icons/iconly.dart';
import 'package:provider/provider.dart';

import '../controllers/flatmate_controller.dart';
import '../controllers/settings_controller.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/minimal_app_bar.dart';
import 'accounts_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.watch<FlatMateController>();
    final palette = context.palette;

    final titles = <String>[
      s.navHome,
      s.navAccounts,
      s.navSettings,
    ];

    final pages = <Widget>[
      HomeScreen(
        onNavigateTab: (idx) => setState(() => _currentIndex = idx),
      ),
      const AccountsScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: palette.scaffold,
      appBar: MinimalAppBar(
        title: titles[_currentIndex],
        unreadCount: ctrl.unreadNotificationCount,
        isBangla: s.isBangla,
        onNotificationsTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const NotificationsScreen(),
            ),
          );
        },
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: _MinimalBottomNavBar(
        currentIndex: _currentIndex,
        onSelect: (idx) => setState(() => _currentIndex = idx),
        items: [
          _NavItemData(
            label: s.navHome,
            lightIcon: IconlyLight.home,
            boldIcon: IconlyBold.home,
          ),
          _NavItemData(
            label: s.navAccounts,
            lightIcon: IconlyLight.wallet,
            boldIcon: IconlyBold.wallet,
          ),
          _NavItemData(
            label: s.navSettings,
            lightIcon: IconlyLight.setting,
            boldIcon: IconlyBold.setting,
          ),
        ],
      ),
    );
  }
}

class _NavItemData {
  final String label;
  final IconData lightIcon;
  final IconData boldIcon;

  const _NavItemData({
    required this.label,
    required this.lightIcon,
    required this.boldIcon,
  });
}

/// Flat surface bottom navigation (~64px height + safe area) with 1px top border.
/// Selected icons use IconlyBold; unselected icons use IconlyLight.
class _MinimalBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<_NavItemData> items;

  const _MinimalBottomNavBar({
    required this.currentIndex,
    required this.onSelect,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        border: Border(
          top: BorderSide(color: palette.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: currentIndex == i,
                    label: items[i].label,
                    child: InkWell(
                      onTap: () => onSelect(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            currentIndex == i
                                ? items[i].boldIcon
                                : items[i].lightIcon,
                            size: 20,
                            color: currentIndex == i
                                ? palette.primaryText
                                : palette.secondaryText,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: currentIndex == i
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: currentIndex == i
                                      ? palette.primaryText
                                      : palette.secondaryText,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
