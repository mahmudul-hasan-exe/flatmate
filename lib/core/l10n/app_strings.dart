import 'package:flutter/widgets.dart';

enum AppLanguage {
  bn;

  bool get isBangla => true;
  Locale get locale => const Locale('bn', 'BD');
}

/// Centralized semantic localization for FlatMate (Bangla only).
class AppStrings {
  final AppLanguage language;

  const AppStrings([this.language = AppLanguage.bn]);

  bool get isBangla => true;

  String _t(String bn, String en) => bn;

  // Brand & Navigation
  String get appName => _t('ফ্ল্যাটমেট', 'FlatMate');
  String get appTagline => _t(
        'যৌথ ফ্ল্যাটের ভাড়া, বাজার, মিল ও হিসাবের পরিচ্ছন্ন খাতা',
        'Clean shared flat ledger for rent, groceries, meals, and dues',
      );
  String get navHome => _t('হোম', 'Home');
  String get navAccounts => _t('হিসাব', 'Accounts');
  String get navMeals => _t('খাবার', 'Meals');
  String get navSettings => _t('সেটিংস', 'Settings');
  String get notificationsTitle => _t('নোটিফিকেশন', 'Notifications');

  // Theme Pills
  String get langBangla => 'বাংলা';
  String get themeLight => _t('হালকা মোড', 'Light');
  String get themeDark => _t('গাঢ় মোড', 'Dark');
  String get themeSystem => _t('সিস্টেম', 'System');

  // Auth Screen
  String get signIn => _t('সাইন ইন', 'Sign In');
  String get createAccount => _t('অ্যাকাউন্ট খুলুন', 'Create Account');
  String get fullNameLabel => _t('পূর্ণ নাম', 'Full Name');
  String get fullNameHint => _t('যেমন: তানভীর আহমেদ', 'e.g. Tanvir Ahmed');
  String get phoneLabel => _t('মোবাইল নম্বর', 'Phone Number');
  String get phoneOptionalLabel =>
      _t('মোবাইল নম্বর (ঐচ্ছিক)', 'Phone Number (Optional)');
  String get phoneHint => _t('০১৭০০-০০০০০০', '01700-000000');
  String get passwordLabel => _t('পাসওয়ার্ড', 'Password');
  String get passwordHint => _t('কমপক্ষে ৬ অক্ষর', 'Minimum 6 characters');
  String get authSubtitle => _t(
        'ফ্ল্যাটের সকল সদস্যের সাথে রিয়েল-টাইম হিসাব সিঙ্ক করতে মোবাইল নম্বর দিয়ে প্রবেশ করুন।',
        'Sign in with your phone number to sync flat bills, meals, and balances.',
      );

  // Validation Messages
  String get errRequiredName =>
      _t('অনুগ্রহ করে নাম লিখুন', 'Please enter a name');
  String get errInvalidPhone => _t(
        'সঠিক মোবাইল নম্বর দিন (কমপক্ষে ৬ সংখ্যা)',
        'Please enter a valid phone number (at least 6 digits)',
      );
  String get errShortPassword => _t(
        'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে',
        'Password must be at least 6 characters',
      );
  String get errPhoneAlreadyRegistered => _t(
        'এই মোবাইল নম্বর দিয়ে আগেই অ্যাকাউন্ট খোলা আছে',
        'An account with this phone number already exists',
      );
  String get errUserNotFound => _t(
        'এই নম্বরে কোনো অ্যাকাউন্ট পাওয়া যায়নি',
        'No account found with this phone number',
      );
  String get errWrongPassword => _t(
        'পাসওয়ার্ড সঠিক নয়',
        'Incorrect password',
      );
  String get errRequiredTitle =>
      _t('বিবরণ বা শিরোনাম লিখুন', 'Please enter a title');
  String get errInvalidAmount =>
      _t('সঠিক টাকার পরিমাণ লিখুন', 'Please enter a valid BDT amount');
  String get errInvalidCode =>
      _t('৬ অক্ষরের সঠিক ইনভাইট কোড দিন', 'Enter a valid 6-character invite code');
  String get errSelectDifferentMembers => _t(
        'প্রদানকারী ও গ্রহণকারী ভিন্ন সদস্য হতে হবে',
        'Payer and receiver must be different members',
      );
  String get errFlatNotFound => _t(
        'এই ইনভাইট কোডে কোনো ফ্ল্যাট পাওয়া যায়নি',
        'No flat found matching this invite code',
      );
  String get errAuthGeneric => _t(
        'প্রবেশ করতে সমস্যা হয়েছে। তথ্য যাচাই করে আবার চেষ্টা করুন।',
        'Authentication failed. Please check your details and try again.',
      );
  String get errOperationFailed => _t(
        'কাজটি সম্পন্ন করা যায়নি। আবার চেষ্টা করুন।',
        'Could not complete this action. Please try again.',
      );

  // Flat Onboarding
  String get setupFlatTitle => _t('ফ্ল্যাট সেটআপ', 'Flat Workspace');
  String get createFlatTab => _t('নতুন ফ্ল্যাট তৈরি', 'Create Flat');
  String get joinFlatTab => _t('কোড দিয়ে যুক্ত হন', 'Join with Code');
  String get flatNameLabel => _t('ফ্ল্যাটের নাম', 'Flat Name');
  String get flatNameHint =>
      _t('যেমন: ধানমন্ডি ৪এ মেস', 'e.g. Dhanmondi 4A Flat');
  String get flatAddressLabel => _t('ঠিকানা / তলা', 'Address / Floor');
  String get flatAddressHint =>
      _t('যেমন: রোড ৮/এ, বাসা ২৪, ৪র্থ তলা', 'e.g. Road 8A, House 24, 4th Floor');
  String get monthlyRentLabel =>
      _t('মাসিক মূল বাসা ভাড়া (টাকা)', 'Monthly Base Rent (BDT)');
  String get monthlyRentHint => _t('যেমন: ২৪০০০', 'e.g. 24000');
  String get createFlatAction => _t('ফ্ল্যাট তৈরি করুন', 'Create Flat');
  String get inviteCodeLabel => _t('ইনভাইট কোড', 'Invite Code');
  String get inviteCodeHint => _t('৬ অক্ষরের ফ্ল্যাট কোড', 'e.g. FM4829');
  String get joinFlatAction => _t('ফ্ল্যাটে যুক্ত হন', 'Join Flat');
  String get inviteCodeHelper => _t(
        'ফ্ল্যাট ম্যানেজারের কাছ থেকে পাওয়া ৬ অক্ষরের কোডটি লিখুন।',
        'Enter the 6-character invite code shared by your flat manager.',
      );

  // Status & Connectivity
  String get offlineModeLabel => _t('অফলাইন ক্যাশ সক্রিয়', 'Offline cache');
  String get todayLabel => _t('আজ', 'Today');
  String get syncedLabel => _t('সিঙ্ককৃত', 'Synced');
  String get invitePrefix => _t('কোড', 'Code');
  String get copiedInviteCode =>
      _t('ইনভাইট কোড কপি করা হয়েছে', 'Invite code copied to clipboard');
  String get copiedReport =>
      _t('মাসিক রিপোর্ট কপি করা হয়েছে', 'Monthly report copied to clipboard');

  // Home / Overview Screen
  String get filterOverview => _t('সারসংক্ষেপ', 'Overview');
  String get filterBalances => _t('সদস্য ব্যালেন্স', 'Member Balances');
  String get filterMembers => _t('সদস্যবৃন্দ', 'Members');
  String get filterReport => _t('মাসিক রিপোর্ট', 'Monthly Report');
  String get yourNetPosition => _t('আপনার বর্তমান অবস্থান', 'Your Net Position');
  String get totalFlatOutflow =>
      _t('মোট মাসিক ফ্ল্যাট খরচ', 'Total Monthly Flat Spend');
  String get statusGetsBack => _t('পাবে', 'Gets back');
  String get statusOwes => _t('দেবে', 'Owes');
  String get statusSettled => _t('পরিশোধিত', 'Settled');
  String get metricGrocery => _t('মোট বাজার', 'Groceries');
  String get metricMealRate => _t('মিল রেট', 'Meal Rate');
  String get metricRentBills => _t('ভাড়া ও বিল', 'Rent & Bills');
  String get rentStatusHeading =>
      _t('বাসা ভাড়া পরিশোধ অবস্থা', 'House Rent Status');
  String get totalBaseRentLabel => _t('নির্ধারিত ভাড়া', 'Total Rent');
  String get rentPaidLabel => _t('পরিশোধিত', 'Paid');
  String get rentRemainingLabel => _t('বাকি আছে', 'Remaining');
  String get rentDueBadge => _t('ভাড়া বাকি', 'Rent Due');
  String get rentFullyPaidBadge => _t('ভাড়া পরিশোধিত', 'Rent Paid');
  String get addRentPaymentBtn =>
      _t('বাসা ভাড়া এন্ট্রি করুন', 'Record Rent Payment');
  String get adminOverviewHeading =>
      _t('ফ্ল্যাটের সার্বিক হিসাব (অ্যাডমিন)', 'Flat Ledger Summary (Admin)');
  String get personalOverviewHeading =>
      _t('আপনার ব্যক্তিগত হিসাব', 'Your Monthly Summary');
  String get yourTotalPaidLabel => _t('আপনি দিয়েছেন', 'You Paid');
  String get yourTotalCostLabel => _t('আপনার মোট খরচ', 'Your Total Cost');
  String get totalFoodCostLabel => _t('মোট বাজার খরচ', 'Total Bazaar Cost');
  String get totalFoodMoneyLabel => _t('মোট খাবারের টাকা', 'Total Food Money');
  String get foodBalanceRemainingLabel =>
      _t('খাবারের অবশিষ্ট টাকা', 'Remaining Food Fund');
  String get foodFundHeading => _t('খাবারের টাকার হিসাব', 'Food Fund Summary');
  String get foodFundDepositedShort => _t('মোট জমা', 'Collected');
  String get foodFundSpentShort => _t('মোট খরচ', 'Spent');
  String get foodFundRemainingShort => _t('অবশিষ্ট আছে', 'Remaining');
  String get rentPaymentTrackerHeading =>
      _t('বাসা ভাড়া পরিশোধ তালিকা', 'Rent Payment Status');
  String get paidStatusBadge => _t('দিয়েছেন', 'Paid');
  String get unpaidStatusBadge => _t('দেননি', 'Unpaid');
  String get bazaarDoneBadge => _t('করেছেন', 'Done');
  String get bazaarNotDoneBadge => _t('করেননি', 'Pending');
  String get totalInCategoryLabel => _t('খাতে মোট খরচ', 'Total in Category');
  String get categoryMemberStatusHeading =>
      _t('সদস্যদের পরিশোধ অবস্থা', 'Member Payment Status');
  String get bazaarMemberStatusHeading =>
      _t('সদস্যদের বাজার অবস্থা', 'Member Bazaar Status');
  String get categoryLedgerHeading =>
      _t('এই খাতের খরচের তালিকা', 'Category Expenses');
  String addInCategoryBtn(String categoryName) =>
      isBangla ? '$categoryName যোগ করুন' : 'Add $categoryName';
  String payersSummary(int paidCount, int totalCount) => isBangla
      ? '${_bnNum(paidCount)}/${_bnNum(totalCount)} জন দিয়েছেন'
      : '$paidCount/$totalCount paid';
  String bazaaredSummary(int count, int totalCount) => isBangla
      ? '${_bnNum(count)}/${_bnNum(totalCount)} জন করেছেন'
      : '$count/$totalCount done';
  String categoryCountSummary(int count, int totalCount, bool isBazaar) =>
      isBazaar
          ? bazaaredSummary(count, totalCount)
          : payersSummary(count, totalCount);
  String expenseStatusBadge(bool done, bool isBazaar) => isBazaar
      ? (done ? bazaarDoneBadge : bazaarNotDoneBadge)
      : (done ? paidStatusBadge : unpaidStatusBadge);
  String get addNewExpenseBtn => _t('নতুন খরচ যোগ করুন', 'Add New Expense');
  String get quickBentoSection => _t('দ্রুত মডিউল', 'Quick Modules');
  String get bentoMealsTitle => _t('মাসিক মিল হিসাব', 'Monthly Meals');
  String get bentoMealsSubtitle => _t('মোট মিল ও মিল রেট', 'Total meals & rate');
  String get bentoMembersTitle => _t('সদস্য ও ইনভাইট', 'Members & Invite');
  String get bentoSettleTitle => _t('বকেয়া নিষ্পত্তি', 'Settle Dues');
  String get bentoReportTitle => _t('পূর্ণাঙ্গ রিপোর্ট', 'Monthly Report');
  String get bentoReportSubtitle =>
      _t('খাতওয়ারি অডিট ও সারাংশ', 'Full ledger & breakdown');
  String get memberBalancesHeading =>
      _t('সদস্যদের ব্যালেন্স বিবরণী', 'Individual Member Balances');
  String get recentActivityHeading =>
      _t('সাম্প্রতিক লেনদেন', 'Recent Expenses & Payments');
  String get viewAll => _t('সব দেখুন', 'View all');

  // Accounts Screen
  String get accountsSubAll => _t('সব খরচ', 'All Expenses');
  String get accountsSubFoodMoney => _t('খাবারের টাকা', 'Food Money');
  String get accountsSubBills => _t('ভাড়া ও ইউটিলিটি', 'Rent & Bills');
  String get accountsSubGrocery => _t('কাঁচাবাজার ও গৃহস্থালি', 'Bazaar & Home');
  String get accountsSubSettle => _t('পরিশোধ ও বকেয়া', 'Settlements');
  String get foodMoneyLedgerHeading =>
      _t('খাবারের টাকা পরিশোধের তালিকা', 'Food Money Entries');
  String get bazaarLedgerHeading =>
      _t('কাঁচাবাজার ও গৃহস্থালি তালিকা', 'Bazaar & Home Expenses');
  String get bazaarAmountLabel =>
      _t('কত টাকার বাজার (৳)', 'Bazaar Amount (BDT)');
  String get billCatalogHeading =>
      _t('ভাড়া ও ইউটিলিটি খাতসমূহ', 'Rent & Utility Categories');
  String get expenseListHeading => _t('খরচের তালিকা', 'Expense Ledger');
  String get recordPaymentBtn =>
      _t('পরিশোধ রেকর্ড করুন', 'Record Settlement Payment');
  String get suggestedTransfersHeading =>
      _t('কে কাকে কত টাকা দেবে', 'Suggested Settlements');
  String get settlementHistoryHeading =>
      _t('পরিশোধের ইতিহাস', 'Settlement History');
  String get allSettledMessage => _t(
        'এই মাসে কারো কাছে কোনো বকেয়া নেই। সকল হিসাব সমান রয়েছে।',
        'Everyone is settled up for this month. Zero outstanding balances.',
      );
  String get paidByPrefix => _t('পরিশোধ করেছেন:', 'Paid by');
  String get bazaarByPrefix => _t('বাজার করেছেন:', 'Bazaar by');
  String expenseActorPrefix(bool isBazaar) =>
      isBazaar ? bazaarByPrefix : paidByPrefix;
  String expenseActorQuestion(bool isBazaar) =>
      isBazaar ? whoBazaaredLabel : whoPaidLabel;
  String get mealPoolBadge => _t('মিল রেটে যুক্ত', 'In meal rate');

  // Expense Categories
  String get catRent => _t('বাসা ভাড়া', 'House Rent');
  String get catElectricity => _t('বিদ্যুৎ বিল', 'Electricity');
  String get catGas => _t('গ্যাস বিল', 'Gas Bill');
  String get catGasCylinder => _t('গ্যাস সিলিন্ডার', 'Gas Cylinder');
  String get catWater => _t('পানি বিল', 'Water Bill');
  String get catInternet => _t('ইন্টারনেট ও ওয়াইফাই', 'Internet');
  String get catMaid => _t('বুয়া ও পরিচ্ছন্নতা', 'Housekeeping');
  String get catService => _t('সার্ভিস চার্জ', 'Service Charge');
  String get catFoodMoney => _t('খাবারের টাকা পরিশোধ', 'Food Money Paid');
  String get catGrocery => _t('কাঁচাবাজার / বাজার', 'Bazaar / Grocery');
  String get whoBazaaredLabel => _t('কে বাজার করেছেন', 'Bazaar By');
  String get bazaarTitleHint =>
      _t('যেমন: মাছ, মাংস, সবজি, চাল', 'e.g. Fish, meat, veggies, rice');
  String get catHousehold => _t('গৃহস্থালি সরঞ্জাম', 'Household');

  // Meals Screen (Written Food Log, Food Payments & Future AI Nutrition)
  String get mealsSubDaily => _t('দৈনিক খাবার লিখুন', 'Log Daily Food');
  String get mealsSubPayments => _t('খাবারের টাকা', 'Food Money');
  String get mealsSubSummary => _t('সবার খাবারের তালিকা', 'All Food Logs');
  String get mealsSubLog => _t('এআই পুষ্টি বিশ্লেষণ', 'AI Nutrition');
  String get foodPaymentsSummaryHeading =>
      _t('খাবারের জন্য মোট টাকা', 'Total Food Money');
  String get foodPaymentsByMemberHeading =>
      _t('খাবারের জন্য কে কত টাকা দিয়েছেন', 'Food Money by Member');
  String get foodPaymentLedgerHeading =>
      _t('খাবারের টাকার তালিকা', 'Food Payment Entries');
  String get addFoodPaymentBtn =>
      _t('খাবারের টাকা যোগ করুন', 'Add Food Money');
  String get foodPaymentDefaultTitle =>
      _t('খাবারের টাকা', 'Food Money');
  String get perMemberAverageLabel => _t('সদস্যপ্রতি গড়', 'Avg / Member');
  String get foodPaidByMemberLabel =>
      _t('খাবারের জন্য দিয়েছেন', 'Paid for Food');
  String get emptyFoodPaymentsTitle =>
      _t('খাবারের কোনো টাকা যোগ হয়নি', 'No food payments yet');
  String get emptyFoodPaymentsSubtitle => _t(
        'কে খাবারের জন্য কত টাকা দিয়েছেন তা যোগ করলে এখানে তালিকা দেখা যাবে।',
        'Record how much each member contributed for food to see the breakdown here.',
      );
  String get selectDateHeading => _t('তারিখ নির্বাচন', 'Select Date');
  String get selectMemberLabel => _t('সদস্য নির্বাচন', 'Select Member');
  String get breakfastShort => _t('সকালের খাবার', 'Breakfast');
  String get lunchShort => _t('দুপুরের খাবার', 'Lunch');
  String get dinnerShort => _t('রাতের খাবার', 'Dinner');
  String get breakfastHint => _t(
        'যেমন: ২টা রুটি, ডিম ভাজি ও চা',
        'e.g. 2 rotis, fried egg, and tea',
      );
  String get lunchHint => _t(
        'যেমন: ভাত, মুরগির মাংস, ডাল ও শাক',
        'e.g. Rice, chicken curry, lentils, greens',
      );
  String get dinnerHint => _t(
        'যেমন: ভাত, মাছ ভুনা ও সবজি',
        'e.g. Rice, fish curry, and mixed vegetables',
      );
  String get guestShort => _t('অতিথি', 'Guest');
  String get saveDailyMealsBtn =>
      _t('খাবারের তথ্য সংরক্ষণ করুন', 'Save Daily Food Log');
  String get savedMealsToast =>
      _t('আজকের খাবারের তালিকা সংরক্ষিত হয়েছে', 'Daily food log saved');
  String get nothingLoggedLabel => _t('কিছু লেখা হয়নি', 'Not logged yet');
  String get aiNutritionTitle =>
      _t('এআই পুষ্টি বিশ্লেষণ এজেন্ট', 'AI Nutrition Agent');
  String get aiNutritionSubtitle => _t(
        'শীঘ্রই যুক্ত হচ্ছে: আপনার লেখা সকাল, দুপুর ও রাতের খাবার বিশ্লেষণ করে এআই এজেন্ট ক্যালরি, প্রোটিন, কার্বস ও ভিটামিনের পূর্ণাঙ্গ পুষ্টি রিপোর্ট দেখাবে।',
        'Coming soon: An AI agent will analyze your written breakfast, lunch, and dinner logs to show calories, protein, carbs, and nutrition insights.',
      );
  String get aiComingSoonBadge => _t('শীঘ্রই আসছে', 'Coming Soon');
  String get foodLogsReadyNote => _t(
        'এই মাসের সংরক্ষিত খাবার এন্ট্রি এআই বিশ্লেষণের জন্য প্রস্তুত রয়েছে।',
        'Food logs recorded this month are stored and ready for AI nutrition analysis.',
      );
  String get mealFormulaTitle =>
      _t('মাসিক মিল রেট হিসাব', 'Monthly Meal Rate Formula');
  String get totalMonthlyMealsLabel =>
      _t('মোট মাসিক মিল', 'Total Monthly Meals');
  String get totalGroceryCostLabel =>
      _t('মোট বাজার খরচ', 'Monthly Grocery Cost');
  String get calculatedMealRateLabel =>
      _t('হিসাবকৃত মিল রেট', 'Calculated Meal Rate');
  String get memberMealBreakdownHeading =>
      _t('সদস্যভিত্তিক খাবার ও বাজার খরচ', 'Member Food & Grocery Share');
  String get individualMealCostLabel => _t('খাবার ও বাজার অংশ', 'Food Share');

  // Forms & Bottom Sheets
  String get addExpenseSheetTitle => _t('নতুন খরচ যোগ করুন', 'Add Expense');
  String get expenseDetailSheetTitle => _t('খরচের বিস্তারিত', 'Expense Details');
  String get expenseTitleLabel => _t('খরচের বিবরণ', 'Expense Description');
  String get expenseTitleHint =>
      _t('যেমন: চাল, ডাল ও মাছ বাজার', 'e.g. Rice, vegetables & fish');
  String get amountBdtLabel => _t('পরিমাণ (টাকা)', 'Amount (BDT)');
  String get amountBdtHint => _t('০', '0');
  String get categoryLabel => _t('খাত নির্বাচন করুন', 'Category');
  String get whoPaidLabel => _t('কে পরিশোধ করেছেন?', 'Who Paid?');
  String get noteOptionalLabel => _t('নোট (ঐচ্ছিক)', 'Note (Optional)');
  String get noteOptionalHint =>
      _t('অতিরিক্ত তথ্য বা রশিদ নোট', 'Optional memo or bill reference');
  String get saveExpenseBtn => _t('খরচ সংরক্ষণ করুন', 'Save Expense');
  String get deleteAction => _t('মুছে ফেলুন', 'Delete');
  String get cancelAction => _t('বাতিল', 'Cancel');
  String get confirmAction => _t('কনফার্ম করুন', 'Confirm');
  String get closeAction => _t('বন্ধ করুন', 'Close');

  String get addSettlementSheetTitle =>
      _t('পরিশোধ এন্ট্রি করুন', 'Record Settlement');
  String get payerMemberLabel =>
      _t('কে দিচ্ছেন (ম্যানেজার)', 'Paid By (Manager)');
  String get receiverMemberLabel =>
      _t('কে পাচ্ছেন (যিনি বাজার করেছেন)', 'Paid To (Bazaar Buyer)');
  String get settlementBazaarRuleNote => _t(
        'সবার খাবারের টাকা ম্যানেজারের কাছে জমা থাকে। ম্যানেজার ছাড়া অন্য কেউ নিজের টাকায় বাজার করলে ম্যানেজার এখান থেকে সেই টাকা ফেরত দেওয়ার হিসাব রাখবেন।',
        'Food funds stay with the manager. If another member shops using personal money, record the manager reimbursement here.',
      );
  String get bazaarReimbursementDefaultNote =>
      _t('নিজের টাকায় করা বাজারের টাকা ফেরত', 'Bazaar reimbursement');
  String get bazaarReimbursementSectionTitle =>
      _t('নিজের টাকায় বাজার ও টাকা ফেরত', 'Out-of-Pocket Bazaar Reimbursement');
  String get bazaarFundCollectedLabel =>
      _t('ম্যানেজারের ফান্ডে জমা', 'Collected Fund');
  String get bazaarFundSpentLabel =>
      _t('মোট বাজার খরচ', 'Total Bazaar');
  String get bazaarFundAvailableLabel =>
      _t('ফান্ডে অবশিষ্ট', 'Fund Available');
  String get bazaarOutOfPocketEmptyNote => _t(
        'ম্যানেজার ছাড়া অন্য কেউ নিজের টাকায় বাজার করে আনলে এখানে যোগ করুন — ম্যানেজার জমা ফান্ড থেকে সেই টাকা পরিশোধ করে ম্যানেজ করতে পারবেন।',
        'When a non-manager member shops using personal money, log it here so the manager can reimburse them from the food fund.',
      );
  String bazaarPendingBadge(String amount) =>
      isBangla ? 'পাবেন $amount' : 'Due $amount';
  String get bazaarSettledBadge => _t('পরিশোধিত', 'Settled');
  String bazaarSpentAndPaidSummary(String spent, String paid) => isBangla
      ? 'নিজের টাকায় বাজার: $spent · ফেরত পেয়েছেন: $paid'
      : 'Bazaar: $spent · Reimbursed: $paid';
  String get payReimbursementNowAction => _t('পরিশোধ করুন', 'Pay Now');
  String get memberAddOwnBazaarBtn =>
      _t('নিজের টাকায় বাজার যুক্ত করুন', 'Log My Out-of-Pocket Bazaar');
  String get managerManageBazaarReimbursementBtn => _t(
        'অন্য সদস্যের বাজার ও পরিশোধ যুক্ত করুন',
        'Record Member Bazaar & Reimbursement',
      );
  String get bazaarReimbursementSheetMemberTitle =>
      _t('নিজের টাকায় বাজারের হিসাব দিন', 'Log Out-of-Pocket Bazaar');
  String get bazaarReimbursementSheetManagerTitle =>
      _t('অন্য সদস্যের বাজার ও টাকা ফেরত', 'Member Bazaar & Reimbursement');
  String get whoShoppedOutOfPocketLabel =>
      _t('কে নিজের টাকায় বাজার করেছেন?', 'Who Shopped Out of Pocket?');
  String get whatWasBoughtLabel =>
      _t('কী বাজার করেছেন?', 'Bazaar Description');
  String get whatWasBoughtHint =>
      _t('যেমন: মাছ, ডিম ও সবজি বাজার', 'e.g. Fish, eggs & vegetables');
  String get reimbursementHandlingLabel =>
      _t('কীভাবে ম্যানেজ করবেন?', 'How to Handle Reimbursement?');
  String get reimburseImmediatelyOption =>
      _t('এখনই টাকা পরিশোধ করুন', 'Pay Back Immediately');
  String get keepPendingForLaterOption =>
      _t('বকেয়া হিসেবে রাখুন (পরে দেবেন)', 'Keep as Due (Pay Later)');
  String get submitOwnBazaarClaimBtn =>
      _t('হিসাব জমা দিন (টাকা ফেরত চান)', 'Submit Bazaar for Reimbursement');
  String get saveAndPayNowBtn =>
      _t('বাজার ও পরিশোধ সংরক্ষণ করুন', 'Save Bazaar & Reimburse Now');
  String get savePendingBazaarBtn =>
      _t('বকেয়া বাজার সংরক্ষণ করুন', 'Save Pending Bazaar');
  String get errNoOtherMemberForBazaar => _t(
        'অন্য সদস্যের বাজার যোগ করতে ফ্ল্যাটে কমপক্ষে ২ জন সদস্য থাকতে হবে',
        'At least 2 flat members are required to record member bazaar reimbursement',
      );
  String get errNeedTwoMembersSettlement => _t(
        'পরিশোধ হিসাবের জন্য কমপক্ষে ২ জন সদস্য থাকতে হবে',
        'At least 2 flat members are required for settlements',
      );
  String get paymentMethodLabel => _t('মাধ্যম', 'Payment Method');
  String get methodCash => _t('নগদ', 'Cash');
  String get methodBkash => _t('বিকাশ', 'bKash');
  String get methodNagad => _t('নগদ ওয়ালেট', 'Nagad');
  String get methodBank => _t('ব্যাংক ট্রান্সফার', 'Bank');
  String get saveSettlementBtn => _t('পরিশোধ নিশ্চিত করুন', 'Confirm Payment');

  // Member Details & Management
  String get roleManager => _t('ম্যানেজার', 'Manager');
  String get roleMember => _t('সদস্য', 'Member');
  String get viewOnlyBadge => _t('শুধুমাত্র দেখার অনুমতি', 'View Only');
  String get viewOnlyNotice => _t(
        'শুধুমাত্র ম্যানেজার খরচ, মিল ও হিসাব পরিবর্তন করতে পারবেন।',
        'View-only mode · Only managers can edit bills, meals, and settlements.',
      );
  String get manageManagersSection =>
      _t('ম্যানেজার পরিচালনা', 'Manager Permissions');
  String get manageManagersSubtitle => _t(
        'ড্রপডাউন থেকে নতুন ম্যানেজার নির্বাচন করুন (সর্বোচ্চ ১ জন)।',
        'Select a member from the dropdown to assign as sole manager (max 1).',
      );
  String get selectMemberForManagerHint =>
      _t('ম্যানেজার করার জন্য সদস্য নির্বাচন করুন', 'Select member to make manager');
  String get confirmManagerChangeTitle =>
      _t('ম্যানেজার পরিবর্তন নিশ্চিত করুন', 'Confirm Manager Change');
  String confirmManagerChangeBody(String name) => isBangla
      ? 'আপনি কি $name-কে ফ্ল্যাটের একমাত্র ম্যানেজার করতে চান? কনফার্ম করলে আপনার ম্যানেজার অনুমতি তার কাছে চলে যাবে।'
      : 'Make $name the sole flat manager? Confirming will transfer manager access to them.';
  String memberNowManagerToast(String name) =>
      isBangla ? '$name এখন ম্যানেজার' : '$name is now a manager';
  String get managerAccessUpdated =>
      _t('ম্যানেজার অনুমতি হালনাগাদ হয়েছে', 'Manager permission updated');
  String get errKeepOneManager =>
      _t('কমপক্ষে একজন ম্যানেজার থাকতে হবে', 'At least one manager is required');
  String get youSuffix => _t('আপনি', 'You');
  String get addOfflineMemberBtn => _t('সদস্য যোগ করুন', 'Add Roommate');
  String get addMemberSheetTitle =>
      _t('নতুন রুমমেট যোগ করুন', 'Add Flat Member');
  String get defaultPasswordLabel =>
      _t('ডিফল্ট পাসওয়ার্ড', 'Default Password');
  String get defaultPasswordNote => _t(
        'সদস্য তার মোবাইল নম্বর ও এই পাসওয়ার্ড দিয়ে লগইন করতে পারবেন।',
        'The member can sign in with their mobile number and this password.',
      );
  String get errPhoneAlreadyMember =>
      _t('এই নম্বরের সদস্য আগেই যুক্ত আছেন', 'This number is already a member');
  String get memberSummaryPaid => _t('মোট জমা / খরচ করেছেন', 'Total Paid');
  String get memberSummaryMealCost =>
      _t('মাসিক মিল খরচ', 'Monthly Meal Cost');
  String get memberSummaryBillShare =>
      _t('ভাড়া ও বিল অংশ', 'Rent & Utility Share');
  String get memberSummarySettlements =>
      _t('পরিশোধ সমন্বয়', 'Net Settlements');
  String get memberSummaryTotalPayable =>
      _t('মোট প্রদেয় খরচ', 'Total Monthly Share');
  String get memberSummaryOutstanding =>
      _t('চূড়ান্ত ব্যালেন্স', 'Outstanding Balance');
  String get memberRentPaidLabel =>
      _t('বাসা ভাড়া দিয়েছেন', 'House Rent Paid');
  String get memberFoodPaidLabel =>
      _t('খাবারের টাকা দিয়েছেন', 'Food Money Paid');
  String get memberTotalSpendLabel =>
      _t('মোট খরচ হয়েছে', 'Total Spent');
  String get memberOtherBillsLabel =>
      _t('অন্যান্য বিল', 'Other Bills');

  // Notifications
  String get notifFilterAll => _t('সবগুলো', 'All');
  String get notifFilterUnread => _t('অপঠিত', 'Unread');
  String get markAllRead => _t('সব পঠিত করুন', 'Mark all read');
  String get emptyNotificationsTitle =>
      _t('কোনো নোটিফিকেশন নেই', 'No notifications yet');
  String get emptyNotificationsSubtitle => _t(
        'নতুন খরচ, মিল বা পরিশোধ এন্ট্রি হলে এখানে দেখা যাবে।',
        'Updates for bills, groceries, meals, and settlements will appear here.',
      );

  // Monthly Report
  String get monthlyReportTitle => _t('মাসিক আর্থিক রিপোর্ট', 'Monthly Report');
  String get copySummaryAction => _t('রিপোর্ট কপি করুন', 'Copy Summary');
  String get reportOverviewHeading =>
      _t('মাসিক সার্বিক খতিয়ান', 'Monthly Financial Summary');
  String get reportCategoryHeading =>
      _t('খাতওয়ারি খরচের অনুপাত', 'Category Breakdown');

  // Settings
  String get settingsProfileSection =>
      _t('প্রোফাইল ও ফ্ল্যাট', 'Profile & Flat Workspace');
  String get settingsAppearanceSection =>
      _t('থিম ও প্রদর্শন', 'Appearance');
  String get settingsThemeLabel => _t('রঙের থিম', 'Theme Mode');
  String get settingsNotifSection =>
      _t('নোটিফিকেশন পছন্দসমূহ', 'Notification Preferences');
  String get suppliesSection =>
      _t('গ্যাস সিলিন্ডার', 'Gas Cylinder');
  String get gasCylinderLabel => _t('গ্যাস সিলিন্ডার', 'Gas Cylinder');
  String get broughtOnPrefix => _t('আনা হয়েছে:', 'Brought:');
  String get supplyDateNotSet =>
      _t('তারিখ নির্ধারণ করা হয়নি', 'Date not set');
  String get supplyDateSavedToast =>
      _t('তারিখ সংরক্ষণ করা হয়েছে', 'Supply date saved');
  String get tapToSetDateHint =>
      _t('তারিখ নির্বাচন করতে ট্যাপ করুন', 'Tap to set date');
  String get prefExpenseAlerts =>
      _t('নতুন খরচ ও বিলের নোটিফিকেশন', 'Expense & bill updates');
  String get prefMealReminders =>
      _t('দৈনিক মিল হিসাবের নোটিফিকেশন', 'Daily meal log updates');
  String get prefSettlementAlerts =>
      _t('বকেয়া পরিশোধের নোটিফিকেশন', 'Payment & settlement alerts');
  String get prefMonthlyReport =>
      _t('মাসিক রিপোর্ট সারাংশ', 'Monthly report summaries');
  String monthlyReportNotifBody(String monthLabel, String totalFormatted) =>
      isBangla
          ? '$monthLabel মাসের মোট ফ্ল্যাট খরচ $totalFormatted — পূর্ণাঙ্গ রিপোর্ট দেখতে ট্যাপ করুন'
          : '$monthLabel total flat spend $totalFormatted — open app to view report';
  String get settingsDataSection =>
      _t('অ্যাকাউন্ট ও ডেটা ব্যবস্থাপনা', 'Account & Data Management');
  String get editProfileTitle => _t('প্রোফাইল সম্পাদনা', 'Edit Profile');
  String get saveChangesBtn => _t('পরিবর্তন সংরক্ষণ করুন', 'Save Changes');
  String get switchOrCreateFlat =>
      _t('অন্য ফ্ল্যাটে যান বা নতুন খুলুন', 'Switch or Create Flat');
  String get signOutAction => _t('সাইন আউট করুন', 'Sign Out');

  // Empty, Loading & Error States
  String get loadingLabel => _t('লোড হচ্ছে...', 'Loading...');
  String get retryAction => _t('আবার চেষ্টা করুন', 'Retry');
  String get emptyExpensesTitle =>
      _t('এখনো কোনো খরচ যোগ হয়নি', 'No expenses recorded yet');
  String get emptyExpensesSubtitle => _t(
        'ভাড়া, ইউটিলিটি বিল বা কাঁচাবাজারের খরচ যোগ করলে স্বয়ংক্রিয়ভাবে মিল রেট ও ব্যালেন্স হিসাব হবে।',
        'Add rent, utility bills, or groceries to automatically calculate meal rates and member balances.',
      );
  String get emptyMealsTitle =>
      _t('এই মাসে কোনো খাবারের এন্ট্রি নেই', 'No food logs recorded this month');
  String get emptyMealsSubtitle => _t(
        'সকাল, দুপুর ও রাতে কী খেয়েছেন তা লিখে সংরক্ষণ করুন।',
        'Write what you ate for breakfast, lunch, and dinner to track daily meals.',
      );
  String get emptySettlementsTitle =>
      _t('কোনো পরিশোধের রেকর্ড নেই', 'No settlements recorded');
  String get emptySettlementsSubtitle => _t(
        'সদস্যদের মধ্যে বকেয়া টাকা লেনদেন হলে এখানে রেকর্ড করুন।',
        'Record cash, bKash, Nagad, or bank transfers between flatmates here.',
      );

  String _bnNum(int n) {
    const d = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    return '$n'.split('').map((c) {
      final idx = int.tryParse(c);
      return idx != null ? d[idx] : c;
    }).join();
  }
}
