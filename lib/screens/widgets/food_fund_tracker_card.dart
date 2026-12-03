import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/minimal_components.dart';
import '../../core/widgets/minimal_pill.dart';
import '../../models/flat_models.dart';
import '../../models/monthly_summary.dart';

/// Displays who contributed food money, total bazaar spend, and remaining fund.
class FoodFundTrackerCard extends StatelessWidget {
  final FlatModel flat;
  final MonthlySummary summary;
  final AppStrings s;
  final VoidCallback? onTap;

  const FoodFundTrackerCard({
    super.key,
    required this.flat,
    required this.summary,
    required this.s,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isBangla = s.isBangla;
    final totalDeposited = summary.totalFoodMoneyPaid;
    final totalSpent = summary.totalGroceryCost;
    final remaining = summary.remainingFoodFund;

    final paidByMember = <String, double>{
      for (final m in flat.members)
        m.uid: summary.foodMoneyPaidByMember[m.uid] ?? 0.0,
    };
    final paidCount = paidByMember.values.where((v) => v > 0.5).length;
    final memberCount = flat.members.length;
    final progress = totalDeposited > 0
        ? (totalSpent / totalDeposited).clamp(0.0, 1.0)
        : 0.0;

    return BentoCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.foodFundHeading,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const SizedBox(width: 8),
              MinimalPill(
                label: s.payersSummary(paidCount, memberCount),
                selected: paidCount > 0,
              ),
            ],
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _FoodMetricColumn(
                    label: s.foodFundDepositedShort,
                    value: AppFormatters.currency(totalDeposited, isBangla),
                  ),
                ),
                VerticalDivider(width: 16, color: palette.border),
                Expanded(
                  child: _FoodMetricColumn(
                    label: s.foodFundSpentShort,
                    value: AppFormatters.currency(totalSpent, isBangla),
                  ),
                ),
                VerticalDivider(width: 16, color: palette.border),
                Expanded(
                  child: _FoodMetricColumn(
                    label: s.foodFundRemainingShort,
                    value: AppFormatters.currency(remaining, isBangla),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ThinProgressBar(progress: progress),
          const SizedBox(height: 12),
          Divider(height: 1, color: palette.border),
          const SizedBox(height: 10),
          Text(
            s.foodPaymentsByMemberHeading,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final m in flat.members)
                Builder(
                  builder: (context) {
                    final paid = paidByMember[m.uid] ?? 0.0;
                    final isPaid = paid > 0.5;
                    return MinimalPill(
                      label: isPaid
                          ? '${m.name}: ${AppFormatters.currency(paid, isBangla)}'
                          : '${m.name}: ${s.unpaidStatusBadge}',
                      selected: isPaid,
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FoodMetricColumn extends StatelessWidget {
  final String label;
  final String value;

  const _FoodMetricColumn({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 3),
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
