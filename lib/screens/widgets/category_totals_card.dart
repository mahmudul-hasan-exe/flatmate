import 'package:flatmate/core/icons/iconly.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/minimal_components.dart';
import '../../models/flat_models.dart';
import '../../models/monthly_summary.dart';

/// Displays individual monthly totals for house rent and each utility category.
class CategoryTotalsCard extends StatelessWidget {
  final MonthlySummary summary;
  final AppStrings s;
  final ValueChanged<ExpenseCategory>? onCategoryTap;
  final bool showGasCylinderDateCard;
  final DateTime? gasCylinderDate;
  final VoidCallback? onGasCylinderTap;

  const CategoryTotalsCard({
    super.key,
    required this.summary,
    required this.s,
    this.onCategoryTap,
    this.showGasCylinderDateCard = false,
    this.gasCylinderDate,
    this.onGasCylinderTap,
  });

  static const List<ExpenseCategory> _coreBillCategories = <ExpenseCategory>[
    ExpenseCategory.rent,
    ExpenseCategory.electricity,
    ExpenseCategory.gas,
    ExpenseCategory.water,
    ExpenseCategory.internet,
    ExpenseCategory.maid,
    ExpenseCategory.service,
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isBangla = s.isBangla;

    final categories = <ExpenseCategory>[
      ..._coreBillCategories,
      if ((summary.categoryTotals[ExpenseCategory.gasCylinder] ?? 0) > 0 &&
          !showGasCylinderDateCard)
        ExpenseCategory.gasCylinder,
      if ((summary.categoryTotals[ExpenseCategory.household] ?? 0) > 0)
        ExpenseCategory.household,
    ];

    final totalItems =
        categories.length + (showGasCylinderDateCard ? 1 : 0);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: totalItems,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 86,
      ),
      itemBuilder: (context, idx) {
        if (showGasCylinderDateCard && idx == categories.length) {
          final date = gasCylinderDate;
          return BentoCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: onGasCylinderTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      IconlyLight.chart,
                      size: 16,
                      color: palette.secondaryText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.gasCylinderLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                Text(
                  date != null
                      ? AppFormatters.date(date, isBangla, includeYear: true)
                      : s.supplyDateNotSet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          );
        }

        final cat = categories[idx];
        final total = summary.categoryTotals[cat] ?? 0.0;
        return BentoCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: onCategoryTap == null ? null : () => onCategoryTap!(cat),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(cat.icon, size: 16, color: palette.secondaryText),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      cat.label(s),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              Text(
                AppFormatters.currency(total, isBangla),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        );
      },
    );
  }
}
