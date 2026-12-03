import 'package:flutter/material.dart';
import 'package:flatmate/core/icons/iconly.dart';
import 'package:provider/provider.dart';

import '../controllers/flatmate_controller.dart';
import '../controllers/settings_controller.dart';
import '../core/l10n/formatters.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/minimal_app_bar.dart';
import '../core/widgets/minimal_components.dart';
import '../core/widgets/minimal_pill.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _unreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.watch<FlatMateController>();
    final palette = context.palette;
    final uid = ctrl.user?.uid ?? '';

    final allItems = ctrl.notifications;
    final filtered = _unreadOnly
        ? allItems.where((n) => n.isUnreadFor(uid)).toList()
        : allItems;

    return Scaffold(
      backgroundColor: palette.scaffold,
      appBar: MinimalAppBar(
        title: s.notificationsTitle,
        isBangla: s.isBangla,
        showNotificationBell: false,
        showBackButton: true,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Row(
              children: [
                MinimalPill(
                  label: s.notifFilterAll,
                  selected: !_unreadOnly,
                  onTap: () => setState(() => _unreadOnly = false),
                ),
                const SizedBox(width: 8),
                MinimalPill(
                  label: s.notifFilterUnread,
                  selected: _unreadOnly,
                  onTap: () => setState(() => _unreadOnly = true),
                ),
                const Spacer(),
                if (ctrl.unreadNotificationCount > 0)
                  MinimalPill(
                    label: s.markAllRead,
                    selected: false,
                    onTap: ctrl.markAllNotificationsRead,
                  ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: MinimalEmptyState(
                      icon: IconlyLight.notification,
                      title: s.emptyNotificationsTitle,
                      subtitle: s.emptyNotificationsSubtitle,
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                    children: [
                      BentoCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < filtered.length; i++) ...[
                              if (i > 0)
                                const IndentedHairlineDivider(indent: 62),
                              Builder(
                                builder: (context) {
                                  final item = filtered[i];
                                  final unread = item.isUnreadFor(uid);
                                  return InkWell(
                                    onTap: unread
                                        ? () =>
                                            ctrl.markNotificationRead(item.id)
                                        : null,
                                    borderRadius: BorderRadius.vertical(
                                      top: i == 0
                                          ? const Radius.circular(16)
                                          : Radius.zero,
                                      bottom: i == filtered.length - 1
                                          ? const Radius.circular(16)
                                          : Radius.zero,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 14,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: unread
                                                  ? palette.primaryText
                                                  : palette.subtle,
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                            ),
                                            alignment: Alignment.center,
                                            child: Icon(
                                              unread
                                                  ? IconlyBold.notification
                                                  : item.icon,
                                              size: 18,
                                              color: unread
                                                  ? palette.onPrimaryInk
                                                  : palette.primaryText,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        item.title(s),
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .titleSmall
                                                            ?.copyWith(
                                                              fontWeight: unread
                                                                  ? FontWeight
                                                                      .w700
                                                                  : FontWeight
                                                                      .w600,
                                                            ),
                                                      ),
                                                    ),
                                                    if (unread)
                                                      Container(
                                                        width: 7,
                                                        height: 7,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: palette
                                                              .primaryText,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  item.body(s),
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodyMedium,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  AppFormatters.timestamp(
                                                    item.createdAt,
                                                    s.isBangla,
                                                  ),
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
