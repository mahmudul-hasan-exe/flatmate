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

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late final AnimationController _pageAnimController;
  late final Animation<double> _pageFadeAnimation;

  @override
  void initState() {
    super.initState();
    _pageAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0,
    );
    _pageFadeAnimation = CurvedAnimation(
      parent: _pageAnimController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pageAnimController.dispose();
    super.dispose();
  }

  void _selectTab(int idx) {
    if (idx == _currentIndex) return;
    setState(() => _currentIndex = idx);
    _pageAnimController.forward(from: 0.0);
  }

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
        onNavigateTab: _selectTab,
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
      body: FadeTransition(
        opacity: _pageFadeAnimation,
        child: IndexedStack(
          index: _currentIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: FloatingPillNavBar(
        currentIndex: _currentIndex,
        onSelect: _selectTab,
        items: [
          NavItemData(
            label: s.navHome,
            lightIcon: IconlyLight.home,
            boldIcon: IconlyBold.home,
          ),
          NavItemData(
            label: s.navAccounts,
            lightIcon: IconlyLight.wallet,
            boldIcon: IconlyBold.wallet,
          ),
          NavItemData(
            label: s.navSettings,
            lightIcon: IconlyLight.setting,
            boldIcon: IconlyBold.setting,
          ),
        ],
      ),
    );
  }
}

class NavItemData {
  final String label;
  final IconData lightIcon;
  final IconData boldIcon;

  const NavItemData({
    required this.label,
    required this.lightIcon,
    required this.boldIcon,
  });
}

/// Floating pill-shaped bottom navigation bar with a smoothly sliding active pill.
/// Selected icons use IconlyBold; unselected icons use IconlyLight.
class FloatingPillNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<NavItemData> items;

  const FloatingPillNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
        child: Container(
          height: 64,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: palette.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: palette.isDark ? 0.35 : 0.06),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final count = items.isEmpty ? 1 : items.length;
              final itemWidth = constraints.maxWidth / count;
              final safeIndex = currentIndex.clamp(0, count - 1);

              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    left: safeIndex * itemWidth,
                    top: 0,
                    bottom: 0,
                    width: itemWidth,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.subtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: _FloatingPillNavItem(
                            item: items[i],
                            selected: currentIndex == i,
                            onTap: () => onSelect(i),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FloatingPillNavItem extends StatelessWidget {
  final NavItemData item;
  final bool selected;
  final VoidCallback onTap;

  const _FloatingPillNavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? palette.primaryText : palette.secondaryText,
        );

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          splashColor: palette.primaryText.withValues(alpha: 0.06),
          highlightColor: Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.06 : 1.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: Icon(
                    selected ? item.boldIcon : item.lightIcon,
                    key: ValueKey<bool>(selected),
                    size: 20,
                    color:
                        selected ? palette.primaryText : palette.secondaryText,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                style: labelStyle ??
                    TextStyle(
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color:
                          selected ? palette.primaryText : palette.secondaryText,
                    ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
