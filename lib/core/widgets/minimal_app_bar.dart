import 'package:flutter/material.dart';
import 'package:flatmate/core/icons/iconly.dart';

import '../theme/app_colors.dart';

/// Universal Minimal AppBar:
/// - Flat background matching scaffold
/// - Zero elevation
/// - Left-aligned bold screen title (~22px)
/// - No three-dot overflow menus
/// - Notification bell on the right with localized unread count
class MinimalAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int unreadCount;
  final bool isBangla;
  final VoidCallback? onNotificationsTap;
  final bool showNotificationBell;
  final bool showBackButton;
  final Widget? trailingCustomAction;

  const MinimalAppBar({
    super.key,
    required this.title,
    this.unreadCount = 0,
    required this.isBangla,
    this.onNotificationsTap,
    this.showNotificationBell = true,
    this.showBackButton = false,
    this.trailingCustomAction,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasUnread = unreadCount > 0;

    return AppBar(
      backgroundColor: palette.scaffold,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: showBackButton ? 4 : 20,
      leading: showBackButton
          ? IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: Icon(
                IconlyLight.arrow_left_2,
                size: 20,
                color: palette.primaryText,
              ),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            )
          : null,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: palette.primaryText,
            ),
      ),
      actions: [
        if (trailingCustomAction != null) trailingCustomAction!,
        if (showNotificationBell && onNotificationsTap != null)
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Semantics(
              button: true,
              label: title,
              child: InkWell(
                onTap: onNotificationsTap,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  child: Icon(
                    hasUnread
                        ? IconlyBold.notification
                        : IconlyLight.notification,
                    size: 20,
                    color: palette.primaryText,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
