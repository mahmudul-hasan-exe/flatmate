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
import '../models/monthly_summary.dart';
import 'sheets/flatmate_sheets.dart';
import 'widgets/food_fund_tracker_card.dart';

enum _AccountsView { all, foodMoney, grocery, bills, settlements }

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
      _AccountsView.settlements => const <ExpenseModel>[],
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
                    MinimalPillItem(
                      value: _AccountsView.settlements,
                      label: s.accountsSubSettle,
                    ),
                  ],
                  selectedValue: _view,
                  onChanged: (v) => setState(() => _view = v),
                ),
              ),
              if (ctrl.isManager && _view != _AccountsView.settlements)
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
          child: _view == _AccountsView.settlements
              ? _SettlementsWorkspace(ctrl: ctrl)
              : CustomScrollView(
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

  const _CategoryBentoGrid({
    required this.categories,
    required this.categoryTotals,
    required this.expenses,
    required this.memberUids,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final palette = context.palette;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: categories.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 136,
      ),
      itemBuilder: (context, idx) {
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

class _SettlementsWorkspace extends StatelessWidget {
  final FlatMateController ctrl;

  const _SettlementsWorkspace({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final palette = context.palette;
    final isBangla = s.isBangla;
    final summary = ctrl.monthlySummary;
    final settlements = ctrl.monthSettlements;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            settlements.isEmpty ? 0 : 28,
          ),
          sliver: SliverList.list(
            children: [
              MinimalSectionHeader(title: s.bazaarReimbursementSectionTitle),
              _BazaarReimbursementCard(
                ctrl: ctrl,
                summary: summary,
                s: s,
              ),
              const SizedBox(height: 12),
              PrimaryInkButton(
                label: ctrl.isManager
                    ? s.managerManageBazaarReimbursementBtn
                    : s.memberAddOwnBazaarBtn,
                icon: IconlyLight.bag,
                onPressed: () => showMinimalSheet<void>(
                  context: context,
                  builder: (_) => const BazaarReimbursementSheet(),
                ),
              ),
              const SizedBox(height: 24),
              MinimalSectionHeader(title: s.suggestedTransfersHeading),
              if (summary.suggestedTransfers.isEmpty)
                BentoCard(
                  child: Row(
                    children: [
                      Icon(
                        IconlyLight.tick_square,
                        size: 20,
                        color: palette.primaryText,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.allSettledMessage,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                )
              else
                BentoCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0;
                          i < summary.suggestedTransfers.length;
                          i++) ...[
                        if (i > 0) const IndentedHairlineDivider(indent: 58),
                        Builder(
                          builder: (context) {
                            final tr = summary.suggestedTransfers[i];
                            return InkWell(
                              onTap: ctrl.isManager
                                  ? () => showMinimalSheet<void>(
                                        context: context,
                                        builder: (_) =>
                                            AddSettlementSheet(suggested: tr),
                                      )
                                  : null,
                              borderRadius: BorderRadius.vertical(
                                top: i == 0
                                    ? const Radius.circular(16)
                                    : Radius.zero,
                                bottom: i ==
                                        summary.suggestedTransfers.length - 1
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
                                    MonochromeAvatar(
                                      name: tr.from.name,
                                      size: 34,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        '${tr.from.name} → ${tr.to.name}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      AppFormatters.currency(
                                        tr.amount,
                                        isBangla,
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                    ),
                                    if (ctrl.isManager) ...[
                                      const SizedBox(width: 6),
                                      Icon(
                                        IconlyLight.arrow_right_2,
                                        size: 16,
                                        color: palette.secondaryText,
                                      ),
                                    ],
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
              if (ctrl.isManager) ...[
                const SizedBox(height: 12),
                SecondaryHairlineButton(
                  label: s.recordPaymentBtn,
                  icon: IconlyLight.swap,
                  onPressed: () => showMinimalSheet<void>(
                    context: context,
                    builder: (_) => const AddSettlementSheet(),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              MinimalSectionHeader(title: s.settlementHistoryHeading),
              if (settlements.isNotEmpty)
                BentoCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < settlements.length; i++) ...[
                        if (i > 0) const IndentedHairlineDivider(indent: 58),
                        Builder(
                          builder: (context) {
                            final item = settlements[i];
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: palette.subtle,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      IconlyLight.swap,
                                      size: 17,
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
                                          '${item.fromName} → ${item.toName}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${item.method.label(s)} · ${AppFormatters.date(item.date, isBangla, includeYear: false)}${item.note.trim().isNotEmpty ? ' · ${item.note.trim()}' : ''}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    AppFormatters.currency(
                                      item.amount,
                                      isBangla,
                                    ),
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                  if (ctrl.isManager)
                                    IconButton(
                                      onPressed: () =>
                                          ctrl.deleteSettlement(item.id),
                                      icon: Icon(
                                        IconlyLight.delete,
                                        size: 17,
                                        color: palette.secondaryText,
                                      ),
                                    ),
                                ],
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
        if (settlements.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: MinimalEmptyState(
                icon: IconlyLight.swap,
                title: s.emptySettlementsTitle,
                subtitle: s.emptySettlementsSubtitle,
              ),
            ),
          ),
      ],
    );
  }
}

class _BazaarReimbursementCard extends StatelessWidget {
  final FlatMateController ctrl;
  final MonthlySummary summary;
  final AppStrings s;

  const _BazaarReimbursementCard({
    required this.ctrl,
    required this.summary,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isBangla = s.isBangla;
    final items = summary.bazaarReimbursements;

    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _BazaarFundMetric(
                    label: s.bazaarFundCollectedLabel,
                    value: AppFormatters.currency(
                      summary.totalFoodMoneyPaid,
                      isBangla,
                    ),
                  ),
                ),
                VerticalDivider(width: 16, color: palette.border),
                Expanded(
                  child: _BazaarFundMetric(
                    label: s.bazaarFundSpentLabel,
                    value: AppFormatters.currency(
                      summary.totalGroceryCost,
                      isBangla,
                    ),
                  ),
                ),
                VerticalDivider(width: 16, color: palette.border),
                Expanded(
                  child: _BazaarFundMetric(
                    label: s.bazaarFundAvailableLabel,
                    value: AppFormatters.currency(
                      summary.remainingFoodFund,
                      isBangla,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: palette.border),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Text(
              s.bazaarOutOfPocketEmptyNote,
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) ...[
                const SizedBox(height: 12),
                Divider(height: 1, color: palette.border),
                const SizedBox(height: 12),
              ],
              Builder(
                builder: (context) {
                  final item = items[i];
                  final titles = item.bazaarExpenses
                      .map((e) => e.title.trim())
                      .where((t) => t.isNotEmpty)
                      .toList();
                  final summaryTitles = titles.length <= 2
                      ? titles.join(', ')
                      : '${titles.take(2).join(', ')} +${AppFormatters.digits('${titles.length - 2}', isBangla)}';

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MonochromeAvatar(
                        name: item.buyer.name,
                        size: 36,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.buyer.name,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            if (summaryTitles.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                summaryTitles,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: 3),
                            Text(
                              s.bazaarSpentAndPaidSummary(
                                AppFormatters.currency(
                                  item.bazaarSpent,
                                  isBangla,
                                ),
                                AppFormatters.currency(
                                  item.reimbursedAmount,
                                  isBangla,
                                ),
                              ),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            item.isSettled
                                ? s.bazaarSettledBadge
                                : s.bazaarPendingBadge(
                                    AppFormatters.currency(
                                      item.pendingAmount,
                                      isBangla,
                                    ),
                                  ),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          if (!item.isSettled && ctrl.isManager) ...[
                            const SizedBox(height: 6),
                            MinimalPill(
                              label: s.payReimbursementNowAction,
                              selected: true,
                              onTap: () => showMinimalSheet<void>(
                                context: context,
                                builder: (_) => AddSettlementSheet(
                                  suggested: SuggestedTransfer(
                                    from: item.manager,
                                    to: item.buyer,
                                    amount: item.pendingAmount,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}

class _BazaarFundMetric extends StatelessWidget {
  final String label;
  final String value;

  const _BazaarFundMetric({
    required this.label,
    required this.value,
  });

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
