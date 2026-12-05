import 'flat_models.dart';

class MemberMonthlySummary {
  final FlatMember member;
  final double rentPaid;
  final double foodMoneyPaid;
  final double otherBillsPaid;
  final double groceryPaid;
  final double paidExpenses;
  final Map<ExpenseCategory, double> paidByCategory;

  const MemberMonthlySummary({
    required this.member,
    this.rentPaid = 0.0,
    this.foodMoneyPaid = 0.0,
    this.otherBillsPaid = 0.0,
    this.groceryPaid = 0.0,
    required this.paidExpenses,
    this.paidByCategory = const {},
  });

  double get totalUserSpend => rentPaid + foodMoneyPaid + otherBillsPaid;

  double paidForCategory(ExpenseCategory cat) {
    if (paidByCategory.containsKey(cat)) return paidByCategory[cat]!;
    if (cat == ExpenseCategory.rent) return rentPaid;
    if (cat == ExpenseCategory.foodMoney) return foodMoneyPaid;
    if (cat == ExpenseCategory.grocery) return groceryPaid;
    return 0.0;
  }
}

/// Monthly flat financial summary:
/// - Food fund deposits vs. bazaar/grocery purchases
/// - Rent & utility totals
/// - Individual member category contributions
class MonthlySummary {
  final String monthKey;
  final double totalFoodMoneyPaid;
  final double totalGroceryCost;
  final double totalRentAndBills;
  final Map<ExpenseCategory, double> categoryTotals;
  final Map<String, double> foodMoneyPaidByMember;
  final List<MemberMonthlySummary> memberSummaries;

  const MonthlySummary({
    required this.monthKey,
    this.totalFoodMoneyPaid = 0.0,
    required this.totalGroceryCost,
    required this.totalRentAndBills,
    required this.categoryTotals,
    this.foodMoneyPaidByMember = const {},
    required this.memberSummaries,
  });

  double get totalMonthlySpend => totalGroceryCost + totalRentAndBills;
  double get remainingFoodFund => totalFoodMoneyPaid - totalGroceryCost;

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
      } else {
        totalBills += exp.amount;
        if (payerTracked) {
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

    final summaries = <MemberMonthlySummary>[];
    for (final member in members) {
      summaries.add(
        MemberMonthlySummary(
          member: member,
          rentPaid: rentPaidByMember[member.uid] ?? 0.0,
          foodMoneyPaid: foodMoneyByMember[member.uid] ?? 0.0,
          otherBillsPaid: otherBillsPaidByMember[member.uid] ?? 0.0,
          groceryPaid: groceryPaidByMember[member.uid] ?? 0.0,
          paidExpenses: paidByMember[member.uid] ?? 0.0,
          paidByCategory: Map<ExpenseCategory, double>.unmodifiable(
            categoryPaidByMember[member.uid] ?? const {},
          ),
        ),
      );
    }

    return MonthlySummary(
      monthKey: monthKey,
      totalFoodMoneyPaid: totalFoodMoney,
      totalGroceryCost: totalGrocery,
      totalRentAndBills: totalBills,
      categoryTotals: categoryTotals,
      foodMoneyPaidByMember: foodMoneyByMember,
      memberSummaries: summaries,
    );
  }
}
