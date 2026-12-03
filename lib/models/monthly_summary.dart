import 'flat_models.dart';

class MemberMonthlySummary {
  final FlatMember member;
  final double mealCount;
  final double mealCost;
  final double billShare;
  final double totalPayable;
  final double rentPaid;
  final double foodMoneyPaid;
  final double otherBillsPaid;
  final double groceryPaid;
  final double paidExpenses;
  final Map<ExpenseCategory, double> paidByCategory;
  final double settlementsSent;
  final double settlementsReceived;
  final double netBalance;

  const MemberMonthlySummary({
    required this.member,
    required this.mealCount,
    required this.mealCost,
    required this.billShare,
    required this.totalPayable,
    this.rentPaid = 0.0,
    this.foodMoneyPaid = 0.0,
    this.otherBillsPaid = 0.0,
    this.groceryPaid = 0.0,
    required this.paidExpenses,
    this.paidByCategory = const {},
    required this.settlementsSent,
    required this.settlementsReceived,
    required this.netBalance,
  });

  double get totalUserSpend => rentPaid + foodMoneyPaid + otherBillsPaid;
  double paidForCategory(ExpenseCategory cat) {
    if (paidByCategory.containsKey(cat)) return paidByCategory[cat]!;
    if (cat == ExpenseCategory.rent) return rentPaid;
    if (cat == ExpenseCategory.foodMoney) return foodMoneyPaid;
    if (cat == ExpenseCategory.grocery) return groceryPaid;
    return 0.0;
  }

  double get netSettlementAdjustment => settlementsSent - settlementsReceived;

  bool get getsBack => netBalance > 0.5;
  bool get owes => netBalance < -0.5;
  bool get isSettled => !getsBack && !owes;
}

class SuggestedTransfer {
  final FlatMember from;
  final FlatMember to;
  final double amount;

  const SuggestedTransfer({
    required this.from,
    required this.to,
    required this.amount,
  });
}

class BazaarReimbursementItem {
  final FlatMember buyer;
  final FlatMember manager;
  final double bazaarSpent;
  final double reimbursedAmount;
  final double pendingAmount;
  final List<ExpenseModel> bazaarExpenses;

  const BazaarReimbursementItem({
    required this.buyer,
    required this.manager,
    required this.bazaarSpent,
    required this.reimbursedAmount,
    required this.pendingAmount,
    this.bazaarExpenses = const [],
  });

  bool get isSettled => pendingAmount <= 0.5;
}

/// Complete monthly flat financial summary:
/// - Total grocery cost
/// - Total monthly meals
/// - Calculated meal rate
/// - Individual monthly meal cost
/// - Rent & utility shares
/// - Member contributions, settlements, and outstanding balances
/// - Minimum-transfer debt settlement plan
class MonthlySummary {
  final String monthKey;
  final double totalFoodMoneyPaid;
  final double totalGroceryCost;
  final double totalRentAndBills;
  final double totalMonthlyMeals;
  final double mealRate;
  final Map<ExpenseCategory, double> categoryTotals;
  final Map<String, double> foodMoneyPaidByMember;
  final List<MemberMonthlySummary> memberSummaries;
  final List<SuggestedTransfer> suggestedTransfers;
  final List<BazaarReimbursementItem> bazaarReimbursements;

  const MonthlySummary({
    required this.monthKey,
    this.totalFoodMoneyPaid = 0.0,
    required this.totalGroceryCost,
    required this.totalRentAndBills,
    required this.totalMonthlyMeals,
    required this.mealRate,
    required this.categoryTotals,
    this.foodMoneyPaidByMember = const {},
    required this.memberSummaries,
    required this.suggestedTransfers,
    this.bazaarReimbursements = const [],
  });

  double get totalMonthlySpend => totalGroceryCost + totalRentAndBills;
  double get remainingFoodFund => totalFoodMoneyPaid - totalGroceryCost;
  double get totalPendingBazaarReimbursement => bazaarReimbursements.fold<double>(
        0.0,
        (sum, item) => sum + item.pendingAmount,
      );

  MemberMonthlySummary? forMember(String uid) {
    for (final m in memberSummaries) {
      if (m.member.uid == uid) return m;
    }
    return null;
  }

  factory MonthlySummary.calculate({
    required String monthKey,
    required List<FlatMember> members,
    required List<ExpenseModel> expenses,
    required List<MealEntryModel> meals,
    required List<SettlementModel> settlements,
  }) {
    final categoryTotals = <ExpenseCategory, double>{};

    var totalFoodMoney = 0.0;
    var totalGrocery = 0.0;
    var totalBills = 0.0;

    final paidByMember = <String, double>{for (final m in members) m.uid: 0.0};
    final rentPaidByMember = <String, double>{
      for (final m in members) m.uid: 0.0,
    };
    final foodMoneyByMember = <String, double>{
      for (final m in members) m.uid: 0.0,
    };
    final otherBillsPaidByMember = <String, double>{
      for (final m in members) m.uid: 0.0,
    };
    final groceryPaidByMember = <String, double>{
      for (final m in members) m.uid: 0.0,
    };
    final categoryPaidByMember = <String, Map<ExpenseCategory, double>>{
      for (final m in members) m.uid: <ExpenseCategory, double>{},
    };
    final billShareByMember = <String, double>{
      for (final m in members) m.uid: 0.0,
    };
    final groceryShareByMember = <String, double>{
      for (final m in members) m.uid: 0.0,
    };

    final mealSharePendingMeals = meals.where((e) => e.monthKey == monthKey);
    var totalMeals = 0.0;
    final mealsByMember = <String, double>{for (final m in members) m.uid: 0.0};
    for (final entry in mealSharePendingMeals) {
      if (mealsByMember.containsKey(entry.memberUid)) {
        mealsByMember[entry.memberUid] =
            (mealsByMember[entry.memberUid] ?? 0.0) + entry.totalMeals;
        totalMeals += entry.totalMeals;
      }
    }

    String? managerUid;
    for (final m in members) {
      if (m.isManager) {
        managerUid = m.uid;
        break;
      }
    }
    managerUid ??= members.isNotEmpty ? members.first.uid : null;

    for (final exp in expenses) {
      if (exp.monthKey != monthKey) continue;
      categoryTotals[exp.category] =
          (categoryTotals[exp.category] ?? 0.0) + exp.amount;

      final payerTracked = paidByMember.containsKey(exp.paidByUid);
      if (payerTracked) {
        final catMap = categoryPaidByMember[exp.paidByUid]!;
        catMap[exp.category] = (catMap[exp.category] ?? 0.0) + exp.amount;
      }
      if (exp.category.isFoodMoney) {
        totalFoodMoney += exp.amount;
        if (payerTracked) {
          foodMoneyByMember[exp.paidByUid] =
              (foodMoneyByMember[exp.paidByUid] ?? 0.0) + exp.amount;
        }
        continue;
      }

      if (payerTracked) {
        paidByMember[exp.paidByUid] =
            (paidByMember[exp.paidByUid] ?? 0.0) + exp.amount;
        if (exp.category.isMealPool) {
          groceryPaidByMember[exp.paidByUid] =
              (groceryPaidByMember[exp.paidByUid] ?? 0.0) + exp.amount;
        }
      }

      if (exp.category.isMealPool) {
        totalGrocery += exp.amount;
        if (payerTracked) {
          // If a non-manager member pays for bazaar from their own pocket,
          // the manager (holding pooled food funds) owes them reimbursement.
          final shareTargetUid =
              (managerUid != null && exp.paidByUid != managerUid)
                  ? managerUid
                  : exp.paidByUid;
          groceryShareByMember[shareTargetUid] =
              (groceryShareByMember[shareTargetUid] ?? 0.0) + exp.amount;
        }
      } else {
        totalBills += exp.amount;
        if (payerTracked) {
          billShareByMember[exp.paidByUid] =
              (billShareByMember[exp.paidByUid] ?? 0.0) + exp.amount;
          if (exp.category == ExpenseCategory.rent) {
            rentPaidByMember[exp.paidByUid] =
                (rentPaidByMember[exp.paidByUid] ?? 0.0) + exp.amount;
          } else {
            otherBillsPaidByMember[exp.paidByUid] =
                (otherBillsPaidByMember[exp.paidByUid] ?? 0.0) + exp.amount;
          }
        }
      }
    }

    final mealRate = totalMeals > 0 ? (totalGrocery / totalMeals) : 0.0;

    final sentByMember = <String, double>{for (final m in members) m.uid: 0.0};
    final receivedByMember = <String, double>{
      for (final m in members) m.uid: 0.0,
    };

    for (final s in settlements) {
      if (s.monthKey != monthKey) continue;
      if (sentByMember.containsKey(s.fromUid)) {
        sentByMember[s.fromUid] = (sentByMember[s.fromUid] ?? 0.0) + s.amount;
      }
      if (receivedByMember.containsKey(s.toUid)) {
        receivedByMember[s.toUid] =
            (receivedByMember[s.toUid] ?? 0.0) + s.amount;
      }
    }

    final summaries = <MemberMonthlySummary>[];
    for (final member in members) {
      final mCount = mealsByMember[member.uid] ?? 0.0;
      final mCost = totalMeals > 0
          ? (mCount * mealRate)
          : (groceryShareByMember[member.uid] ?? 0.0);
      final bShare = billShareByMember[member.uid] ?? 0.0;
      final payable = mCost + bShare;
      final paidExp = paidByMember[member.uid] ?? 0.0;
      final sent = sentByMember[member.uid] ?? 0.0;
      final received = receivedByMember[member.uid] ?? 0.0;
      final net = (paidExp + sent - received) - payable;

      summaries.add(
        MemberMonthlySummary(
          member: member,
          mealCount: mCount,
          mealCost: mCost,
          billShare: bShare,
          totalPayable: payable,
          rentPaid: rentPaidByMember[member.uid] ?? 0.0,
          foodMoneyPaid: foodMoneyByMember[member.uid] ?? 0.0,
          otherBillsPaid: otherBillsPaidByMember[member.uid] ?? 0.0,
          groceryPaid: groceryPaidByMember[member.uid] ?? 0.0,
          paidExpenses: paidExp,
          paidByCategory: Map<ExpenseCategory, double>.unmodifiable(
            categoryPaidByMember[member.uid] ?? const {},
          ),
          settlementsSent: sent,
          settlementsReceived: received,
          netBalance: net,
        ),
      );
    }

    final transfers = _computeSuggestedTransfers(summaries);

    final reimbursements = <BazaarReimbursementItem>[];
    if (managerUid != null) {
      FlatMember? managerMember;
      for (final m in members) {
        if (m.uid == managerUid) {
          managerMember = m;
          break;
        }
      }
      if (managerMember != null) {
        for (final m in members) {
          if (m.uid == managerMember.uid) continue;
          final spent = groceryPaidByMember[m.uid] ?? 0.0;
          if (spent <= 0.5) continue;
          var reimbursed = 0.0;
          for (final s in settlements) {
            if (s.monthKey != monthKey) continue;
            if (s.fromUid == managerMember.uid && s.toUid == m.uid) {
              reimbursed += s.amount;
            }
          }
          final rawPending = spent - reimbursed;
          final pending =
              rawPending > 0.5 ? ((rawPending * 10).round() / 10) : 0.0;
          final buyerBazaarExpenses = expenses
              .where(
                (e) =>
                    e.monthKey == monthKey &&
                    e.category.isMealPool &&
                    e.paidByUid == m.uid,
              )
              .toList();
          reimbursements.add(
            BazaarReimbursementItem(
              buyer: m,
              manager: managerMember,
              bazaarSpent: spent,
              reimbursedAmount: reimbursed,
              pendingAmount: pending,
              bazaarExpenses: buyerBazaarExpenses,
            ),
          );
        }
        reimbursements.sort((a, b) {
          if (a.isSettled != b.isSettled) {
            return a.isSettled ? 1 : -1;
          }
          return b.pendingAmount.compareTo(a.pendingAmount);
        });
      }
    }

    return MonthlySummary(
      monthKey: monthKey,
      totalFoodMoneyPaid: totalFoodMoney,
      totalGroceryCost: totalGrocery,
      totalRentAndBills: totalBills,
      totalMonthlyMeals: totalMeals,
      mealRate: mealRate,
      categoryTotals: categoryTotals,
      foodMoneyPaidByMember: foodMoneyByMember,
      memberSummaries: summaries,
      suggestedTransfers: transfers,
      bazaarReimbursements: reimbursements,
    );
  }

  static List<SuggestedTransfer> _computeSuggestedTransfers(
    List<MemberMonthlySummary> summaries,
  ) {
    final debtors = <_BalanceNode>[];
    final creditors = <_BalanceNode>[];

    for (final s in summaries) {
      if (s.netBalance < -0.5) {
        debtors.add(_BalanceNode(s.member, s.netBalance.abs()));
      } else if (s.netBalance > 0.5) {
        creditors.add(_BalanceNode(s.member, s.netBalance));
      }
    }

    debtors.sort((a, b) => b.remaining.compareTo(a.remaining));
    creditors.sort((a, b) => b.remaining.compareTo(a.remaining));

    final result = <SuggestedTransfer>[];
    var i = 0;
    var j = 0;

    while (i < debtors.length && j < creditors.length) {
      final d = debtors[i];
      final c = creditors[j];
      final transferAmt =
          d.remaining < c.remaining ? d.remaining : c.remaining;

      if (transferAmt >= 1.0) {
        result.add(
          SuggestedTransfer(
            from: d.member,
            to: c.member,
            amount: (transferAmt * 10).round() / 10,
          ),
        );
      }

      d.remaining -= transferAmt;
      c.remaining -= transferAmt;

      if (d.remaining < 0.5) i++;
      if (c.remaining < 0.5) j++;
    }

    return result;
  }
}

class _BalanceNode {
  final FlatMember member;
  double remaining;

  _BalanceNode(this.member, this.remaining);
}
