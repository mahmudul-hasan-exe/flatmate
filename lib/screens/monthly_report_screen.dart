import 'package:flutter/material.dart';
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
import 'sheets/flatmate_sheets.dart';
import 'widgets/food_fund_tracker_card.dart';

class MonthlyReportScreen extends StatelessWidget {
  final bool embedded;

  const MonthlyReportScreen({
    super.key,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.watch<FlatMateController>();
    final palette = context.palette;
    final summary = ctrl.monthlySummary;
    final isBangla = s.isBangla;
    final monthKeys = ctrl.availableMonthKeys;

    final content = ListView(
      padding: EdgeInsets.fromLTRB(20, embedded ? 0 : 6, 20, 32),
      physics: embedded
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      shrinkWrap: embedded,
      children: [
        if (!embedded) ...[
          MinimalPillStrip<String>(
            padding: EdgeInsets.zero,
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
          const SizedBox(height: 16),
        ],
        // Hero Report Card
        BentoCard.hero(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${s.reportOverviewHeading} · ${AppFormatters.monthYear(summary.monthKey, isBangla)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Text(
                AppFormatters.currency(summary.totalMonthlySpend, isBangla),
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 20),
              Divider(height: 1, color: palette.border),
              const SizedBox(height: 16),
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _MetricColumn(
                        label: s.metricGrocery,
                        value: AppFormatters.currency(
                          summary.totalGroceryCost,
                          isBangla,
                        ),
                      ),
                    ),
                    VerticalDivider(width: 16, color: palette.border),
                    Expanded(
                      child: _MetricColumn(
                        label: s.metricRentBills,
                        value: AppFormatters.currency(
                          summary.totalRentAndBills,
                          isBangla,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (ctrl.flat != null) ...[
          FoodFundTrackerCard(
            flat: ctrl.flat!,
            summary: summary,
            s: s,
            onTap: () => showMinimalSheet<void>(
              context: context,
              builder: (_) => const CategoryPaymentSheet(
                category: ExpenseCategory.foodMoney,
              ),
            ),
          ),
          const SizedBox(height: 22),
        ],
        // Category Breakdown (actual expenses only; Food Money deposits stay separate)
        Builder(
          builder: (context) {
            final expenseCategoryEntries = summary.categoryTotals.entries
                .where((e) => !e.key.isFoodMoney)
                .toList();
            if (expenseCategoryEntries.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MinimalSectionHeader(title: s.reportCategoryHeading),
                BentoCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < expenseCategoryEntries.length; i++) ...[
                        if (i > 0) const SizedBox(height: 14),
                        Builder(
                          builder: (context) {
                            final entry = expenseCategoryEntries[i];
                            final ratio = summary.totalMonthlySpend > 0
                                ? entry.value / summary.totalMonthlySpend
                                : 0.0;
                            return Column(
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      entry.key.icon,
                                      size: 18,
                                      color: palette.primaryText,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        entry.key.label(s),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    ),
                                    Text(
                                      AppFormatters.currency(
                                        entry.value,
                                        isBangla,
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ThinProgressBar(progress: ratio),
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
              ],
            );
          },
        ),
        // Member Financial Audit
        MinimalSectionHeader(title: s.reportMemberAuditHeading),
        for (var i = 0; i < summary.memberSummaries.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final ms = summary.memberSummaries[i];
              final badge = ms.getsBack
                  ? s.statusGetsBack
                  : (ms.owes ? s.statusOwes : s.statusSettled);
              return BentoCard(
                onTap: () => showMinimalSheet<void>(
                  context: context,
                  builder: (_) => MemberDetailSheet(
                    summary: ms,
                    mealRate: summary.mealRate,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        MonochromeAvatar(name: ms.member.name, size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ms.member.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${s.memberSummaryTotalPayable}: ${AppFormatters.currency(ms.totalPayable, isBangla)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              AppFormatters.currency(
                                ms.netBalance.abs(),
                                isBangla,
                              ),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              badge,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: palette.border),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _AuditMiniStat(
                            label: s.memberSummaryPaid,
                            value: AppFormatters.currency(
                              ms.paidExpenses,
                              isBangla,
                            ),
                          ),
                        ),
                        Expanded(
                          child: _AuditMiniStat(
                            label: s.individualMealCostLabel,
                            value: AppFormatters.currency(
                              ms.mealCost,
                              isBangla,
                            ),
                          ),
                        ),
                        Expanded(
                          child: _AuditMiniStat(
                            label: s.memberSummaryBillShare,
                            value: AppFormatters.currency(
                              ms.billShare,
                              isBangla,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );

    if (embedded) return content;

    return Scaffold(
      backgroundColor: palette.scaffold,
      appBar: MinimalAppBar(
        title: s.monthlyReportTitle,
        isBangla: isBangla,
        showNotificationBell: false,
        showBackButton: true,
      ),
      body: content,
    );
  }
}

class _MetricColumn extends StatelessWidget {
  final String label;
  final String value;

  const _MetricColumn({required this.label, required this.value});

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

class _AuditMiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _AuditMiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: context.palette.primaryText,
              ),
        ),
      ],
    );
  }
}
