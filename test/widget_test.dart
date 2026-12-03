import 'package:flatmate/controllers/flatmate_controller.dart';
import 'package:flatmate/controllers/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flatmate/core/l10n/app_strings.dart';
import 'package:flatmate/core/l10n/formatters.dart';
import 'package:flatmate/core/theme/app_colors.dart';
import 'package:flatmate/core/widgets/minimal_app_bar.dart';
import 'package:flatmate/core/widgets/minimal_components.dart';
import 'package:flatmate/core/widgets/minimal_pill.dart';
import 'package:flatmate/models/flat_models.dart';
import 'package:flatmate/models/monthly_summary.dart';
import 'package:flatmate/screens/sheets/flatmate_sheets.dart';
import 'package:flatmate/screens/widgets/category_totals_card.dart';
import 'package:flatmate/screens/widgets/food_fund_tracker_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  group('Design System Palette & MinimalPill', () {
    test('Light and Dark palettes strictly match hex specification', () {
      expect(FlatMatePalette.light.scaffold, const Color(0xFFFAFAFA));
      expect(FlatMatePalette.light.card, const Color(0xFFFFFFFF));
      expect(FlatMatePalette.light.subtle, const Color(0xFFF3F4F6));
      expect(FlatMatePalette.light.border, const Color(0xFFE5E7EB));
      expect(FlatMatePalette.light.primaryText, const Color(0xFF111827));
      expect(FlatMatePalette.light.secondaryText, const Color(0xFF6B7280));

      expect(FlatMatePalette.dark.scaffold, const Color(0xFF0F1115));
      expect(FlatMatePalette.dark.card, const Color(0xFF171A21));
      expect(FlatMatePalette.dark.subtle, const Color(0xFF212630));
      expect(FlatMatePalette.dark.border, const Color(0xFF282E3A));
      expect(FlatMatePalette.dark.primaryText, const Color(0xFFF9FAFB));
      expect(FlatMatePalette.dark.secondaryText, const Color(0xFF9CA3AF));
    });

    testWidgets('MinimalPill renders active and inactive states cleanly',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [FlatMatePalette.light]),
          home: Scaffold(
            body: MinimalPill(
              label: 'হোম',
              selected: true,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('হোম'), findsOneWidget);
      await tester.tap(find.text('হোম'));
      expect(tapped, isTrue);
    });

    testWidgets('MinimalEmptyState renders centered without BentoCard background',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [FlatMatePalette.light]),
          home: const Scaffold(
            body: MinimalEmptyState(
              icon: Icons.inbox_outlined,
              title: 'Empty Title',
              subtitle: 'Empty Subtitle',
            ),
          ),
        ),
      );

      expect(find.text('Empty Title'), findsOneWidget);
      expect(find.text('Empty Subtitle'), findsOneWidget);
      expect(find.byType(BentoCard), findsNothing);
      expect(find.byType(Center), findsWidgets);
    });
  });

  group('Bangla & English Localization & Formatters', () {
    test('Bangla mode uses Bengali digits and BDT symbol without English mix',
        () {
      expect(AppFormatters.currency(24500, true), '৳ ২৪,৫০০');
      expect(AppFormatters.currency(24500, false), 'BDT 24,500');
      expect(AppFormatters.meals(12.5, true), '১২.৫ মিল');
      expect(AppFormatters.meals(12.5, false), '12.5 meals');
      expect(AppFormatters.monthYear('2026-12', true), 'ডিসেম্বর ২০২৬');
      expect(AppFormatters.monthYear('2026-12', false), 'December 2026');
      expect(AppFormatters.parseAmount('২৪,৫০০'), 24500.0);
      expect(AppFormatters.normalizePhone('০১৭১১-২২৩৩৪৪'), '01711223344');
      expect(AppFormatters.normalizePhone('+880 1711-223344'), '01711223344');
      final sampleDt = DateTime(2026, 4, 15);
      expect(AppFormatters.currentMonthKey(sampleDt), '2026-04');
      expect(AppFormatters.date(sampleDt, true), '১৫ এপ্রিল ২০২৬');
      expect(AppFormatters.date(sampleDt, false), '15 Apr 2026');
      expect(AppFormatters.daysSince(DateTime(2026, 12, 1), DateTime(2026, 12, 3)), 2);
      expect(AppFormatters.daysAgoLabel(0, true), 'আজ আনা হয়েছে');
      expect(AppFormatters.daysAgoLabel(3, true), '৩ দিন হয়েছে');
      expect(AppFormatters.daysAgoLabel(1, false), '1 day ago');
      expect(
        AppFormatters.recentMonthKeys(count: 5, anchor: DateTime(2026, 12, 3)),
        ['2026-12', '2026-11', '2026-10', '2026-09', '2026-08'],
      );
    });

    test('AppStrings strictly uses Bangla language only', () {
      expect(AppLanguage.values, [AppLanguage.bn]);
      const bn = AppStrings(AppLanguage.bn);

      expect(bn.isBangla, isTrue);
      expect(bn.navHome, 'হোম');
      expect(bn.navAccounts, 'হিসাব');
      expect(bn.navMeals, 'খাবার');
      expect(bn.navSettings, 'সেটিংস');
      expect(bn.phoneLabel, 'মোবাইল নম্বর');
      expect(bn.errPhoneAlreadyRegistered.isNotEmpty, isTrue);
      expect(bn.errWrongPassword.isNotEmpty, isTrue);
      expect(bn.manageManagersSection, 'ম্যানেজার পরিচালনা');
      expect(bn.viewOnlyNotice.isNotEmpty, isTrue);
      expect(bn.mealsSubPayments, 'খাবারের টাকা');
      expect(
        bn.foodPaymentsByMemberHeading,
        'খাবারের জন্য কে কত টাকা দিয়েছেন',
      );

      final defaultUser = AppUser.fromMap('01700000000', {
        'name': 'Tanvir',
        'phone': '01700000000',
      });
      expect(defaultUser.isManager, isFalse);

      final managerUser = AppUser.fromMap('01711111111', {
        'name': 'Rafi',
        'phone': '01711111111',
        'isManager': true,
      });
      expect(managerUser.isManager, isTrue);

      final stringManagerUser = AppUser.fromMap('01722222222', {
        'name': 'Nabil',
        'phone': '01722222222',
        'isManager': 'true',
      });
      expect(stringManagerUser.isManager, isTrue);
    });
  });

  group('Monthly Meal Rate & Settlement Engine', () {
    test('Calculates exact meal rate, member shares, and settlements', () {
      final now = DateTime(2026, 12, 3);
      final members = [
        FlatMember(uid: 'u1', name: 'Tanvir', isManager: true, joinedAt: now),
        FlatMember(uid: 'u2', name: 'Rafi', joinedAt: now),
      ];

      final expenses = [
        ExpenseModel(
          id: 'e1',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'Rent',
          category: ExpenseCategory.rent,
          amount: 20000,
          paidByUid: 'u1',
          paidByName: 'Tanvir',
          splitAmongUids: const ['u1', 'u2'],
          date: now,
          createdAt: now,
        ),
        ExpenseModel(
          id: 'e2',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'Groceries',
          category: ExpenseCategory.grocery,
          amount: 3000,
          paidByUid: 'u2',
          paidByName: 'Rafi',
          splitAmongUids: const ['u1', 'u2'],
          date: now,
          createdAt: now,
        ),
      ];

      final meals = [
        MealEntryModel(
          id: 'm1',
          flatId: 'f1',
          monthKey: '2026-12',
          dateKey: '2026-12-03',
          date: now,
          memberUid: 'u1',
          memberName: 'Tanvir',
          breakfast: 1,
          lunch: 9,
          dinner: 10,
          updatedByUid: 'u1',
          updatedAt: now,
        ),
        MealEntryModel(
          id: 'm2',
          flatId: 'f1',
          monthKey: '2026-12',
          dateKey: '2026-12-03',
          date: now,
          memberUid: 'u2',
          memberName: 'Rafi',
          breakfast: 0,
          lunch: 5,
          dinner: 5,
          updatedByUid: 'u1',
          updatedAt: now,
        ),
      ];

      final summary = MonthlySummary.calculate(
        monthKey: '2026-12',
        members: members,
        expenses: expenses,
        meals: meals,
        settlements: const [],
      );

      expect(summary.totalGroceryCost, 3000);
      expect(summary.totalMonthlyMeals, 30);
      expect(summary.mealRate, 100);

      final u1 = summary.forMember('u1')!;
      expect(u1.mealCost, 2000);
      expect(u1.billShare, 20000);
      expect(u1.groceryPaid, 0);
      expect(u1.netBalance, -2000);

      final u2 = summary.forMember('u2')!;
      expect(u2.mealCost, 1000);
      expect(u2.billShare, 0);
      expect(u2.groceryPaid, 3000);
      expect(u2.netBalance, 2000);

      expect(summary.suggestedTransfers.length, 1);
      expect(summary.suggestedTransfers.first.from.uid, 'u1');
      expect(summary.suggestedTransfers.first.to.uid, 'u2');
      expect(summary.suggestedTransfers.first.amount, 2000);
    });

    test('Does not split personal bill payments into artificial flatmate debt',
        () {
      final now = DateTime(2026, 12, 3);
      final members = [
        FlatMember(uid: 'u1', name: 'Tanvir', isManager: true, joinedAt: now),
        FlatMember(uid: 'u2', name: 'Rafi', joinedAt: now),
      ];

      final expenses = [
        ExpenseModel(
          id: 'e1',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'Gas Bill',
          category: ExpenseCategory.gas,
          amount: 780,
          paidByUid: 'u1',
          paidByName: 'Tanvir',
          splitAmongUids: const ['u1', 'u2'],
          date: now,
          createdAt: now,
        ),
        ExpenseModel(
          id: 'e2',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'Food Money',
          category: ExpenseCategory.foodMoney,
          amount: 3000,
          paidByUid: 'u2',
          paidByName: 'Rafi',
          splitAmongUids: const ['u1', 'u2'],
          date: now,
          createdAt: now,
        ),
      ];

      final summary = MonthlySummary.calculate(
        monthKey: '2026-12',
        members: members,
        expenses: expenses,
        meals: const [],
        settlements: const [],
      );

      expect(summary.totalFoodMoneyPaid, 3000);
      expect(summary.totalMonthlyMeals, 0);
      expect(summary.forMember('u1')!.billShare, 780);
      expect(summary.forMember('u1')!.netBalance, 0);
      expect(summary.forMember('u2')!.netBalance, 0);
      expect(summary.suggestedTransfers, isEmpty);

      final log = FoodLogModel(
        id: '2026-12-03_u1',
        flatId: 'f1',
        monthKey: '2026-12',
        dateKey: '2026-12-03',
        date: now,
        memberUid: 'u1',
        memberName: 'Tanvir',
        breakfastText: 'Ruti and egg',
        updatedByUid: 'u1',
        updatedAt: now,
      );
      expect(log.hasAnyEntry, isTrue);
      expect(log.toMap()['breakfastText'], 'Ruti and egg');
    });

    test('FlatNotificationModel formats meal and food log bodies in Bangla', () {
      const s = AppStrings(AppLanguage.bn);
      final now = DateTime(2026, 12, 3, 20, 0);

      final foodLogNotif = FlatNotificationModel(
        id: 'n1',
        flatId: 'f1',
        type: NotificationType.meal,
        actorUid: 'u1',
        actorName: 'তানভীর',
        readByUids: const ['u1'],
        createdAt: now,
      );
      expect(foodLogNotif.isUnreadFor('u1'), isFalse);
      expect(foodLogNotif.isUnreadFor('u2'), isTrue);
      expect(
        foodLogNotif.body(s),
        'তানভীর দৈনিক খাবারের তথ্য সংরক্ষণ করেছেন',
      );

      final mealNotif = FlatNotificationModel(
        id: 'n2',
        flatId: 'f1',
        type: NotificationType.meal,
        actorUid: 'u1',
        actorName: 'তানভীর',
        mealCount: 4,
        readByUids: const ['u1'],
        createdAt: now,
      );
      expect(mealNotif.body(s), 'তানভীর মোট ৪ মিল সংরক্ষণ করেছেন');
    });

    testWidgets('MinimalAppBar hides notification count numbers', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [FlatMatePalette.light]),
          home: Scaffold(
            appBar: MinimalAppBar(
              title: 'হোম',
              unreadCount: 12,
              isBangla: true,
              onNotificationsTap: () {},
            ),
          ),
        ),
      );

      expect(find.text('হোম'), findsOneWidget);
      expect(find.text('১২'), findsNothing);
      expect(find.text('12'), findsNothing);
    });

    test('Retention helpers enforce 7-day notifications and 5-month data', () {
      final anchor = DateTime(2026, 12, 3, 20, 0);
      expect(
        AppFormatters.isNotificationWithinDays(
          DateTime(2026, 11, 26, 20, 0),
          days: 7,
          anchor: anchor,
        ),
        isTrue,
      );
      expect(
        AppFormatters.isNotificationWithinDays(
          DateTime(2026, 11, 26, 19, 59),
          days: 7,
          anchor: anchor,
        ),
        isFalse,
      );

      expect(
        AppFormatters.isMonthRetained('2026-08', count: 5, anchor: anchor),
        isTrue,
      );
      expect(
        AppFormatters.isMonthExpired('2026-08', count: 5, anchor: anchor),
        isFalse,
      );
      expect(
        AppFormatters.isMonthRetained('2026-07', count: 5, anchor: anchor),
        isFalse,
      );
      expect(
        AppFormatters.isMonthExpired('2026-07', count: 5, anchor: anchor),
        isTrue,
      );

      final yearBoundary = DateTime(2027, 2, 10);
      expect(
        AppFormatters.isMonthRetained('2026-10', count: 5, anchor: yearBoundary),
        isTrue,
      );
      expect(
        AppFormatters.isMonthExpired('2026-09', count: 5, anchor: yearBoundary),
        isTrue,
      );
    });

    test('Tracks Food Money Paid separately from Bazaar/Grocery purchases', () {
      const s = AppStrings(AppLanguage.bn);
      final now = DateTime(2026, 12, 3);
      final members = [
        FlatMember(uid: 'u1', name: 'Tanvir', isManager: true, joinedAt: now),
        FlatMember(uid: 'u2', name: 'Rafi', joinedAt: now),
      ];

      expect(ExpenseCategory.foodMoney.label(s), 'খাবারের টাকা পরিশোধ');
      expect(ExpenseCategory.grocery.label(s), 'কাঁচাবাজার / বাজার');

      final expenses = [
        ExpenseModel(
          id: 'fm1',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'খাবারের টাকা পরিশোধ',
          category: ExpenseCategory.foodMoney,
          amount: 3000,
          paidByUid: 'u1',
          paidByName: 'Tanvir',
          splitAmongUids: const ['u1'],
          date: now,
          createdAt: now,
        ),
        ExpenseModel(
          id: 'fm2',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'খাবারের টাকা পরিশোধ',
          category: ExpenseCategory.foodMoney,
          amount: 3000,
          paidByUid: 'u2',
          paidByName: 'Rafi',
          splitAmongUids: const ['u2'],
          date: now,
          createdAt: now,
        ),
        ExpenseModel(
          id: 'bz1',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'মাছ ও সবজি বাজার',
          category: ExpenseCategory.grocery,
          amount: 2200,
          paidByUid: 'u1',
          paidByName: 'Tanvir',
          splitAmongUids: const ['u1'],
          date: now,
          createdAt: now,
        ),
      ];

      final summary = MonthlySummary.calculate(
        monthKey: '2026-12',
        members: members,
        expenses: expenses,
        meals: const [],
        settlements: const [],
      );

      expect(summary.totalFoodMoneyPaid, 6000);
      expect(summary.totalGroceryCost, 2200);
      expect(summary.remainingFoodFund, 3800);
      expect(summary.totalRentAndBills, 0);
      expect(summary.foodMoneyPaidByMember['u1'], 3000);
      expect(summary.foodMoneyPaidByMember['u2'], 3000);
      expect(summary.forMember('u1')!.foodMoneyPaid, 3000);
      expect(summary.forMember('u1')!.groceryPaid, 2200);
      expect(summary.forMember('u2')!.foodMoneyPaid, 3000);
      expect(summary.forMember('u2')!.groceryPaid, 0);
      expect(summary.forMember('u1')!.netBalance, 0);
      expect(summary.forMember('u2')!.netBalance, 0);
    });

    testWidgets('FoodFundTrackerCard renders collected, spent, remaining and member payments', (
      tester,
    ) async {
      const s = AppStrings(AppLanguage.bn);
      final now = DateTime(2026, 12, 3);
      final members = [
        FlatMember(uid: 'u1', name: 'তানভীর', isManager: true, joinedAt: now),
        FlatMember(uid: 'u2', name: 'রাফি', joinedAt: now),
      ];
      final flat = FlatModel(
        id: 'f1',
        name: 'Flat',
        address: 'Dhaka',
        inviteCode: 'FM1234',
        baseRent: 20000,
        createdBy: 'u1',
        memberIds: const ['u1', 'u2'],
        members: members,
        createdAt: now,
      );
      final summary = MonthlySummary.calculate(
        monthKey: '2026-12',
        members: members,
        expenses: [
          ExpenseModel(
            id: 'fm1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'খাবারের টাকা পরিশোধ',
            category: ExpenseCategory.foodMoney,
            amount: 3000,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
          ExpenseModel(
            id: 'bz1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'কাঁচাবাজার',
            category: ExpenseCategory.grocery,
            amount: 1200,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
        ],
        meals: const [],
        settlements: const [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [FlatMatePalette.light]),
          home: Scaffold(
            body: FoodFundTrackerCard(
              flat: flat,
              summary: summary,
              s: s,
            ),
          ),
        ),
      );

      expect(find.text('খাবারের টাকার হিসাব'), findsOneWidget);
      expect(find.text('মোট জমা'), findsOneWidget);
      expect(find.text('মোট খরচ'), findsOneWidget);
      expect(find.text('অবশিষ্ট আছে'), findsOneWidget);
      expect(find.text('৳ ৩,০০০'), findsOneWidget);
      expect(find.text('৳ ১,২০০'), findsOneWidget);
      expect(find.text('৳ ১,৮০০'), findsOneWidget);
      expect(find.text('তানভীর: ৳ ৩,০০০'), findsOneWidget);
      expect(find.text('রাফি: দেননি'), findsOneWidget);
      expect(find.byType(FractionallySizedBox), findsNothing);
    });

    testWidgets('FoodFundTrackerCard renders all-paid summary without progress bar', (
      tester,
    ) async {
      const s = AppStrings(AppLanguage.bn);
      final now = DateTime(2026, 12, 3);
      final members = [
        FlatMember(uid: 'u1', name: 'তানভীর', isManager: true, joinedAt: now),
        FlatMember(uid: 'u2', name: 'রাফি', joinedAt: now),
        FlatMember(uid: 'u3', name: 'সাকিব', joinedAt: now),
      ];
      final flat = FlatModel(
        id: 'f1',
        name: 'Flat',
        address: 'Dhaka',
        inviteCode: 'FM1234',
        baseRent: 20000,
        createdBy: 'u1',
        memberIds: const ['u1', 'u2', 'u3'],
        members: members,
        createdAt: now,
      );
      final summary = MonthlySummary.calculate(
        monthKey: '2026-12',
        members: members,
        expenses: [
          ExpenseModel(
            id: 'fm1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'খাবারের টাকা পরিশোধ',
            category: ExpenseCategory.foodMoney,
            amount: 3000,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
          ExpenseModel(
            id: 'fm2',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'খাবারের টাকা পরিশোধ',
            category: ExpenseCategory.foodMoney,
            amount: 3000,
            paidByUid: 'u2',
            paidByName: 'রাফি',
            splitAmongUids: const ['u2'],
            date: now,
            createdAt: now,
          ),
          ExpenseModel(
            id: 'fm3',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'খাবারের টাকা পরিশোধ',
            category: ExpenseCategory.foodMoney,
            amount: 3000,
            paidByUid: 'u3',
            paidByName: 'সাকিব',
            splitAmongUids: const ['u3'],
            date: now,
            createdAt: now,
          ),
        ],
        meals: const [],
        settlements: const [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [FlatMatePalette.light]),
          home: Scaffold(
            body: FoodFundTrackerCard(
              flat: flat,
              summary: summary,
              s: s,
            ),
          ),
        ),
      );

      expect(find.text('৩/৩ জন দিয়েছেন'), findsOneWidget);
      expect(find.byType(FractionallySizedBox), findsNothing);
    });

    test('AppUser local session serialization preserves full session state', () {
      final created = DateTime(2026, 12, 1, 10, 30);
      final user = AppUser(
        uid: '01711223344',
        name: 'মাহমুদুল',
        phone: '01711223344',
        isManager: true,
        activeFlatId: 'flat_abc',
        createdAt: created,
      );

      final restored = AppUser.fromLocalJson(user.toLocalJson());
      expect(restored.uid, '01711223344');
      expect(restored.name, 'মাহমুদুল');
      expect(restored.phone, '01711223344');
      expect(restored.isManager, isTrue);
      expect(restored.activeFlatId, 'flat_abc');
      expect(
        restored.createdAt.millisecondsSinceEpoch,
        created.millisecondsSinceEpoch,
      );
    });

    testWidgets('MemberDetailSheet shows rent, food money, utility bills, and total spent', (
      tester,
    ) async {
      final now = DateTime(2026, 12, 3);
      final member = FlatMember(
        uid: 'u1',
        name: 'তানভীর',
        phone: '01711223344',
        isManager: true,
        joinedAt: now,
      );
      final summary = MonthlySummary.calculate(
        monthKey: '2026-12',
        members: [member],
        expenses: [
          ExpenseModel(
            id: 'r1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'বাসা ভাড়া',
            category: ExpenseCategory.rent,
            amount: 8000,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
          ExpenseModel(
            id: 'f1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'খাবারের টাকা পরিশোধ',
            category: ExpenseCategory.foodMoney,
            amount: 3000,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
          ExpenseModel(
            id: 'g1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'গ্যাস বিল',
            category: ExpenseCategory.gas,
            amount: 780,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
          ExpenseModel(
            id: 'el1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'বিদ্যুৎ বিল',
            category: ExpenseCategory.electricity,
            amount: 500,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
          ExpenseModel(
            id: 'in1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'ওয়াইফাই বিল',
            category: ExpenseCategory.internet,
            amount: 400,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
          ExpenseModel(
            id: 'bz1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'কাঁচাবাজার',
            category: ExpenseCategory.grocery,
            amount: 1500,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
        ],
        meals: const [],
        settlements: const [],
      );
      final ms = summary.forMember('u1')!;
      expect(ms.rentPaid, 8000);
      expect(ms.foodMoneyPaid, 3000);
      expect(ms.paidForCategory(ExpenseCategory.gas), 780);
      expect(ms.paidForCategory(ExpenseCategory.electricity), 500);
      expect(ms.paidForCategory(ExpenseCategory.internet), 400);
      expect(ms.totalUserSpend, 12680);

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => SettingsController(),
          child: MaterialApp(
            theme: ThemeData(extensions: const [FlatMatePalette.light]),
            home: Scaffold(
              body: SingleChildScrollView(
                child: MemberDetailSheet(
                  summary: ms,
                  mealRate: summary.mealRate,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('বাসা ভাড়া'), findsOneWidget);
      expect(find.text('খাবারের টাকা পরিশোধ'), findsOneWidget);
      expect(find.text('গ্যাস বিল'), findsOneWidget);
      expect(find.text('বিদ্যুৎ বিল'), findsOneWidget);
      expect(find.text('ইন্টারনেট ও ওয়াইফাই'), findsOneWidget);
      expect(find.text('মোট খরচ হয়েছে'), findsOneWidget);
      expect(find.text('৳ ৮,০০০'), findsOneWidget);
      expect(find.text('৳ ৩,০০০'), findsOneWidget);
      expect(find.text('৳ ৭৮০'), findsOneWidget);
      expect(find.text('৳ ৫০০'), findsOneWidget);
      expect(find.text('৳ ৪০০'), findsOneWidget);
      expect(find.text('৳ ১২,৬৮০'), findsOneWidget);
      expect(find.byType(BentoCard), findsNothing);
      expect(find.text('০১৭১১-২২৩৩৪৪'), findsNothing);
      expect(find.text('চূড়ান্ত ব্যালেন্স'), findsNothing);
    });

    test('Uses bazaar-specific wording instead of paid-by wording for grocery', () {
      const s = AppStrings(AppLanguage.bn);
      expect(s.expenseActorPrefix(true), 'বাজার করেছেন:');
      expect(s.expenseActorPrefix(false), 'পরিশোধ করেছেন:');
      expect(s.expenseActorQuestion(true), 'কে বাজার করেছেন');
      expect(s.expenseStatusBadge(true, true), 'করেছেন');
      expect(s.expenseStatusBadge(false, true), 'করেননি');
      expect(s.categoryCountSummary(1, 3, true), '১/৩ জন করেছেন');

      final bazaarNotif = FlatNotificationModel(
        id: 'n3',
        flatId: 'f1',
        type: NotificationType.expense,
        actorUid: 'u1',
        actorName: 'তানভীর',
        categoryKey: ExpenseCategory.grocery.name,
        amount: 1200,
        readByUids: const ['u1'],
        createdAt: DateTime(2026, 12, 3),
      );
      expect(bazaarNotif.body(s), 'তানভীর বাজার করেছেন ৳ ১,২০০');
    });

    testWidgets('CategoryTotalsCard shows separate totals for rent and each bill', (
      tester,
    ) async {
      const s = AppStrings(AppLanguage.bn);
      final now = DateTime(2026, 12, 3);
      final member = FlatMember(
        uid: 'u1',
        name: 'তানভীর',
        isManager: true,
        joinedAt: now,
      );
      final summary = MonthlySummary.calculate(
        monthKey: '2026-12',
        members: [member],
        expenses: [
          ExpenseModel(
            id: 'r1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'বাসা ভাড়া',
            category: ExpenseCategory.rent,
            amount: 20000,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
          ExpenseModel(
            id: 'el1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'বিদ্যুৎ বিল',
            category: ExpenseCategory.electricity,
            amount: 1500,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
          ExpenseModel(
            id: 'gs1',
            flatId: 'f1',
            monthKey: '2026-12',
            title: 'গ্যাস বিল',
            category: ExpenseCategory.gas,
            amount: 1080,
            paidByUid: 'u1',
            paidByName: 'তানভীর',
            splitAmongUids: const ['u1'],
            date: now,
            createdAt: now,
          ),
        ],
        meals: const [],
        settlements: const [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [FlatMatePalette.light]),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CategoryTotalsCard(
                summary: summary,
                s: s,
              ),
            ),
          ),
        ),
      );

      expect(find.text('বাসা ভাড়া'), findsOneWidget);
      expect(find.text('৳ ২০,০০০'), findsOneWidget);
      expect(find.text('বিদ্যুৎ বিল'), findsOneWidget);
      expect(find.text('৳ ১,৫০০'), findsOneWidget);
      expect(find.text('গ্যাস বিল'), findsOneWidget);
      expect(find.text('৳ ১,০৮০'), findsOneWidget);
      expect(find.text('ভাড়া ও বিল'), findsNothing);
    });

    test('Manager reimburses non-manager member who shops bazaar out of pocket',
        () {
      final now = DateTime(2026, 12, 3);
      final members = [
        FlatMember(uid: 'u1', name: 'Tanvir', isManager: true, joinedAt: now),
        FlatMember(uid: 'u2', name: 'Rafi', joinedAt: now),
      ];

      final expenses = [
        ExpenseModel(
          id: 'bz1',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'মাছ ও সবজি বাজার',
          category: ExpenseCategory.grocery,
          amount: 1200,
          paidByUid: 'u2',
          paidByName: 'Rafi',
          splitAmongUids: const ['u2'],
          date: now,
          createdAt: now,
        ),
      ];

      final pending = MonthlySummary.calculate(
        monthKey: '2026-12',
        members: members,
        expenses: expenses,
        meals: const [],
        settlements: const [],
      );
      expect(pending.suggestedTransfers.length, 1);
      expect(pending.suggestedTransfers.first.from.uid, 'u1');
      expect(pending.suggestedTransfers.first.to.uid, 'u2');
      expect(pending.suggestedTransfers.first.amount, 1200);

      final settled = MonthlySummary.calculate(
        monthKey: '2026-12',
        members: members,
        expenses: expenses,
        meals: const [],
        settlements: [
          SettlementModel(
            id: 's1',
            flatId: 'f1',
            monthKey: '2026-12',
            fromUid: 'u1',
            fromName: 'Tanvir',
            toUid: 'u2',
            toName: 'Rafi',
            amount: 1200,
            method: PaymentMethod.cash,
            date: now,
            createdAt: now,
          ),
        ],
      );
      expect(settled.suggestedTransfers, isEmpty);
      expect(settled.forMember('u1')!.netBalance, 0);
      expect(settled.forMember('u2')!.netBalance, 0);
      expect(settled.bazaarReimbursements.length, 1);
      expect(settled.bazaarReimbursements.first.isSettled, isTrue);
      expect(settled.bazaarReimbursements.first.pendingAmount, 0);
      expect(settled.bazaarReimbursements.first.reimbursedAmount, 1200);
    });

    test('Tracks partial and full out-of-pocket bazaar reimbursements from food fund',
        () {
      final now = DateTime(2026, 12, 4);
      final members = [
        FlatMember(uid: 'u1', name: 'Tanvir', isManager: true, joinedAt: now),
        FlatMember(uid: 'u2', name: 'Rafi', joinedAt: now),
        FlatMember(uid: 'u3', name: 'Sakib', joinedAt: now),
      ];

      final expenses = [
        ExpenseModel(
          id: 'fm1',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'খাবারের টাকা পরিশোধ',
          category: ExpenseCategory.foodMoney,
          amount: 9000,
          paidByUid: 'u1',
          paidByName: 'Tanvir',
          splitAmongUids: const ['u1', 'u2', 'u3'],
          date: now,
          createdAt: now,
        ),
        ExpenseModel(
          id: 'bz_mgr',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'চাল ও তেল',
          category: ExpenseCategory.grocery,
          amount: 2000,
          paidByUid: 'u1',
          paidByName: 'Tanvir',
          splitAmongUids: const ['u1', 'u2', 'u3'],
          date: now,
          createdAt: now,
        ),
        ExpenseModel(
          id: 'bz_rafi',
          flatId: 'f1',
          monthKey: '2026-12',
          title: 'মাছ ও সবজি বাজার',
          category: ExpenseCategory.grocery,
          amount: 850,
          paidByUid: 'u2',
          paidByName: 'Rafi',
          splitAmongUids: const ['u1', 'u2', 'u3'],
          date: now,
          createdAt: now,
        ),
      ];

      final partial = MonthlySummary.calculate(
        monthKey: '2026-12',
        members: members,
        expenses: expenses,
        meals: const [],
        settlements: [
          SettlementModel(
            id: 's_part',
            flatId: 'f1',
            monthKey: '2026-12',
            fromUid: 'u1',
            fromName: 'Tanvir',
            toUid: 'u2',
            toName: 'Rafi',
            amount: 350,
            method: PaymentMethod.cash,
            date: now,
            createdAt: now,
          ),
        ],
      );

      expect(partial.totalFoodMoneyPaid, 9000);
      expect(partial.totalGroceryCost, 2850);
      expect(partial.remainingFoodFund, 6150);
      expect(partial.bazaarReimbursements.length, 1);
      expect(partial.bazaarReimbursements.first.buyer.uid, 'u2');
      expect(partial.bazaarReimbursements.first.bazaarSpent, 850);
      expect(partial.bazaarReimbursements.first.reimbursedAmount, 350);
      expect(partial.bazaarReimbursements.first.pendingAmount, 500);
      expect(partial.bazaarReimbursements.first.isSettled, isFalse);
      expect(partial.totalPendingBazaarReimbursement, 500);
    });

    test('Notification switches turn alerts OFF and back ON accurately',
        () async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsController();
      await settings.load();

      final now = DateTime(2026, 12, 3, 22, 0);
      final expenseNotif = FlatNotificationModel(
        id: 'exp_1',
        flatId: 'f1',
        type: NotificationType.expense,
        actorUid: 'u1',
        actorName: 'Tanvir',
        categoryKey: ExpenseCategory.electricity.name,
        amount: 1500,
        readByUids: const ['u1'],
        createdAt: now,
      );
      final settlementNotif = FlatNotificationModel(
        id: 'set_1',
        flatId: 'f1',
        type: NotificationType.settlement,
        actorUid: 'u1',
        actorName: 'Tanvir',
        targetName: 'Rafi',
        amount: 1200,
        readByUids: const ['u1'],
        createdAt: now,
      );
      final memberNotif = FlatNotificationModel(
        id: 'mem_1',
        flatId: 'f1',
        type: NotificationType.member,
        actorUid: 'u2',
        actorName: 'Rafi',
        readByUids: const ['u2'],
        createdAt: now,
      );

      // Default: all switches are ON
      expect(settings.expenseAlerts, isTrue);
      expect(settings.settlementAlerts, isTrue);
      expect(settings.monthlyReportAlerts, isTrue);
      expect(
        FlatMateController.isNotificationEnabled(expenseNotif, settings),
        isTrue,
      );
      expect(
        FlatMateController.isNotificationEnabled(settlementNotif, settings),
        isTrue,
      );

      // Turn OFF expense notifications -> blocks expense, keeps settlement & member
      await settings.setExpenseAlerts(false);
      expect(settings.expenseAlerts, isFalse);
      expect(
        FlatMateController.isNotificationEnabled(expenseNotif, settings),
        isFalse,
      );
      expect(
        FlatMateController.isNotificationEnabled(settlementNotif, settings),
        isTrue,
      );
      expect(
        FlatMateController.isNotificationEnabled(memberNotif, settings),
        isTrue,
      );

      // Turn OFF settlement & monthly report notifications
      await settings.setSettlementAlerts(false);
      await settings.setMonthlyReportAlerts(false);
      expect(
        FlatMateController.isNotificationEnabled(settlementNotif, settings),
        isFalse,
      );
      expect(settings.monthlyReportAlerts, isFalse);

      // Reload from SharedPreferences to verify persistence of OFF states
      final reloadedOff = SettingsController();
      await reloadedOff.load();
      expect(reloadedOff.expenseAlerts, isFalse);
      expect(reloadedOff.settlementAlerts, isFalse);
      expect(reloadedOff.monthlyReportAlerts, isFalse);

      // Turn switches back ON -> notifications resume immediately and persist
      await settings.setExpenseAlerts(true);
      await settings.setSettlementAlerts(true);
      await settings.setMonthlyReportAlerts(true);
      expect(
        FlatMateController.isNotificationEnabled(expenseNotif, settings),
        isTrue,
      );
      expect(
        FlatMateController.isNotificationEnabled(settlementNotif, settings),
        isTrue,
      );
      expect(settings.monthlyReportAlerts, isTrue);

      final reloadedOn = SettingsController();
      await reloadedOn.load();
      expect(reloadedOn.expenseAlerts, isTrue);
      expect(reloadedOn.settlementAlerts, isTrue);
      expect(reloadedOn.monthlyReportAlerts, isTrue);
    });
  });
}
