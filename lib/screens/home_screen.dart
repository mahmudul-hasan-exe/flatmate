import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flatmate/core/icons/iconly.dart';
import 'package:provider/provider.dart';

import '../controllers/flatmate_controller.dart';
import '../controllers/settings_controller.dart';
import '../core/l10n/formatters.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/minimal_app_bar.dart';
import '../core/widgets/minimal_bottom_sheet.dart';
import '../core/widgets/minimal_components.dart';
import '../core/widgets/minimal_pill.dart';
import '../models/flat_models.dart';
import '../models/monthly_summary.dart';
import 'sheets/flatmate_sheets.dart';
import 'widgets/category_totals_card.dart';
import 'widgets/food_fund_tracker_card.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const HomeScreen({
    super.key,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.watch<FlatMateController>();
    final palette = context.palette;
    final isBangla = s.isBangla;

    final flat = ctrl.flat;
    if (flat == null) {
      return const _HomeLoadingView();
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
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const FlatMembersScreen(),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      AppFormatters.membersCount(
                        flat.members.length,
                        isBangla,
                      ),
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(
                            color: palette.primaryText,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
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

          // 2. Horizontal Scrollable 5-Month Filter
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

          // 3. Default Overview Home Body
          _OverviewBody(
            flat: flat,
            summary: summary,
            mySummary: mySummary,
            expenses: ctrl.monthExpenses,
            isManager: ctrl.isManager,
            onNavigateTab: onNavigateTab,
          ),
        ],
      ),
    );
  }
}

class FlatMembersScreen extends StatelessWidget {
  const FlatMembersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.watch<FlatMateController>();
    final palette = context.palette;
    final isBangla = s.isBangla;
    final flat = ctrl.flat;

    return Scaffold(
      backgroundColor: palette.scaffold,
      appBar: MinimalAppBar(
        title: s.filterMembers,
        isBangla: isBangla,
        showNotificationBell: false,
        showBackButton: true,
      ),
      body: flat == null
          ? MinimalLoadingState(label: s.loadingLabel)
          : ListView(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 28),
              children: [
                MinimalPillStrip<String>(
                  items: [
                    for (final mk in ctrl.availableMonthKeys)
                      MinimalPillItem(
                        value: mk,
                        label: AppFormatters.monthYear(
                          mk,
                          isBangla,
                          short: true,
                        ),
                      ),
                  ],
                  selectedValue: ctrl.selectedMonthKey,
                  onChanged: ctrl.selectMonth,
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _MembersCatalogGrid(
                    flat: flat,
                    summary: ctrl.monthlySummary,
                    currentUid: ctrl.user?.uid ?? '',
                    isManager: ctrl.isManager,
                  ),
                ),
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

  const _OverviewBody({
    required this.flat,
    required this.summary,
    required this.mySummary,
    required this.expenses,
    required this.isManager,
    required this.onNavigateTab,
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 3. Spacious Hero Card (Rent Status until paid, then Admin / Personal overview)
          BentoCard.hero(
            onTap: (!isRentPending && !isManager && mySummary != null)
                ? () => showMinimalSheet<void>(
                      context: context,
                      builder: (_) => MemberDetailSheet(
                        summary: mySummary!,
                      ),
                    )
                : null,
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
                  const SizedBox(height: 16),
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
                      MinimalPill(
                        label: baseRent > 0 ? s.rentFullyPaidBadge : s.roleMember,
                        selected: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppFormatters.currency(
                      mySummary?.totalUserSpend ?? 0,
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
                            label: s.catRent,
                            value: AppFormatters.currency(
                              mySummary?.rentPaid ?? 0,
                              isBangla,
                            ),
                          ),
                        ),
                        VerticalDivider(width: 16, color: palette.border),
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.accountsSubFoodMoney,
                            value: AppFormatters.currency(
                              mySummary?.foodMoneyPaid ?? 0,
                              isBangla,
                            ),
                          ),
                        ),
                        VerticalDivider(width: 16, color: palette.border),
                        Expanded(
                          child: _HeroMetricItem(
                            label: s.memberOtherBillsLabel,
                            value: AppFormatters.currency(
                              mySummary?.otherBillsPaid ?? 0,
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
            mainAxisExtent: 146,
          ),
          itemBuilder: (context, idx) {
            final ms = summary.memberSummaries[idx];

            return BentoCard(
              onTap: () => showMinimalSheet<void>(
                context: context,
                builder: (_) => MemberDetailSheet(
                  summary: ms,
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

/// Pulsing monochrome skeleton loading view for HomeScreen.
class _HomeLoadingView extends StatefulWidget {
  const _HomeLoadingView();

  @override
  State<_HomeLoadingView> createState() => _HomeLoadingViewState();
}

class _HomeLoadingViewState extends State<_HomeLoadingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.45, end: 0.9).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return FadeTransition(
      opacity: _opacity,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Row(
            children: [
              _SkeletonBox(width: 140, height: 18, color: palette.subtle),
              const SizedBox(width: 10),
              _SkeletonBox(width: 72, height: 16, color: palette.subtle),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _SkeletonBox(
                width: 84,
                height: 32,
                radius: 999,
                color: palette.subtle,
              ),
              const SizedBox(width: 8),
              _SkeletonBox(
                width: 84,
                height: 32,
                radius: 999,
                color: palette.subtle,
              ),
              const SizedBox(width: 8),
              _SkeletonBox(
                width: 84,
                height: 32,
                radius: 999,
                color: palette.subtle,
              ),
            ],
          ),
          const SizedBox(height: 18),
          _SkeletonBox(
            width: double.infinity,
            height: 148,
            radius: 16,
            color: palette.card,
            borderColor: palette.border,
          ),
          const SizedBox(height: 20),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              for (var i = 0; i < 4; i++)
                _SkeletonBox(
                  width: double.infinity,
                  height: 92,
                  radius: 16,
                  color: palette.card,
                  borderColor: palette.border,
                ),
            ],
          ),
          const SizedBox(height: 20),
          _SkeletonBox(
            width: double.infinity,
            height: 132,
            radius: 16,
            color: palette.card,
            borderColor: palette.border,
          ),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  final Color color;
  final Color? borderColor;

  const _SkeletonBox({
    required this.width,
    required this.height,
    this.radius = 8,
    required this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1)
            : null,
      ),
    );
  }
}
