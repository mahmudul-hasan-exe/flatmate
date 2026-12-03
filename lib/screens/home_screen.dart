import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flatmate/core/icons/iconly.dart';
import 'package:provider/provider.dart';

import '../controllers/flatmate_controller.dart';
import '../controllers/settings_controller.dart';
import '../core/l10n/formatters.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/minimal_bottom_sheet.dart';
import '../core/widgets/minimal_components.dart';
import '../core/widgets/minimal_pill.dart';
import '../models/flat_models.dart';
import '../models/monthly_summary.dart';
import 'monthly_report_screen.dart';
import 'sheets/flatmate_sheets.dart';
import 'widgets/category_totals_card.dart';
import 'widgets/food_fund_tracker_card.dart';

enum _HomeLens { overview, members, report }

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;

  const HomeScreen({
    super.key,
    required this.onNavigateTab,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _HomeLens _lens = _HomeLens.overview;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.watch<FlatMateController>();
    final palette = context.palette;
    final isBangla = s.isBangla;

    final flat = ctrl.flat;
    if (flat == null) {
      return MinimalLoadingState(label: s.loadingLabel);
    }

    final summary = ctrl.monthlySummary;
    final mySummary = summary.forMember(ctrl.user?.uid ?? '');
    final monthKeys = ctrl.availableMonthKeys;

    return RefreshIndicator(
      color: palette.primaryText,
      backgroundColor: palette.card,
      onRefresh: ctrl.refreshData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
        children: [
          // 1. Borderless Inline Status Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      IconlyLight.home,
                      size: 16,
                      color: palette.secondaryText,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        flat.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                Text('·', style: Theme.of(context).textTheme.bodySmall),
                Text(
                  AppFormatters.membersCount(flat.members.length, isBangla),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text('·', style: Theme.of(context).textTheme.bodySmall),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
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
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Text(
                      '${s.invitePrefix}: ${flat.inviteCode}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: palette.primaryText,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ),
                if (ctrl.isOffline) ...[
                  Text('·', style: Theme.of(context).textTheme.bodySmall),
                  Text(
                    s.offlineModeLabel,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: palette.primaryText,
                        ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. Horizontal Scrollable MinimalPill Filters (Sub-views + Month)
          MinimalPillStrip<_HomeLens>(
            items: [
              MinimalPillItem(
                value: _HomeLens.overview,
                label: s.filterOverview,
              ),
              MinimalPillItem(
                value: _HomeLens.members,
                label: s.filterMembers,
                count: AppFormatters.digits('${flat.members.length}', isBangla),
              ),
              MinimalPillItem(
                value: _HomeLens.report,
                label: s.filterReport,
              ),
            ],
            selectedValue: _lens,
            onChanged: (v) => setState(() => _lens = v),
          ),
          const SizedBox(height: 10),
          MinimalPillStrip<String>(
            items: [
              for (final mk in monthKeys)
                MinimalPillItem(
                  value: mk,
                  label: AppFormatters.monthYear(mk, isBangla, short: true),
                ),
            ],
            selectedValue: ctrl.selectedMonthKey,
            onChanged: ctrl.selectMonth,
          ),
          const SizedBox(height: 18),

          if (_lens == _HomeLens.overview)
            _OverviewBody(
              flat: flat,
              summary: summary,
              mySummary: mySummary,
              expenses: ctrl.monthExpenses,
              isManager: ctrl.isManager,
              onNavigateTab: widget.onNavigateTab,
              onOpenMembers: () => setState(() => _lens = _HomeLens.members),
              onOpenReport: () => setState(() => _lens = _HomeLens.report),
            )
          else if (_lens == _HomeLens.members)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _MembersCatalogGrid(
                flat: flat,
                summary: summary,
                currentUid: ctrl.user?.uid ?? '',
                isManager: ctrl.isManager,
              ),
            )
          else
            const MonthlyReportScreen(embedded: true),
        ],
      ),
    );
  }
}

class _SupplySummaryTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final DateTime? date;
  final bool isBangla;
  final String notSetLabel;

  const _SupplySummaryTile({
    required this.icon,
    required this.title,
    required this.date,
    required this.isBangla,
    required this.notSetLabel,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasDate = date != null;
    final primaryText = hasDate
        ? AppFormatters.daysAgoLabel(AppFormatters.daysSince(date!), isBangla)
        : notSetLabel;
    final dateText = hasDate
        ? AppFormatters.date(date!, isBangla)
        : '-';

    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: palette.subtle,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 17, color: palette.primaryText),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 3),
          Text(
            primaryText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 2),
          Text(
            dateText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _OverviewBody extends StatelessWidget {
  final FlatModel flat;
  final MonthlySummary summary;
  final MemberMonthlySummary? mySummary;
  final List<ExpenseModel> expenses;
  final bool isManager;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenMembers;
  final VoidCallback onOpenReport;

  const _OverviewBody({
    required this.flat,
    required this.summary,
    required this.mySummary,
    required this.expenses,
    required this.isManager,
    required this.onNavigateTab,
    required this.onOpenMembers,
    required this.onOpenReport,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final palette = context.palette;
    final isBangla = s.isBangla;

    final baseRent = flat.baseRent;
    final rentPaid = summary.categoryTotals[ExpenseCategory.rent] ?? 0.0;
    final rentRemaining = (baseRent - rentPaid).clamp(0.0, double.infinity);
    final isRentPending = baseRent > 0 && rentRemaining > 0.5;

    final heroStatus = mySummary == null
        ? ''
        : (mySummary!.getsBack
            ? s.statusGetsBack
            : (mySummary!.owes ? s.statusOwes : s.statusSettled));

    final settledCount =
        summary.memberSummaries.where((m) => m.isSettled).length;
    final settledRatio = summary.memberSummaries.isNotEmpty
        ? settledCount / summary.memberSummaries.length
        : 1.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 3. Spacious Hero Card (Rent Status until paid, then Admin / Personal overview)
          BentoCard.hero(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isRentPending) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.rentStatusHeading,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      MinimalPill(
                        label: s.rentDueBadge,
                        selected: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppFormatters.currency(rentRemaining, isBangla),
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${s.rentRemainingLabel} · ${s.totalBaseRentLabel}: ${AppFormatters.currency(baseRent, isBangla)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  ThinProgressBar(
                    progress: baseRent > 0 ? rentPaid / baseRent : 0.0,
                  ),
                  const SizedBox(height: 18),
                  Divider(height: 1, color: palette.border),
                  const SizedBox(height: 16),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.totalBaseRentLabel,
                            value: AppFormatters.currency(baseRent, isBangla),
                          ),
                        ),
                        VerticalDivider(width: 16, color: palette.border),
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.rentPaidLabel,
                            value: AppFormatters.currency(rentPaid, isBangla),
                          ),
                        ),
                        VerticalDivider(width: 16, color: palette.border),
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.metricGrocery,
                            value: AppFormatters.currency(
                              summary.totalGroceryCost,
                              isBangla,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isManager) ...[
                    const SizedBox(height: 20),
                    PrimaryInkButton(
                      label: s.addRentPaymentBtn,
                      icon: IconlyLight.plus,
                      onPressed: () => showMinimalSheet<void>(
                        context: context,
                        builder: (_) => const AddExpenseSheet(
                          initialCategory: ExpenseCategory.rent,
                        ),
                      ),
                    ),
                  ],
                ] else if (isManager) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.adminOverviewHeading,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      if (baseRent > 0)
                        MinimalPill(
                          label: s.rentFullyPaidBadge,
                          selected: false,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppFormatters.currency(summary.totalMonthlySpend, isBangla),
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.totalFlatOutflow,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 20),
                  Divider(height: 1, color: palette.border),
                  const SizedBox(height: 16),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.totalFoodCostLabel,
                            value: AppFormatters.currency(
                              summary.totalGroceryCost,
                              isBangla,
                            ),
                          ),
                        ),
                        VerticalDivider(width: 16, color: palette.border),
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.catRent,
                            value: AppFormatters.currency(rentPaid, isBangla),
                          ),
                        ),
                        VerticalDivider(width: 16, color: palette.border),
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.catElectricity,
                            value: AppFormatters.currency(
                              summary.categoryTotals[
                                      ExpenseCategory.electricity] ??
                                  0.0,
                              isBangla,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  PrimaryInkButton(
                    label: s.addNewExpenseBtn,
                    icon: IconlyLight.plus,
                    onPressed: () => showMinimalSheet<void>(
                      context: context,
                      builder: (_) => const AddExpenseSheet(),
                    ),
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.personalOverviewHeading,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      if (heroStatus.isNotEmpty)
                        MinimalPill(
                          label: heroStatus,
                          selected: !(mySummary?.isSettled ?? true),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    mySummary != null
                        ? AppFormatters.currency(
                            mySummary!.netBalance.abs(),
                            isBangla,
                          )
                        : AppFormatters.currency(
                            summary.totalMonthlySpend,
                            isBangla,
                          ),
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${s.totalFlatOutflow}: ${AppFormatters.currency(summary.totalMonthlySpend, isBangla)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 20),
                  Divider(height: 1, color: palette.border),
                  const SizedBox(height: 16),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.yourTotalPaidLabel,
                            value: AppFormatters.currency(
                              mySummary?.paidExpenses ?? 0,
                              isBangla,
                            ),
                          ),
                        ),
                        VerticalDivider(width: 16, color: palette.border),
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.yourTotalCostLabel,
                            value: AppFormatters.currency(
                              mySummary?.totalPayable ?? 0,
                              isBangla,
                            ),
                          ),
                        ),
                        VerticalDivider(width: 16, color: palette.border),
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.totalFoodCostLabel,
                            value: AppFormatters.currency(
                              summary.totalGroceryCost,
                              isBangla,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 4. Two-Column Bento Grid Quick Modules (12px spacing, 16px radius, 2.5px bars)
          MinimalSectionHeader(title: s.quickBentoSection),
          Row(
            children: [
              Expanded(
                child: _BentoModuleTile(
                  icon: IconlyLight.wallet,
                  title: s.navAccounts,
                  primaryValue: AppFormatters.currency(
                    summary.totalMonthlySpend,
                    isBangla,
                  ),
                  subtitle: s.accountsSubAll,
                  progress: summary.totalMonthlySpend > 0 ? 1.0 : 0.15,
                  onTap: () => onNavigateTab(1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _BentoModuleTile(
                  icon: IconlyLight.swap,
                  title: s.bentoSettleTitle,
                  primaryValue: summary.suggestedTransfers.isEmpty
                      ? s.statusSettled
                      : AppFormatters.currency(
                          summary.suggestedTransfers.fold<double>(
                            0,
                            (prev, e) => prev + e.amount,
                          ),
                          isBangla,
                        ),
                  subtitle: s.accountsSubSettle,
                  progress: settledRatio,
                  onTap: () => isManager && summary.suggestedTransfers.isNotEmpty
                      ? showMinimalSheet<void>(
                          context: context,
                          builder: (_) => AddSettlementSheet(
                            suggested: summary.suggestedTransfers.first,
                          ),
                        )
                      : onNavigateTab(1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _BentoModuleTile(
                  icon: IconlyLight.user,
                  title: s.bentoMembersTitle,
                  primaryValue: AppFormatters.membersCount(
                    flat.members.length,
                    isBangla,
                  ),
                  subtitle: '${s.invitePrefix}: ${flat.inviteCode}',
                  progress: 1.0,
                  onTap: isManager
                      ? () => showMinimalSheet<void>(
                            context: context,
                            builder: (_) => const AddRoommateSheet(),
                          )
                      : onOpenMembers,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _BentoModuleTile(
                  icon: IconlyLight.document,
                  title: s.bentoReportTitle,
                  primaryValue: AppFormatters.monthYear(
                    summary.monthKey,
                    isBangla,
                    short: true,
                  ),
                  subtitle: s.bentoReportSubtitle,
                  progress: summary.totalMonthlySpend > 0 ? 1.0 : 0.15,
                  onTap: onOpenReport,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          FoodFundTrackerCard(
            flat: flat,
            summary: summary,
            s: s,
            onTap: () => showMinimalSheet<void>(
              context: context,
              builder: (_) => const CategoryPaymentSheet(
                category: ExpenseCategory.foodMoney,
              ),
            ),
          ),
          const SizedBox(height: 24),

          MinimalSectionHeader(title: s.billCatalogHeading),
          CategoryTotalsCard(
            summary: summary,
            s: s,
            onCategoryTap: (cat) => showMinimalSheet<void>(
              context: context,
              builder: (_) => CategoryPaymentSheet(category: cat),
            ),
          ),
          const SizedBox(height: 24),

          if (flat.gasCylinderDate != null) ...[
            MinimalSectionHeader(title: s.suppliesSection),
            SizedBox(
              width: double.infinity,
              child: _SupplySummaryTile(
                icon: IconlyLight.chart,
                title: s.gasCylinderLabel,
                date: flat.gasCylinderDate,
                isBangla: isBangla,
                notSetLabel: s.supplyDateNotSet,
              ),
            ),
            const SizedBox(height: 24),
          ],

          // 5. Grouped Recent Expenses with Indented Dividers
          MinimalSectionHeader(
            title: s.recentActivityHeading,
            trailing: GestureDetector(
              onTap: () => onNavigateTab(1),
              child: Text(
                s.viewAll,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: palette.primaryText,
                    ),
              ),
            ),
          ),
          if (expenses.where((e) => !e.category.isFoodMoney).isEmpty)
            MinimalEmptyState(
              icon: IconlyLight.wallet,
              title: s.emptyExpensesTitle,
              subtitle: s.emptyExpensesSubtitle,
              actionLabel: isManager ? s.addNewExpenseBtn : null,
              onAction: isManager
                  ? () => showMinimalSheet<void>(
                        context: context,
                        builder: (_) => const AddExpenseSheet(),
                      )
                  : null,
            )
          else
            Builder(
              builder: (context) {
                final recentExpenses = expenses
                    .where((e) => !e.category.isFoodMoney)
                    .take(5)
                    .toList();
                return BentoCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < recentExpenses.length; i++) ...[
                        if (i > 0) const IndentedHairlineDivider(indent: 62),
                        _ExpenseListRow(
                          expense: recentExpenses[i],
                          isFirst: i == 0,
                          isLast: i == recentExpenses.length - 1,
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _MembersCatalogGrid extends StatelessWidget {
  final FlatModel flat;
  final MonthlySummary summary;
  final String currentUid;
  final bool isManager;

  const _MembersCatalogGrid({
    required this.flat,
    required this.summary,
    required this.currentUid,
    required this.isManager,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final isBangla = s.isBangla;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MinimalSectionHeader(
          title: s.filterMembers,
          trailing: isManager
              ? TonalAddButton(
                  label: s.addOfflineMemberBtn,
                  onTap: () => showMinimalSheet<void>(
                    context: context,
                    builder: (_) => const AddRoommateSheet(),
                  ),
                )
              : null,
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: summary.memberSummaries.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 162,
          ),
          itemBuilder: (context, idx) {
            final ms = summary.memberSummaries[idx];
            final maxMemberSpend = summary.memberSummaries.fold<double>(
              0.0,
              (best, item) =>
                  item.totalUserSpend > best ? item.totalUserSpend : best,
            );
            final spendShare = maxMemberSpend > 0
                ? (ms.totalUserSpend / maxMemberSpend).clamp(0.0, 1.0)
                : 0.0;

            return BentoCard(
              onTap: () => showMinimalSheet<void>(
                context: context,
                builder: (_) => MemberDetailSheet(
                  summary: ms,
                  mealRate: summary.mealRate,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      MonochromeAvatar(
                        name: ms.member.name,
                        size: 34,
                        inverted: ms.member.uid == currentUid,
                      ),
                      const Spacer(),
                      Text(
                        ms.member.isManager ? s.roleManager : s.roleMember,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    ms.member.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    AppFormatters.currency(ms.totalUserSpend, isBangla),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  ThinProgressBar(progress: spendShare),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _HeroMetricItem extends StatelessWidget {
  final String label;
  final String value;

  const _HeroMetricItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ],
    );
  }
}

class _BentoModuleTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String primaryValue;
  final String subtitle;
  final double progress;
  final VoidCallback onTap;

  const _BentoModuleTile({
    required this.icon,
    required this.title,
    required this.primaryValue,
    required this.subtitle,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return BentoCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.subtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 18, color: palette.primaryText),
              ),
              const Spacer(),
              Icon(
                IconlyLight.arrow_right_2,
                size: 16,
                color: palette.secondaryText,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 3),
          Text(
            primaryValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: 12),
          ThinProgressBar(progress: progress),
        ],
      ),
    );
  }
}

class _ExpenseListRow extends StatelessWidget {
  final ExpenseModel expense;
  final bool isFirst;
  final bool isLast;

  const _ExpenseListRow({
    required this.expense,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final palette = context.palette;

    return InkWell(
      onTap: () => showMinimalSheet<void>(
        context: context,
        builder: (_) => ExpenseDetailSheet(expense: expense),
      ),
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(16) : Radius.zero,
        bottom: isLast ? const Radius.circular(16) : Radius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: palette.subtle,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(
                expense.category.icon,
                size: 18,
                color: palette.primaryText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${s.expenseActorPrefix(expense.category.isMealPool)} ${expense.paidByName} · ${AppFormatters.date(expense.date, s.isBangla, includeYear: false)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppFormatters.currency(expense.amount, s.isBangla),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  expense.category.label(s),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
