import 'package:flutter/material.dart';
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
import 'sheets/flatmate_sheets.dart';
import 'widgets/food_fund_tracker_card.dart';

enum _AccountsView { all, foodMoney, grocery, bills }

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  _AccountsView _view = _AccountsView.all;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.watch<FlatMateController>();
    final palette = context.palette;
    final isBangla = s.isBangla;
    final summary = ctrl.monthlySummary;

    final allExpenses = ctrl.monthExpenses;
    final filteredExpenses = switch (_view) {
      _AccountsView.all =>
        allExpenses.where((e) => !e.category.isFoodMoney).toList(),
      _AccountsView.foodMoney =>
        allExpenses.where((e) => e.category.isFoodMoney).toList(),
      _AccountsView.bills =>
        allExpenses.where((e) => e.category.isBill).toList(),
      _AccountsView.grocery => allExpenses
          .where((e) => !e.category.isBill && !e.category.isFoodMoney)
          .toList(),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Single MinimalPill selector row + Tonal add (+) button
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 4, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: MinimalPillStrip<_AccountsView>(
                  padding: const EdgeInsets.only(left: 20, right: 8),
                  items: [
                    MinimalPillItem(
                      value: _AccountsView.all,
                      label: s.accountsSubAll,
                    ),
                    MinimalPillItem(
                      value: _AccountsView.foodMoney,
                      label: s.accountsSubFoodMoney,
                    ),
                    MinimalPillItem(
                      value: _AccountsView.grocery,
                      label: s.accountsSubGrocery,
                    ),
                    MinimalPillItem(
                      value: _AccountsView.bills,
                      label: s.accountsSubBills,
                    ),
                  ],
                  selectedValue: _view,
                  onChanged: (v) => setState(() => _view = v),
                ),
              ),
              if (ctrl.isManager)
                TonalAddButton(
                  onTap: () {
                    showMinimalSheet<void>(
                      context: context,
                      builder: (_) => AddExpenseSheet(
                        initialCategory: switch (_view) {
                          _AccountsView.foodMoney => ExpenseCategory.foodMoney,
                          _AccountsView.bills => ExpenseCategory.rent,
                          _ => ExpenseCategory.grocery,
                        },
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
        Expanded(
          child: CustomScrollView(
            slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        4,
                        20,
                        filteredExpenses.isEmpty ? 0 : 28,
                      ),
                      sliver: SliverList.list(
                        children: [
                          if ((_view == _AccountsView.all ||
                                  _view == _AccountsView.bills) &&
                              (ctrl.flat?.baseRent ?? 0) > 0) ...[
                            _RentTrackerBanner(
                              ctrl: ctrl,
                              summary: summary,
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_view == _AccountsView.all ||
                              _view == _AccountsView.foodMoney ||
                              _view == _AccountsView.grocery) ...[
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
                            const SizedBox(height: 20),
                          ],
                          // Two-column Bento Grid Catalog for Rent & Bills or Bazaar & Home
                          if (_view == _AccountsView.bills ||
                              _view == _AccountsView.grocery) ...[
                            MinimalSectionHeader(
                              title: _view == _AccountsView.bills
                                  ? s.billCatalogHeading
                                  : s.accountsSubGrocery,
                            ),
                            _CategoryBentoGrid(
                              categories: _view == _AccountsView.bills
                                  ? const [
                                      ExpenseCategory.rent,
                                      ExpenseCategory.electricity,
                                      ExpenseCategory.gas,
                                      ExpenseCategory.water,
                                      ExpenseCategory.internet,
                                      ExpenseCategory.maid,
                                      ExpenseCategory.service,
                                    ]
                                  : const [
                                      ExpenseCategory.grocery,
                                      ExpenseCategory.household,
                                    ],
                              categoryTotals: summary.categoryTotals,
                              expenses: allExpenses,
                              memberUids: {
                                for (final m in ctrl.flat?.members ?? const [])
                                  m.uid,
                              },
                              showGasCylinderDateCard:
                                  _view == _AccountsView.bills,
                              gasCylinderDate: ctrl.flat?.gasCylinderDate,
                              onPickGasCylinderDate: ctrl.isManager
                                  ? () async {
                                      final now = DateTime.now();
                                      final initial =
                                          ctrl.flat?.gasCylinderDate ?? now;
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            initial.isAfter(now) ? now : initial,
                                        firstDate: DateTime(now.year - 2),
                                        lastDate: now,
                                      );
                                      if (picked != null) {
                                        await ctrl.updateGasCylinderDate(picked);
                                      }
                                    }
                                  : null,
                            ),
                            const SizedBox(height: 22),
                          ],

                          MinimalSectionHeader(
                            title:
                                '${switch (_view) { _AccountsView.foodMoney => s.foodMoneyLedgerHeading, _AccountsView.grocery => s.bazaarLedgerHeading, _ => s.expenseListHeading }} · ${AppFormatters.monthYear(ctrl.selectedMonthKey, isBangla, short: true)}',
                          ),
                          if (filteredExpenses.isNotEmpty)
                            BentoCard(
                              padding: EdgeInsets.zero,
                              child: Column(
                                children: [
                                  for (var i = 0;
                                      i < filteredExpenses.length;
                                      i++) ...[
                                    if (i > 0)
                                      const IndentedHairlineDivider(indent: 62),
                                    Builder(
                                      builder: (context) {
                                        final exp = filteredExpenses[i];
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
                                            bottom:
                                                i == filteredExpenses.length - 1
                                                    ? const Radius.circular(16)
                                                    : Radius.zero,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 14,
                                            ),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 36,
                                                  height: 36,
                                                  decoration: BoxDecoration(
                                                    color: palette.subtle,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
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
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        exp.title,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .titleSmall,
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        '${s.expenseActorPrefix(exp.category.isMealPool)} ${exp.paidByName} · ${AppFormatters.date(exp.date, isBangla, includeYear: false)}',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .bodySmall,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.end,
                                                  children: [
                                                    Text(
                                                      AppFormatters.currency(
                                                        exp.amount,
                                                        isBangla,
                                                      ),
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleSmall,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      exp.category.label(s),
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .labelSmall,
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
                        ],
                      ),
                    ),
                    if (filteredExpenses.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: MinimalEmptyState(
                            icon: IconlyLight.wallet,
                            title: s.emptyExpensesTitle,
                            subtitle: s.emptyExpensesSubtitle,
                            actionLabel:
                                ctrl.isManager ? s.addNewExpenseBtn : null,
                            onAction: ctrl.isManager
                                ? () => showMinimalSheet<void>(
                                      context: context,
                                      builder: (_) => AddExpenseSheet(
                                        initialCategory: switch (_view) {
                                          _AccountsView.foodMoney =>
                                            ExpenseCategory.foodMoney,
                                          _AccountsView.bills =>
                                            ExpenseCategory.rent,
                                          _ => ExpenseCategory.grocery,
                                        },
                                      ),
                                    )
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _RentTrackerBanner extends StatelessWidget {
  final FlatMateController ctrl;
  final MonthlySummary summary;

  const _RentTrackerBanner({
    required this.ctrl,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final palette = context.palette;
    final isBangla = s.isBangla;
    final flat = ctrl.flat!;
    final baseRent = flat.baseRent;
    final rentPaid = summary.categoryTotals[ExpenseCategory.rent] ?? 0.0;
    final rentRemaining = (baseRent - rentPaid).clamp(0.0, double.infinity);

    final paidByMember = <String, double>{
      for (final m in flat.members) m.uid: 0.0,
    };
    for (final exp in ctrl.monthExpenses) {
      if (exp.category == ExpenseCategory.rent) {
        paidByMember[exp.paidByUid] =
            (paidByMember[exp.paidByUid] ?? 0.0) + exp.amount;
      }
    }

    return BentoCard(
      onTap: () => showMinimalSheet<void>(
        context: context,
        builder: (_) => const CategoryPaymentSheet(category: ExpenseCategory.rent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                s.rentPaymentTrackerHeading,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Spacer(),
              MinimalPill(
                label: rentRemaining > 0.5
                    ? '${s.rentRemainingLabel}: ${AppFormatters.currency(rentRemaining, isBangla)}'
                    : s.rentFullyPaidBadge,
                selected: rentRemaining > 0.5,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${s.totalBaseRentLabel}: ${AppFormatters.currency(baseRent, isBangla)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                '${s.rentPaidLabel}: ${AppFormatters.currency(rentPaid, isBangla)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: palette.border),
          const SizedBox(height: 10),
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

class _CategoryBentoGrid extends StatelessWidget {
  final List<ExpenseCategory> categories;
  final Map<ExpenseCategory, double> categoryTotals;
  final List<ExpenseModel> expenses;
  final Set<String> memberUids;
  final bool showGasCylinderDateCard;
  final DateTime? gasCylinderDate;
  final VoidCallback? onPickGasCylinderDate;

  const _CategoryBentoGrid({
    required this.categories,
    required this.categoryTotals,
    required this.expenses,
    required this.memberUids,
    this.showGasCylinderDateCard = false,
    this.gasCylinderDate,
    this.onPickGasCylinderDate,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final palette = context.palette;
    final totalItems =
        categories.length + (showGasCylinderDateCard ? 1 : 0);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: totalItems,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 136,
      ),
      itemBuilder: (context, idx) {
        if (showGasCylinderDateCard && idx == categories.length) {
          final date = gasCylinderDate;
          return BentoCard(
            onTap: onPickGasCylinderDate,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: palette.subtle,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        IconlyLight.chart,
                        size: 17,
                        color: palette.primaryText,
                      ),
                    ),
                    const Spacer(),
                    if (onPickGasCylinderDate != null)
                      Icon(
                        IconlyLight.calendar,
                        size: 16,
                        color: palette.secondaryText,
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  s.gasCylinderLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 3),
                Text(
                  date != null
                      ? AppFormatters.date(date, s.isBangla, includeYear: true)
                      : s.supplyDateNotSet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (date != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    AppFormatters.daysAgoLabel(
                      AppFormatters.daysSince(date),
                      s.isBangla,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ],
            ),
          );
        }

        final cat = categories[idx];
        final total = categoryTotals[cat] ?? 0.0;
        final memberCount = memberUids.length;
        final payerUids = expenses
            .where(
              (e) =>
                  e.category == cat &&
                  e.amount > 0 &&
                  (memberUids.isEmpty || memberUids.contains(e.paidByUid)),
            )
            .map((e) => e.paidByUid)
            .toSet();

        return BentoCard(
          onTap: () => showMinimalSheet<void>(
            context: context,
            builder: (_) => CategoryPaymentSheet(category: cat),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: palette.subtle,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Icon(cat.icon, size: 17, color: palette.primaryText),
                  ),
                  const Spacer(),
                  Icon(
                    IconlyLight.arrow_right_2,
                    size: 16,
                    color: palette.secondaryText,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                cat.label(s),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 3),
              Text(
                AppFormatters.currency(total, s.isBangla),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (memberCount > 0) ...[
                const SizedBox(height: 2),
                Text(
                  s.categoryCountSummary(
                    payerUids.length,
                    memberCount,
                    cat.isMealPool,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

