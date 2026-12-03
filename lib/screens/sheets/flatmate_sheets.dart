import 'package:flutter/material.dart';
import 'package:flatmate/core/icons/iconly.dart';
import 'package:provider/provider.dart';

import '../../controllers/flatmate_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/minimal_bottom_sheet.dart';
import '../../core/widgets/minimal_components.dart';
import '../../core/widgets/minimal_pill.dart';
import '../../models/flat_models.dart';
import '../../models/monthly_summary.dart';
import '../../services/real_time_clock.dart';

// =============================================================================
// 1. Add Expense Bottom Sheet (Rent, Utilities, Groceries, Household)
// =============================================================================

class AddExpenseSheet extends StatefulWidget {
  final ExpenseCategory initialCategory;
  final String? initialPaidByUid;
  final double? initialAmount;
  final String? initialTitle;

  const AddExpenseSheet({
    super.key,
    this.initialCategory = ExpenseCategory.grocery,
    this.initialPaidByUid,
    this.initialAmount,
    this.initialTitle,
  });

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  late ExpenseCategory _category;
  String? _paidByUid;
  final DateTime _selectedDate = RealTimeClock.now();
  bool _saving = false;
  bool _titleInitialized = false;
  String _lastAutoTitle = '';

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    final ctrl = context.read<FlatMateController>();
    final members = ctrl.flat?.members ?? const [];
    final currentUid = ctrl.user?.uid;
    if (members.isNotEmpty) {
      if (widget.initialPaidByUid != null &&
          members.any((m) => m.uid == widget.initialPaidByUid)) {
        _paidByUid = widget.initialPaidByUid;
      } else {
        _paidByUid = members.any((m) => m.uid == currentUid)
            ? currentUid
            : members.first.uid;
      }
    }
    if (widget.initialAmount != null && widget.initialAmount! > 0) {
      _amountCtrl.text = widget.initialAmount!.toStringAsFixed(0);
    } else if (_category == ExpenseCategory.rent &&
        (ctrl.flat?.baseRent ?? 0) > 0) {
      _amountCtrl.text = ctrl.flat!.baseRent.toStringAsFixed(0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_titleInitialized) {
      final s = context.read<SettingsController>().strings;
      final custom = widget.initialTitle?.trim();
      final defaultTitle = (custom != null && custom.isNotEmpty)
          ? custom
          : _category.label(s);
      _titleCtrl.text = defaultTitle;
      _lastAutoTitle = defaultTitle;
      _titleInitialized = true;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(FlatMateController ctrl, AppStrings s) async {
    if (!_formKey.currentState!.validate()) return;
    final members = ctrl.flat?.members ?? const [];
    if (members.isEmpty) return;

    final amount = AppFormatters.parseAmount(_amountCtrl.text);
    if (amount == null || amount <= 0) return;

    final payer = members.firstWhere(
      (m) => m.uid == _paidByUid,
      orElse: () => members.first,
    );

    setState(() => _saving = true);
    try {
      await ctrl.addExpense(
        title: _titleCtrl.text.trim().isEmpty
            ? _category.label(s)
            : _titleCtrl.text.trim(),
        category: _category,
        amount: amount,
        paidBy: payer,
        splitAmongUids: [payer.uid],
        note: _noteCtrl.text,
        date: _selectedDate,
      );
      if (mounted) Navigator.of(context).pop();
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
    final palette = context.palette;
    final members = ctrl.flat?.members ?? const [];

    return MinimalSheetContainer(
      title: s.addExpenseSheetTitle,
      subtitle: AppFormatters.date(_selectedDate, s.isBangla),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MinimalSectionHeader(title: s.categoryLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cat in ExpenseCategory.values)
                  MinimalPill(
                    label: cat.label(s),
                    leadingIcon: cat.icon,
                    selected: _category == cat,
                    onTap: () {
                      setState(() {
                        final nextTitle = cat.label(s);
                        if (_titleCtrl.text.trim().isEmpty ||
                            _titleCtrl.text.trim() == _lastAutoTitle) {
                          _titleCtrl.text = nextTitle;
                        }
                        _lastAutoTitle = nextTitle;
                        _category = cat;
                        if (cat == ExpenseCategory.rent &&
                            _amountCtrl.text.trim().isEmpty &&
                            (ctrl.flat?.baseRent ?? 0) > 0) {
                          _amountCtrl.text =
                              ctrl.flat!.baseRent.toStringAsFixed(0);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 18),
            MinimalSectionHeader(
              title: _category.isMealPool
                  ? s.bazaarAmountLabel
                  : s.amountBdtLabel,
            ),
            TextFormField(
              controller: _amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: Theme.of(context).textTheme.titleLarge,
              decoration: InputDecoration(
                hintText: s.amountBdtHint,
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 14, right: 8),
                  child: Text(
                    s.isBangla ? '৳' : 'BDT',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: palette.secondaryText,
                        ),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
              ),
              validator: (val) {
                final parsed = AppFormatters.parseAmount(val ?? '');
                if (parsed == null || parsed <= 0) return s.errInvalidAmount;
                return null;
              },
            ),
            const SizedBox(height: 16),
            MinimalSectionHeader(title: s.expenseTitleLabel),
            TextFormField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                hintText: _category.isFoodMoney
                    ? s.catFoodMoney
                    : (_category.isMealPool
                        ? s.bazaarTitleHint
                        : _category.label(s)),
              ),
              validator: (val) {
                if ((val ?? '').trim().isEmpty) return s.errRequiredTitle;
                return null;
              },
            ),
            const SizedBox(height: 16),
            MinimalSectionHeader(
              title: _category.isMealPool
                  ? s.whoBazaaredLabel
                  : s.whoPaidLabel,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in members)
                  MinimalPill(
                    label: m.name,
                    selected: _paidByUid == m.uid,
                    onTap: () => setState(() => _paidByUid = m.uid),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            MinimalSectionHeader(title: s.noteOptionalLabel),
            TextFormField(
              controller: _noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(hintText: s.noteOptionalHint),
            ),
            const SizedBox(height: 22),
            PrimaryInkButton(
              label: s.saveExpenseBtn,
              icon: IconlyLight.tick_square,
              isLoading: _saving,
              onPressed: () => _submit(ctrl, s),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 2. Expense Detail Sheet
// =============================================================================

class ExpenseDetailSheet extends StatelessWidget {
  final ExpenseModel expense;

  const ExpenseDetailSheet({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.watch<FlatMateController>();
    final palette = context.palette;

    return MinimalSheetContainer(
      title: s.expenseDetailSheetTitle,
      subtitle: AppFormatters.timestamp(expense.date, s.isBangla),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BentoCard(
            backgroundColor: palette.subtle,
            showBorder: false,
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.border),
                  ),
                  child: Icon(
                    expense.category.icon,
                    size: 20,
                    color: palette.primaryText,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        expense.category.label(s),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  AppFormatters.currency(expense.amount, s.isBangla),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _DetailKeyValueRow(
            label: s.expenseActorQuestion(expense.category.isMealPool),
            value: expense.paidByName,
          ),
          Divider(height: 20, color: palette.border),
          _DetailKeyValueRow(
            label: s.categoryLabel,
            value: expense.category.label(s),
          ),
          if (expense.note.trim().isNotEmpty) ...[
            Divider(height: 20, color: palette.border),
            _DetailKeyValueRow(
              label: s.noteOptionalLabel,
              value: expense.note,
            ),
          ],
          const SizedBox(height: 22),
          Row(
            children: [
              if (ctrl.isManager) ...[
                Expanded(
                  child: SecondaryHairlineButton(
                    label: s.deleteAction,
                    icon: IconlyLight.delete,
                    onPressed: () async {
                      await ctrl.deleteExpense(expense.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: PrimaryInkButton(
                  label: s.closeAction,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 3. Record Settlement Payment Sheet
// =============================================================================

class AddSettlementSheet extends StatefulWidget {
  final SuggestedTransfer? suggested;

  const AddSettlementSheet({super.key, this.suggested});

  @override
  State<AddSettlementSheet> createState() => _AddSettlementSheetState();
}

class _AddSettlementSheetState extends State<AddSettlementSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  String? _fromUid;
  String? _toUid;
  PaymentMethod _method = PaymentMethod.bkash;
  bool _saving = false;
  bool _noteInitialized = false;

  @override
  void initState() {
    super.initState();
    final ctrl = context.read<FlatMateController>();
    final members = ctrl.flat?.members ?? const [];
    if (widget.suggested != null) {
      _fromUid = widget.suggested!.from.uid;
      _toUid = widget.suggested!.to.uid;
      _amountCtrl.text = widget.suggested!.amount.toStringAsFixed(0);
    } else if (members.length >= 2) {
      final manager = members.firstWhere(
        (m) => m.isManager,
        orElse: () => ctrl.user != null
            ? members.firstWhere(
                (m) => m.uid == ctrl.user!.uid,
                orElse: () => members.first,
              )
            : members.first,
      );
      _fromUid = manager.uid;
      final transfers = ctrl.monthlySummary.suggestedTransfers;
      SuggestedTransfer? matching;
      for (final tr in transfers) {
        if (tr.from.uid == manager.uid) {
          matching = tr;
          break;
        }
      }
      if (matching != null) {
        _toUid = matching.to.uid;
        _amountCtrl.text = matching.amount.toStringAsFixed(0);
      } else {
        _toUid = members
            .firstWhere(
              (m) => m.uid != _fromUid,
              orElse: () => members.last,
            )
            .uid;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_noteInitialized) {
      final s = context.read<SettingsController>().strings;
      _noteCtrl.text = s.bazaarReimbursementDefaultNote;
      _noteInitialized = true;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(FlatMateController ctrl, AppStrings s) async {
    if (!_formKey.currentState!.validate()) return;
    final members = ctrl.flat?.members ?? const [];
    if (_fromUid == null || _toUid == null || _fromUid == _toUid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.errSelectDifferentMembers)),
      );
      return;
    }
    final amount = AppFormatters.parseAmount(_amountCtrl.text);
    if (amount == null || amount <= 0) return;

    final from = members.firstWhere((m) => m.uid == _fromUid);
    final to = members.firstWhere((m) => m.uid == _toUid);

    setState(() => _saving = true);
    try {
      await ctrl.addSettlement(
        from: from,
        to: to,
        amount: amount,
        method: _method,
        note: _noteCtrl.text,
        date: RealTimeClock.now(),
      );
      if (mounted) Navigator.of(context).pop();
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
    final palette = context.palette;
    final members = ctrl.flat?.members ?? const [];

    return MinimalSheetContainer(
      title: s.addSettlementSheetTitle,
      child: members.length < 2
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.errNeedTwoMembersSettlement,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                PrimaryInkButton(
                  label: s.closeAction,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BentoCard(
                    backgroundColor: palette.subtle,
                    showBorder: false,
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      s.settlementBazaarRuleNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(height: 16),
                  MinimalSectionHeader(title: s.payerMemberLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in members)
                  MinimalPill(
                    label: m.name,
                    selected: _fromUid == m.uid,
                    onTap: () => setState(() => _fromUid = m.uid),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            MinimalSectionHeader(title: s.receiverMemberLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in members)
                  MinimalPill(
                    label: m.name,
                    selected: _toUid == m.uid,
                    onTap: () => setState(() => _toUid = m.uid),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            MinimalSectionHeader(title: s.amountBdtLabel),
            TextFormField(
              controller: _amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: Theme.of(context).textTheme.titleLarge,
              decoration: InputDecoration(
                hintText: s.amountBdtHint,
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 14, right: 8),
                  child: Text(
                    s.isBangla ? '৳' : 'BDT',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: palette.secondaryText,
                        ),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
              ),
              validator: (val) {
                final parsed = AppFormatters.parseAmount(val ?? '');
                if (parsed == null || parsed <= 0) return s.errInvalidAmount;
                return null;
              },
            ),
            const SizedBox(height: 16),
            MinimalSectionHeader(title: s.paymentMethodLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final method in PaymentMethod.values)
                  MinimalPill(
                    label: method.label(s),
                    selected: _method == method,
                    onTap: () => setState(() => _method = method),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            MinimalSectionHeader(title: s.noteOptionalLabel),
            TextFormField(
              controller: _noteCtrl,
              decoration: InputDecoration(hintText: s.noteOptionalHint),
            ),
            const SizedBox(height: 22),
            PrimaryInkButton(
              label: s.saveSettlementBtn,
              icon: IconlyLight.swap,
              isLoading: _saving,
              onPressed: () => _submit(ctrl, s),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 3B. Out-of-Pocket Bazaar & Manager Reimbursement Sheet
// =============================================================================

class BazaarReimbursementSheet extends StatefulWidget {
  const BazaarReimbursementSheet({super.key});

  @override
  State<BazaarReimbursementSheet> createState() =>
      _BazaarReimbursementSheetState();
}

class _BazaarReimbursementSheetState extends State<BazaarReimbursementSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  String? _buyerUid;
  bool _reimburseNow = true;
  PaymentMethod _method = PaymentMethod.cash;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctrl = context.read<FlatMateController>();
      final members = ctrl.flat?.members ?? const [];
      if (ctrl.isManager) {
        FlatMember? nonManager;
        for (final m in members) {
          if (!m.isManager) {
            nonManager = m;
            break;
          }
        }
        setState(() {
          _buyerUid = (nonManager ?? (members.isNotEmpty ? members.first : null))?.uid;
        });
      } else {
        setState(() {
          _buyerUid = ctrl.user?.uid;
          _reimburseNow = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(FlatMateController ctrl, AppStrings s) async {
    if (!_formKey.currentState!.validate()) return;
    final amount = AppFormatters.parseAmount(_amountCtrl.text);
    if (amount == null || amount <= 0) return;

    final flat = ctrl.flat;
    if (flat == null) return;
    final targetUid = ctrl.isManager ? _buyerUid : ctrl.user?.uid;
    final buyer = targetUid != null ? flat.memberById(targetUid) : null;
    if (buyer == null) return;

    setState(() => _saving = true);
    try {
      await ctrl.addOutOfPocketBazaar(
        buyer: buyer,
        title: _titleCtrl.text,
        amount: amount,
        note: _noteCtrl.text,
        date: RealTimeClock.now(),
        reimburseNow: ctrl.isManager && _reimburseNow,
        method: _method,
      );
      if (mounted) Navigator.of(context).pop();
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
    final palette = context.palette;
    final isBangla = s.isBangla;
    final members = ctrl.flat?.members ?? const [];
    final nonManagers = members.where((m) => !m.isManager).toList();
    final isManager = ctrl.isManager;
    final availableFund = ctrl.monthlySummary.remainingFoodFund;

    return MinimalSheetContainer(
      title: isManager
          ? s.bazaarReimbursementSheetManagerTitle
          : s.bazaarReimbursementSheetMemberTitle,
      child: (isManager && nonManagers.isEmpty)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.errNoOtherMemberForBazaar,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                PrimaryInkButton(
                  label: s.closeAction,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        s.bazaarFundAvailableLabel,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        AppFormatters.currency(availableFund, isBangla),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                  Divider(height: 24, color: palette.border),
                  if (isManager) ...[
                    MinimalSectionHeader(title: s.whoShoppedOutOfPocketLabel),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final m in nonManagers)
                          MinimalPill(
                            label: m.name,
                            selected: _buyerUid == m.uid,
                            onTap: () => setState(() => _buyerUid = m.uid),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  MinimalSectionHeader(title: s.whatWasBoughtLabel),
                  TextFormField(
                    controller: _titleCtrl,
                    decoration: InputDecoration(hintText: s.whatWasBoughtHint),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? s.errRequiredTitle : null,
                  ),
                  const SizedBox(height: 16),
                  MinimalSectionHeader(title: s.amountBdtLabel),
                  TextFormField(
                    controller: _amountCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: Theme.of(context).textTheme.titleLarge,
                    decoration: InputDecoration(
                      hintText: s.amountBdtHint,
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 14, right: 8),
                        child: Text(
                          isBangla ? '৳' : 'BDT',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: palette.secondaryText,
                                  ),
                        ),
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 0,
                        minHeight: 0,
                      ),
                    ),
                    validator: (val) {
                      final parsed = AppFormatters.parseAmount(val ?? '');
                      if (parsed == null || parsed <= 0) {
                        return s.errInvalidAmount;
                      }
                      return null;
                    },
                  ),
                  if (isManager) ...[
                    const SizedBox(height: 16),
                    MinimalSectionHeader(title: s.reimbursementHandlingLabel),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        MinimalPill(
                          label: s.reimburseImmediatelyOption,
                          selected: _reimburseNow,
                          onTap: () => setState(() => _reimburseNow = true),
                        ),
                        MinimalPill(
                          label: s.keepPendingForLaterOption,
                          selected: !_reimburseNow,
                          onTap: () => setState(() => _reimburseNow = false),
                        ),
                      ],
                    ),
                    if (_reimburseNow) ...[
                      const SizedBox(height: 16),
                      MinimalSectionHeader(title: s.paymentMethodLabel),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final method in PaymentMethod.values)
                            MinimalPill(
                              label: method.label(s),
                              selected: _method == method,
                              onTap: () => setState(() => _method = method),
                            ),
                        ],
                      ),
                    ],
                  ],
                  const SizedBox(height: 16),
                  MinimalSectionHeader(title: s.noteOptionalLabel),
                  TextFormField(
                    controller: _noteCtrl,
                    decoration: InputDecoration(hintText: s.noteOptionalHint),
                  ),
                  const SizedBox(height: 22),
                  PrimaryInkButton(
                    label: !isManager
                        ? s.submitOwnBazaarClaimBtn
                        : (_reimburseNow
                              ? s.saveAndPayNowBtn
                              : s.savePendingBazaarBtn),
                    icon: IconlyLight.bag,
                    isLoading: _saving,
                    onPressed: () => _submit(ctrl, s),
                  ),
                ],
              ),
            ),
    );
  }
}

// =============================================================================
// 4. Individual Member Financial Breakdown Bottom Sheet
// =============================================================================

class MemberDetailSheet extends StatelessWidget {
  final MemberMonthlySummary summary;
  final double mealRate;

  const MemberDetailSheet({
    super.key,
    required this.summary,
    required this.mealRate,
  });

  static const List<ExpenseCategory> _coreMemberCategories = <ExpenseCategory>[
    ExpenseCategory.rent,
    ExpenseCategory.foodMoney,
    ExpenseCategory.gas,
    ExpenseCategory.electricity,
    ExpenseCategory.internet,
  ];

  static const List<ExpenseCategory> _extraMemberCategories = <ExpenseCategory>[
    ExpenseCategory.water,
    ExpenseCategory.maid,
    ExpenseCategory.service,
    ExpenseCategory.household,
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final palette = context.palette;
    final isBangla = s.isBangla;

    final categoriesToShow = <ExpenseCategory>[
      ..._coreMemberCategories,
      for (final cat in _extraMemberCategories)
        if (summary.paidForCategory(cat) > 0) cat,
    ];

    return MinimalSheetContainer(
      title: summary.member.name,
      subtitle: summary.member.isManager ? s.roleManager : s.roleMember,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.memberTotalSpendLabel,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            AppFormatters.currency(summary.totalUserSpend, isBangla),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontSize: 24,
                ),
          ),
          Divider(height: 28, color: palette.border),
          for (var i = 0; i < categoriesToShow.length; i++) ...[
            if (i > 0) Divider(height: 20, color: palette.border),
            _DetailKeyValueRow(
              label: categoriesToShow[i].label(s),
              value: AppFormatters.currency(
                summary.paidForCategory(categoriesToShow[i]),
                isBangla,
              ),
            ),
          ],
          const SizedBox(height: 22),
          PrimaryInkButton(
            label: s.closeAction,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4B. Category Member Payment Tracker Sheet (Who Paid / Who Didn't Pay)
// =============================================================================

class CategoryPaymentSheet extends StatelessWidget {
  final ExpenseCategory category;

  const CategoryPaymentSheet({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.watch<FlatMateController>();
    final palette = context.palette;
    final isBangla = s.isBangla;
    final flat = ctrl.flat;
    if (flat == null) return const SizedBox.shrink();

    final catExpenses = ctrl.monthExpenses
        .where((e) => e.category == category)
        .toList();
    final totalCategoryPaid = catExpenses.fold<double>(
      0,
      (sum, e) => sum + e.amount,
    );

    final paidByMember = <String, double>{
      for (final m in flat.members) m.uid: 0.0,
    };
    for (final exp in catExpenses) {
      paidByMember[exp.paidByUid] =
          (paidByMember[exp.paidByUid] ?? 0.0) + exp.amount;
    }

    final isRent = category == ExpenseCategory.rent && flat.baseRent > 0;
    final rentRemaining = isRent
        ? (flat.baseRent - totalCategoryPaid).clamp(0.0, double.infinity)
        : 0.0;
    final perMemberRent =
        isRent && flat.members.isNotEmpty ? flat.baseRent / flat.members.length : 0.0;

    return MinimalSheetContainer(
      title: category.label(s),
      subtitle: AppFormatters.monthYear(ctrl.selectedMonthKey, isBangla),
      trailing: MinimalPill(
        label: AppFormatters.currency(totalCategoryPaid, isBangla),
        selected: totalCategoryPaid > 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isRent) ...[
            BentoCard(
              backgroundColor: palette.subtle,
              showBorder: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${s.totalBaseRentLabel}: ${AppFormatters.currency(flat.baseRent, isBangla)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        rentRemaining > 0.5
                            ? '${s.rentRemainingLabel}: ${AppFormatters.currency(rentRemaining, isBangla)}'
                            : s.rentFullyPaidBadge,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],
          MinimalSectionHeader(
            title: category.isMealPool
                ? s.bazaarMemberStatusHeading
                : s.categoryMemberStatusHeading,
          ),
          BentoCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < flat.members.length; i++) ...[
                  if (i > 0) const IndentedHairlineDivider(indent: 58),
                  Builder(
                    builder: (context) {
                      final m = flat.members[i];
                      final paid = paidByMember[m.uid] ?? 0.0;
                      final hasPaid = paid > 0.5;
                      return InkWell(
                        onTap: ctrl.isManager
                            ? () {
                                Navigator.of(context).pop();
                                showMinimalSheet<void>(
                                  context: context,
                                  builder: (_) => AddExpenseSheet(
                                    initialCategory: category,
                                    initialPaidByUid: m.uid,
                                    initialAmount: isRent && !hasPaid
                                        ? perMemberRent
                                        : null,
                                  ),
                                );
                              }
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
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              MonochromeAvatar(name: m.name, size: 32),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  m.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              if (hasPaid) ...[
                                const SizedBox(width: 8),
                                Text(
                                  AppFormatters.currency(paid, isBangla),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(width: 8),
                              MinimalPill(
                                label: s.expenseStatusBadge(
                                  hasPaid,
                                  category.isMealPool,
                                ),
                                selected: hasPaid,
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
          if (catExpenses.isNotEmpty) ...[
            const SizedBox(height: 18),
            MinimalSectionHeader(title: s.categoryLedgerHeading),
            BentoCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < catExpenses.length; i++) ...[
                    if (i > 0) const IndentedHairlineDivider(indent: 16),
                    ListTile(
                      dense: true,
                      title: Text(
                        catExpenses[i].title,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        '${s.expenseActorPrefix(catExpenses[i].category.isMealPool)} ${catExpenses[i].paidByName} · ${AppFormatters.date(catExpenses[i].date, isBangla, includeYear: false)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      trailing: Text(
                        AppFormatters.currency(catExpenses[i].amount, isBangla),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        showMinimalSheet<void>(
                          context: context,
                          builder: (_) =>
                              ExpenseDetailSheet(expense: catExpenses[i]),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          if (ctrl.isManager)
            PrimaryInkButton(
              label: s.addInCategoryBtn(category.label(s)),
              icon: IconlyLight.plus,
              onPressed: () {
                Navigator.of(context).pop();
                showMinimalSheet<void>(
                  context: context,
                  builder: (_) => AddExpenseSheet(initialCategory: category),
                );
              },
            )
          else
            PrimaryInkButton(
              label: s.closeAction,
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}

// =============================================================================
// 5. Add Roommate & Edit Profile Sheets
// =============================================================================

class AddRoommateSheet extends StatefulWidget {
  const AddRoommateSheet({super.key});

  @override
  State<AddRoommateSheet> createState() => _AddRoommateSheetState();
}

class _AddRoommateSheetState extends State<AddRoommateSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.read<FlatMateController>();

    return MinimalSheetContainer(
      title: s.addMemberSheetTitle,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MinimalSectionHeader(title: s.fullNameLabel),
            TextFormField(
              controller: _nameCtrl,
              decoration: InputDecoration(hintText: s.fullNameHint),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? s.errRequiredName : null,
            ),
            const SizedBox(height: 16),
            MinimalSectionHeader(title: s.phoneOptionalLabel),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(hintText: s.phoneHint),
            ),
            const SizedBox(height: 22),
            PrimaryInkButton(
              label: s.addOfflineMemberBtn,
              icon: IconlyLight.add_user,
              isLoading: _saving,
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                setState(() => _saving = true);
                try {
                  await ctrl.addRoommate(
                    name: _nameCtrl.text,
                    phone: _phoneCtrl.text,
                  );
                  if (context.mounted) Navigator.of(context).pop();
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.errOperationFailed)),
                    );
                  }
                } finally {
                  if (mounted) setState(() => _saving = false);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({super.key});

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<FlatMateController>().user;
    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _phoneCtrl = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>().strings;
    final ctrl = context.read<FlatMateController>();

    return MinimalSheetContainer(
      title: s.editProfileTitle,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MinimalSectionHeader(title: s.fullNameLabel),
            TextFormField(
              controller: _nameCtrl,
              decoration: InputDecoration(hintText: s.fullNameHint),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? s.errRequiredName : null,
            ),
            const SizedBox(height: 16),
            MinimalSectionHeader(title: s.phoneLabel),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(hintText: s.phoneHint),
              validator: (v) {
                final normalized = AppFormatters.normalizePhone(v ?? '');
                if (normalized.length < 6) return s.errInvalidPhone;
                return null;
              },
            ),
            const SizedBox(height: 22),
            PrimaryInkButton(
              label: s.saveChangesBtn,
              icon: IconlyLight.tick_square,
              isLoading: _saving,
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                setState(() => _saving = true);
                try {
                  await ctrl.updateProfile(
                    name: _nameCtrl.text,
                    phone: _phoneCtrl.text,
                  );
                  if (context.mounted) Navigator.of(context).pop();
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.errOperationFailed)),
                    );
                  }
                } finally {
                  if (mounted) setState(() => _saving = false);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailKeyValueRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailKeyValueRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
      ],
    );
  }
}
