import 'package:flutter/material.dart';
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
import '../models/flat_models.dart';
import '../services/real_time_clock.dart';
import 'sheets/flatmate_sheets.dart';

enum _MealsView { daily, payments, history, aiNutrition }

class MealsScreen extends StatefulWidget {
  const MealsScreen({super.key});

  @override
  State<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> {
  _MealsView _view = _MealsView.daily;
  DateTime _selectedDate = RealTimeClock.today();
  String? _selectedMemberUid;
  final _breakfastCtrl = TextEditingController();
  final _lunchCtrl = TextEditingController();
  final _dinnerCtrl = TextEditingController();
  String _loadedSig = '';
  bool _saving = false;

  @override
  void dispose() {
    _breakfastCtrl.dispose();
    _lunchCtrl.dispose();
    _dinnerCtrl.dispose();
    super.dispose();
  }

  List<DateTime> _recentDatesForActiveMonth(String monthKey) {
    final parts = monthKey.split('-');
    final now = RealTimeClock.now();
    final year = int.tryParse(parts[0]) ?? now.year;
    final month = int.tryParse(parts[1]) ?? now.month;
    final lastDay = (year == now.year && month == now.month)
        ? now.day
        : DateTime(year, month + 1, 0).day;
    final dates = <DateTime>[];
    for (var day = lastDay; day >= 1 && dates.length < 14; day--) {
      dates.add(DateTime(year, month, day));
    }
    return dates;
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _syncDraftForSelection(FlatMateController ctrl, FlatMember target) {
    final dKey = _dateKey(_selectedDate);
    final sig = '$dKey:${target.uid}:${ctrl.monthFoodLogs.length}';
    if (_loadedSig == sig) return;
    _loadedSig = sig;

    FoodLogModel? existing;
    for (final log in ctrl.monthFoodLogs) {
      if (log.dateKey == dKey && log.memberUid == target.uid) {
        existing = log;
        break;
      }
    }

    _breakfastCtrl.text = existing?.breakfastText ?? '';
    _lunchCtrl.text = existing?.lunchText ?? '';
    _dinnerCtrl.text = existing?.dinnerText ?? '';
  }

  Future<void> _saveFoodLog(
    FlatMateController ctrl,
    FlatMember target,
    AppStrings s,
  ) async {
    setState(() => _saving = true);
    try {
      await ctrl.saveFoodLog(
        date: _selectedDate,
        member: target,
        breakfastText: _breakfastCtrl.text,
        lunchText: _lunchCtrl.text,
        dinnerText: _dinnerCtrl.text,
      );
      _loadedSig = '';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.savedMealsToast)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.errOperationFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.watch<FlatMateController>();
    final isBangla = s.isBangla;

    final flat = ctrl.flat;
    if (flat == null) return MinimalLoadingState(label: s.loadingLabel);

    final dates = _recentDatesForActiveMonth(ctrl.selectedMonthKey);
    if (!dates.any(
      (d) =>
          d.year == _selectedDate.year &&
          d.month == _selectedDate.month &&
          d.day == _selectedDate.day,
    )) {
      _selectedDate = dates.first;
      _loadedSig = '';
    }

    final currentUid = ctrl.user?.uid ?? '';
    final defaultMember = flat.memberById(currentUid) ??
        (flat.members.isNotEmpty
            ? flat.members.first
            : FlatMember(
                uid: currentUid,
                name: ctrl.user?.name ?? s.appName,
                joinedAt: DateTime.now(),
              ));
    final targetMember = ctrl.isManager
        ? (flat.memberById(_selectedMemberUid ?? '') ?? defaultMember)
        : defaultMember;

    _syncDraftForSelection(ctrl, targetMember);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            0,
            4,
            _view == _MealsView.payments && ctrl.isManager ? 16 : 0,
            12,
          ),
          child: Row(
            children: [
              Expanded(
                child: MinimalPillStrip<_MealsView>(
                  padding: EdgeInsets.only(
                    left: 20,
                    right:
                        _view == _MealsView.payments && ctrl.isManager ? 8 : 20,
                  ),
                  items: [
                    MinimalPillItem(
                      value: _MealsView.daily,
                      label: s.mealsSubDaily,
                    ),
                    MinimalPillItem(
                      value: _MealsView.payments,
                      label: s.mealsSubPayments,
                    ),
                    MinimalPillItem(
                      value: _MealsView.history,
                      label: s.mealsSubSummary,
                    ),
                    MinimalPillItem(
                      value: _MealsView.aiNutrition,
                      label: s.mealsSubLog,
                    ),
                  ],
                  selectedValue: _view,
                  onChanged: (v) => setState(() => _view = v),
                ),
              ),
              if (_view == _MealsView.payments && ctrl.isManager)
                TonalAddButton(
                  onTap: () => showMinimalSheet<void>(
                    context: context,
                    builder: (_) => AddExpenseSheet(
                      initialCategory: ExpenseCategory.grocery,
                      initialTitle: s.foodPaymentDefaultTitle,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: switch (_view) {
            _MealsView.daily => _buildDailyFoodInput(
                context,
                ctrl,
                flat,
                targetMember,
                s,
                dates,
              ),
            _MealsView.payments =>
              _buildFoodPayments(context, ctrl, flat, s, isBangla),
            _MealsView.history => _buildFoodHistory(context, ctrl, s, isBangla),
            _MealsView.aiNutrition => _buildAiNutritionCard(
                context,
                ctrl,
                s,
                isBangla,
              ),
          },
        ),
      ],
    );
  }

  Widget _buildDailyFoodInput(
    BuildContext context,
    FlatMateController ctrl,
    FlatModel flat,
    FlatMember targetMember,
    AppStrings s,
    List<DateTime> dates,
  ) {
    final isBangla = s.isBangla;
    final palette = context.palette;
    final dKey = _dateKey(_selectedDate);
    final dayLogs = ctrl.monthFoodLogs
        .where((l) => l.dateKey == dKey && l.hasAnyEntry)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 2, 0, 28),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: MinimalSectionHeader(title: s.selectDateHeading),
        ),
        MinimalPillStrip<DateTime>(
          items: [
            for (final dt in dates)
              MinimalPillItem(
                value: dt,
                label: _dateKey(dt) == _dateKey(RealTimeClock.today())
                    ? '${s.todayLabel} · ${AppFormatters.date(dt, isBangla, includeYear: false)}'
                    : '${AppFormatters.date(dt, isBangla, includeYear: false)} · ${AppFormatters.weekdayShort(dt, isBangla)}',
              ),
          ],
          selectedValue: _selectedDate,
          onChanged: (dt) {
            setState(() {
              _selectedDate = dt;
              _loadedSig = '';
            });
          },
        ),
        if (ctrl.isManager && flat.members.length > 1) ...[
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: MinimalSectionHeader(title: s.selectMemberLabel),
          ),
          MinimalPillStrip<String>(
            items: [
              for (final m in flat.members)
                MinimalPillItem(
                  value: m.uid,
                  label: m.name,
                ),
            ],
            selectedValue: targetMember.uid,
            onChanged: (uid) {
              setState(() {
                _selectedMemberUid = uid;
                _loadedSig = '';
              });
            },
          ),
        ],
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BentoCard.hero(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        MonochromeAvatar(name: targetMember.name, size: 34),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                targetMember.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                AppFormatters.date(_selectedDate, isBangla),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    MinimalSectionHeader(title: s.breakfastShort),
                    TextFormField(
                      controller: _breakfastCtrl,
                      maxLines: 2,
                      minLines: 1,
                      decoration: InputDecoration(hintText: s.breakfastHint),
                    ),
                    const SizedBox(height: 14),
                    MinimalSectionHeader(title: s.lunchShort),
                    TextFormField(
                      controller: _lunchCtrl,
                      maxLines: 2,
                      minLines: 1,
                      decoration: InputDecoration(hintText: s.lunchHint),
                    ),
                    const SizedBox(height: 14),
                    MinimalSectionHeader(title: s.dinnerShort),
                    TextFormField(
                      controller: _dinnerCtrl,
                      maxLines: 2,
                      minLines: 1,
                      decoration: InputDecoration(hintText: s.dinnerHint),
                    ),
                    const SizedBox(height: 20),
                    PrimaryInkButton(
                      label: s.saveDailyMealsBtn,
                      icon: IconlyLight.tick_square,
                      isLoading: _saving,
                      onPressed: () => _saveFoodLog(ctrl, targetMember, s),
                    ),
                  ],
                ),
              ),
              if (dayLogs.isNotEmpty) ...[
                const SizedBox(height: 22),
                MinimalSectionHeader(
                  title:
                      '${s.mealsSubSummary} · ${AppFormatters.date(_selectedDate, isBangla, includeYear: false)}',
                ),
                for (var i = 0; i < dayLogs.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _FoodLogCard(log: dayLogs[i], s: s, palette: palette),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFoodPayments(
    BuildContext context,
    FlatMateController ctrl,
    FlatModel flat,
    AppStrings s,
    bool isBangla,
  ) {
    final palette = context.palette;
    final currentUid = ctrl.user?.uid ?? '';
    final foodExpenses = ctrl.monthExpenses
        .where((e) => e.category.isMealPool)
        .toList();

    final paidByMember = <String, double>{
      for (final m in flat.members) m.uid: 0.0,
    };
    var totalFoodPaid = 0.0;
    for (final exp in foodExpenses) {
      totalFoodPaid += exp.amount;
      paidByMember[exp.paidByUid] =
          (paidByMember[exp.paidByUid] ?? 0.0) + exp.amount;
    }

    final memberCount = flat.members.length;
    final paidCount = paidByMember.values.where((v) => v > 0.5).length;
    final perMemberAvg = memberCount > 0 ? totalFoodPaid / memberCount : 0.0;
    final progress = memberCount > 0 ? paidCount / memberCount : 0.0;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          sliver: SliverList.list(
            children: [
              BentoCard.hero(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.foodPaymentsSummaryHeading,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        MinimalPill(
                          label: s.payersSummary(paidCount, memberCount),
                          selected: paidCount > 0,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppFormatters.currency(totalFoodPaid, isBangla),
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppFormatters.monthYear(ctrl.selectedMonthKey, isBangla)} · ${s.perMemberAverageLabel}: ${AppFormatters.currency(perMemberAvg, isBangla)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    ThinProgressBar(progress: progress),
                    if (ctrl.isManager) ...[
                      const SizedBox(height: 18),
                      PrimaryInkButton(
                        label: s.addFoodPaymentBtn,
                        icon: IconlyLight.plus,
                        onPressed: () => showMinimalSheet<void>(
                          context: context,
                          builder: (_) => AddExpenseSheet(
                            initialCategory: ExpenseCategory.grocery,
                            initialTitle: s.foodPaymentDefaultTitle,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),
              MinimalSectionHeader(title: s.foodPaymentsByMemberHeading),
              BentoCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < flat.members.length; i++) ...[
                      if (i > 0) const IndentedHairlineDivider(indent: 62),
                      Builder(
                        builder: (context) {
                          final m = flat.members[i];
                          final paid = paidByMember[m.uid] ?? 0.0;
                          final hasPaid = paid > 0.5;
                          final isSelf = m.uid == currentUid;
                          return InkWell(
                            onTap: ctrl.isManager
                                ? () => showMinimalSheet<void>(
                                      context: context,
                                      builder: (_) => AddExpenseSheet(
                                        initialCategory:
                                            ExpenseCategory.grocery,
                                        initialPaidByUid: m.uid,
                                        initialTitle: s.foodPaymentDefaultTitle,
                                      ),
                                    )
                                : null,
                            borderRadius: BorderRadius.vertical(
                              top: i == 0
                                  ? const Radius.circular(16)
                                  : Radius.zero,
                              bottom: i == flat.members.length - 1
                                  ? const Radius.circular(16)
                                  : Radius.zero,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              child: Row(
                                children: [
                                  MonochromeAvatar(
                                    name: m.name,
                                    size: 36,
                                    inverted: isSelf,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isSelf
                                              ? '${m.name} (${s.youSuffix})'
                                              : m.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          m.isManager
                                              ? s.roleManager
                                              : s.roleMember,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        AppFormatters.currency(paid, isBangla),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                      const SizedBox(height: 4),
                                      MinimalPill(
                                        label: hasPaid
                                            ? s.paidStatusBadge
                                            : s.unpaidStatusBadge,
                                        selected: hasPaid,
                                      ),
                                    ],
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
              const SizedBox(height: 22),
              MinimalSectionHeader(title: s.foodPaymentLedgerHeading),
              if (foodExpenses.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: BentoCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < foodExpenses.length; i++) ...[
                          if (i > 0) const IndentedHairlineDivider(indent: 62),
                          Builder(
                            builder: (context) {
                              final exp = foodExpenses[i];
                              return InkWell(
                                onTap: () => showMinimalSheet<void>(
                                  context: context,
                                  builder: (_) =>
                                      ExpenseDetailSheet(expense: exp),
                                ),
                                borderRadius: BorderRadius.vertical(
                                  top: i == 0
                                      ? const Radius.circular(16)
                                      : Radius.zero,
                                  bottom: i == foodExpenses.length - 1
                                      ? const Radius.circular(16)
                                      : Radius.zero,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 13,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: palette.subtle,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        alignment: Alignment.center,
                                        child: Icon(
                                          exp.category.icon,
                                          size: 18,
                                          color: palette.primaryText,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              exp.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${s.paidByPrefix} ${exp.paidByName} · ${AppFormatters.date(exp.date, isBangla, includeYear: false)}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        AppFormatters.currency(
                                            exp.amount, isBangla),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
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
                ),
            ],
          ),
        ),
        if (foodExpenses.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: MinimalEmptyState(
                icon: IconlyLight.bag,
                title: s.emptyFoodPaymentsTitle,
                subtitle: s.emptyFoodPaymentsSubtitle,
                actionLabel: ctrl.isManager ? s.addFoodPaymentBtn : null,
                onAction: ctrl.isManager
                    ? () => showMinimalSheet<void>(
                          context: context,
                          builder: (_) => AddExpenseSheet(
                            initialCategory: ExpenseCategory.grocery,
                            initialTitle: s.foodPaymentDefaultTitle,
                          ),
                        )
                    : null,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFoodHistory(
    BuildContext context,
    FlatMateController ctrl,
    AppStrings s,
    bool isBangla,
  ) {
    final palette = context.palette;
    final logs = ctrl.monthFoodLogs.where((l) => l.hasAnyEntry).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    if (logs.isEmpty) {
      return Center(
        child: MinimalEmptyState(
          icon: IconlyLight.bag,
          title: s.emptyMealsTitle,
          subtitle: s.emptyMealsSubtitle,
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      itemCount: logs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) =>
          _FoodLogCard(log: logs[idx], s: s, palette: palette),
    );
  }

  Widget _buildAiNutritionCard(
    BuildContext context,
    FlatMateController ctrl,
    AppStrings s,
    bool isBangla,
  ) {
    final palette = context.palette;
    final loggedCount =
        ctrl.monthFoodLogs.where((l) => l.hasAnyEntry).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        BentoCard.hero(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: palette.subtle,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      IconlyLight.activity,
                      size: 20,
                      color: palette.primaryText,
                    ),
                  ),
                  const Spacer(),
                  MinimalPill(
                    label: s.aiComingSoonBadge,
                    selected: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                s.aiNutritionTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                s.aiNutritionSubtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.secondaryText,
                    ),
              ),
              const SizedBox(height: 18),
              Divider(height: 1, color: palette.border),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    AppFormatters.monthYear(ctrl.selectedMonthKey, isBangla),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const Spacer(),
                  MinimalPill(
                    label: AppFormatters.digits('$loggedCount', isBangla),
                    selected: loggedCount > 0,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                s.foodLogsReadyNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FoodLogCard extends StatelessWidget {
  final FoodLogModel log;
  final AppStrings s;
  final FlatMatePalette palette;

  const _FoodLogCard({
    required this.log,
    required this.s,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final isBangla = s.isBangla;

    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MonochromeAvatar(name: log.memberName, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  log.memberName,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text(
                AppFormatters.date(log.date, isBangla, includeYear: false),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: palette.border),
          const SizedBox(height: 10),
          _MealLine(
            label: s.breakfastShort,
            text: log.breakfastText,
            emptyText: s.nothingLoggedLabel,
          ),
          const SizedBox(height: 8),
          _MealLine(
            label: s.lunchShort,
            text: log.lunchText,
            emptyText: s.nothingLoggedLabel,
          ),
          const SizedBox(height: 8),
          _MealLine(
            label: s.dinnerShort,
            text: log.dinnerText,
            emptyText: s.nothingLoggedLabel,
          ),
        ],
      ),
    );
  }
}

class _MealLine extends StatelessWidget {
  final String label;
  final String text;
  final String emptyText;

  const _MealLine({
    required this.label,
    required this.text,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    final hasText = text.trim().isNotEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            hasText ? text.trim() : emptyText,
            style: hasText
                ? Theme.of(context).textTheme.bodyMedium
                : Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
