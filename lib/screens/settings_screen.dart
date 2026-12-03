import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flatmate/core/icons/iconly.dart';
import 'package:provider/provider.dart';

import '../controllers/flatmate_controller.dart';
import '../controllers/settings_controller.dart';
import '../core/l10n/app_strings.dart';
import '../core/l10n/formatters.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/minimal_bottom_sheet.dart';
import '../core/widgets/minimal_components.dart';
import '../core/widgets/minimal_pill.dart';
import '../services/real_time_clock.dart';
import 'flat_onboarding_screen.dart';
import 'monthly_report_screen.dart';
import 'sheets/flatmate_sheets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickSupplyDate({
    required BuildContext context,
    required FlatMateController ctrl,
    required AppStrings s,
    DateTime? currentDate,
  }) async {
    final today = RealTimeClock.today();
    final initial = currentDate != null && !currentDate.isAfter(today)
        ? DateTime(currentDate.year, currentDate.month, currentDate.day)
        : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(today.year - 1, today.month, 1),
      lastDate: today,
    );
    if (picked == null || !context.mounted) return;
    try {
      await ctrl.updateGasCylinderDate(picked);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.supplyDateSavedToast)),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.errOperationFailed)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final ctrl = context.watch<FlatMateController>();
    final s = settings.strings;
    final palette = context.palette;
    final user = ctrl.user;
    final flat = ctrl.flat;

    return RefreshIndicator(
      color: palette.primaryText,
      backgroundColor: palette.card,
      onRefresh: ctrl.refreshData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
        // 1. Profile & Flat Workspace Card
        MinimalSectionHeader(title: s.settingsProfileSection),
        BentoCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    MonochromeAvatar(
                      name: user?.name ?? s.appName,
                      size: 44,
                      inverted: true,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  user?.name ?? s.appName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              const SizedBox(width: 8),
                              MinimalPill(
                                label: ctrl.isManager
                                    ? s.roleManager
                                    : s.roleMember,
                                selected: ctrl.isManager,
                              ),
                            ],
                          ),
                          if ((user?.phone ?? '').isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              AppFormatters.digits(user!.phone, s.isBangla),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (ctrl.isManager)
                      IconButton(
                        onPressed: () => showMinimalSheet<void>(
                          context: context,
                          builder: (_) => const EditProfileSheet(),
                        ),
                        icon: Icon(
                          IconlyLight.edit,
                          size: 19,
                          color: palette.primaryText,
                        ),
                      ),
                  ],
                ),
              ),
              if (flat != null) ...[
                const IndentedHairlineDivider(indent: 16),
                InkWell(
                  onTap: () async {
                    await Clipboard.setData(
                      ClipboardData(text: flat.inviteCode),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.copiedInviteCode)),
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          IconlyLight.home,
                          size: 19,
                          color: palette.primaryText,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                flat.name,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              if (flat.address.isNotEmpty)
                                Text(
                                  flat.address,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                        MinimalPill(
                          label: '${s.invitePrefix}: ${flat.inviteCode}',
                          selected: false,
                        ),
                      ],
                    ),
                  ),
                ),
                if (ctrl.isManager) ...[
                  const IndentedHairlineDivider(indent: 48),
                  _SettingsActionTile(
                    icon: IconlyLight.add_user,
                    label: s.addOfflineMemberBtn,
                    onTap: () => showMinimalSheet<void>(
                      context: context,
                      builder: (_) => const AddRoommateSheet(),
                    ),
                  ),
                  const IndentedHairlineDivider(indent: 48),
                  _SettingsActionTile(
                    icon: IconlyLight.swap,
                    label: s.switchOrCreateFlat,
                    isLast: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const FlatOnboardingScreen(asModalPage: true),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        if (flat != null && ctrl.isManager) ...[
          const SizedBox(height: 22),
          MinimalSectionHeader(title: s.suppliesSection),
          BentoCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SupplyDateTile(
                  icon: IconlyLight.chart,
                  label: s.gasCylinderLabel,
                  date: flat.gasCylinderDate,
                  s: s,
                  isFirst: true,
                  isLast: true,
                  onTap: () => _pickSupplyDate(
                    context: context,
                    ctrl: ctrl,
                    s: s,
                    currentDate: flat.gasCylinderDate,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (ctrl.isManager) ...[
          const SizedBox(height: 22),
          MinimalSectionHeader(title: s.manageManagersSection),
          _ManagerDropdownCard(ctrl: ctrl, s: s),
        ],
        const SizedBox(height: 22),

        // 2. Theme Selection Pills
        MinimalSectionHeader(title: s.settingsAppearanceSection),
        BentoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.settingsThemeLabel,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  MinimalPill(
                    label: s.themeLight,
                    selected: !settings.isDarkMode,
                    onTap: () => settings.setDarkMode(false),
                  ),
                  MinimalPill(
                    label: s.themeDark,
                    selected: settings.isDarkMode,
                    onTap: () => settings.setDarkMode(true),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // 3. Notification Preferences
        MinimalSectionHeader(title: s.settingsNotifSection),
        BentoCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _SettingsSwitchTile(
                icon: IconlyLight.wallet,
                label: s.prefExpenseAlerts,
                value: settings.expenseAlerts,
                onChanged: settings.setExpenseAlerts,
              ),
              const IndentedHairlineDivider(indent: 48),
              _SettingsSwitchTile(
                icon: IconlyLight.swap,
                label: s.prefSettlementAlerts,
                value: settings.settlementAlerts,
                onChanged: settings.setSettlementAlerts,
              ),
              const IndentedHairlineDivider(indent: 48),
              _SettingsSwitchTile(
                icon: IconlyLight.document,
                label: s.prefMonthlyReport,
                value: settings.monthlyReportAlerts,
                onChanged: settings.setMonthlyReportAlerts,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // 4. Reports & Account Data Management
        MinimalSectionHeader(title: s.settingsDataSection),
        BentoCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _SettingsActionTile(
                icon: IconlyLight.document,
                label: s.monthlyReportTitle,
                isFirst: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MonthlyReportScreen(),
                  ),
                ),
              ),
              const IndentedHairlineDivider(indent: 48),
              _SettingsActionTile(
                icon: IconlyLight.logout,
                label: s.signOutAction,
                isLast: true,
                onTap: ctrl.signOut,
              ),
            ],
          ),
        ),
      ],
      ),
    );
  }
}

class _SettingsSwitchTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsSwitchTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 19, color: palette.primaryText),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SettingsActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isFirst;
  final bool isLast;

  const _SettingsActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(16) : Radius.zero,
        bottom: isLast ? const Radius.circular(16) : Radius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 19, color: palette.primaryText),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
            Icon(
              IconlyLight.arrow_right_2,
              size: 17,
              color: palette.secondaryText,
            ),
          ],
        ),
      ),
    );
  }
}

class _ManagerDropdownCard extends StatefulWidget {
  final FlatMateController ctrl;
  final AppStrings s;

  const _ManagerDropdownCard({
    required this.ctrl,
    required this.s,
  });

  @override
  State<_ManagerDropdownCard> createState() => _ManagerDropdownCardState();
}

class _ManagerDropdownCardState extends State<_ManagerDropdownCard> {
  int _resetCounter = 0;
  bool _updating = false;

  Future<void> _onMemberPicked(
    BuildContext context,
    String? selectedUid,
    String? currentManagerUid,
  ) async {
    if (selectedUid == null || selectedUid == currentManagerUid || _updating) {
      return;
    }
    final members = widget.ctrl.allManageableMembers;
    final target = members.firstWhere((m) => m.uid == selectedUid);
    final palette = context.palette;
    final s = widget.s;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          s.confirmManagerChangeTitle,
          style: Theme.of(ctx).textTheme.titleLarge,
        ),
        content: Text(
          s.confirmManagerChangeBody(target.name),
          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                color: palette.secondaryText,
              ),
        ),
        actions: [
          MinimalPill(
            label: s.cancelAction,
            selected: false,
            onTap: () => Navigator.of(ctx).pop(false),
          ),
          MinimalPill(
            label: s.confirmAction,
            selected: true,
            onTap: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      if (mounted) {
        setState(() => _resetCounter++);
      }
      return;
    }

    setState(() => _updating = true);
    try {
      await widget.ctrl.transferSoleManager(targetUid: selectedUid);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.memberNowManagerToast(target.name))),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _resetCounter++);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.errOperationFailed)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _updating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = widget.s;
    final members = widget.ctrl.allManageableMembers;

    String? currentManagerUid;
    if (widget.ctrl.user != null &&
        widget.ctrl.isManager &&
        members.any((m) => m.uid == widget.ctrl.user!.uid)) {
      currentManagerUid = widget.ctrl.user!.uid;
    } else {
      for (final m in members) {
        if (m.isManager) {
          currentManagerUid = m.uid;
          break;
        }
      }
    }

    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.manageManagersSubtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (members.isEmpty)
            Text(
              s.loadingLabel,
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            DropdownButtonFormField<String>(
              key: ValueKey('mgr_${currentManagerUid ?? 'none'}_$_resetCounter'),
              initialValue: currentManagerUid,
              isExpanded: true,
              hint: Text(
                s.selectMemberForManagerHint,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.secondaryText,
                    ),
              ),
              items: [
                for (final m in members)
                  DropdownMenuItem<String>(
                    value: m.uid,
                    child: Text(
                      m.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _updating
                  ? null
                  : (selectedUid) =>
                      _onMemberPicked(context, selectedUid, currentManagerUid),
            ),
        ],
      ),
    );
  }
}

class _SupplyDateTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final DateTime? date;
  final AppStrings s;
  final VoidCallback onTap;
  final bool isFirst;
  final bool isLast;

  const _SupplyDateTile({
    required this.icon,
    required this.label,
    required this.date,
    required this.s,
    required this.onTap,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isBangla = s.isBangla;
    final hasDate = date != null;
    final subtitle = hasDate
        ? '${s.broughtOnPrefix} ${AppFormatters.date(date!, isBangla)}'
        : s.tapToSetDateHint;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(16) : Radius.zero,
        bottom: isLast ? const Radius.circular(16) : Radius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 19, color: palette.primaryText),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              IconlyLight.calendar,
              size: 17,
              color: palette.secondaryText,
            ),
          ],
        ),
      ),
    );
  }
}
