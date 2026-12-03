import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/app_strings.dart';

class SettingsController extends ChangeNotifier {
  static const _kThemeMode = 'flatmate_theme';
  static const _kNotifExpense = 'flatmate_notif_expense';
  static const _kNotifMeal = 'flatmate_notif_meal';
  static const _kNotifSettlement = 'flatmate_notif_settlement';
  static const _kNotifReport = 'flatmate_notif_report';

  final AppLanguage _language = AppLanguage.bn;
  ThemeMode _themeMode = ThemeMode.light; // Default theme: Light Mode (#FAFAFA)

  bool _expenseAlerts = true;
  bool _mealReminders = true;
  bool _settlementAlerts = true;
  bool _monthlyReportAlerts = true;

  AppLanguage get language => _language;
  bool get isBangla => true;
  AppStrings get strings => const AppStrings(AppLanguage.bn);
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  bool get expenseAlerts => _expenseAlerts;
  bool get mealReminders => _mealReminders;
  bool get settlementAlerts => _settlementAlerts;
  bool get monthlyReportAlerts => _monthlyReportAlerts;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    final themeRaw = prefs.getString(_kThemeMode);
    if (themeRaw == 'dark') {
      _themeMode = ThemeMode.dark;
    } else {
      _themeMode = ThemeMode.light;
    }

    _expenseAlerts = prefs.getBool(_kNotifExpense) ?? true;
    _mealReminders = prefs.getBool(_kNotifMeal) ?? true;
    _settlementAlerts = prefs.getBool(_kNotifSettlement) ?? true;
    _monthlyReportAlerts = prefs.getBool(_kNotifReport) ?? true;
    notifyListeners();
  }

  Future<void> setDarkMode(bool dark) async {
    final next = dark ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == next) return;
    _themeMode = next;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeMode, dark ? 'dark' : 'light');
  }

  Future<void> setExpenseAlerts(bool value) async {
    _expenseAlerts = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotifExpense, value);
  }

  Future<void> setMealReminders(bool value) async {
    _mealReminders = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotifMeal, value);
  }

  Future<void> setSettlementAlerts(bool value) async {
    _settlementAlerts = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotifSettlement, value);
  }

  Future<void> setMonthlyReportAlerts(bool value) async {
    _monthlyReportAlerts = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotifReport, value);
  }
}
