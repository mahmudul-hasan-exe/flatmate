import '../../services/real_time_clock.dart';

/// Strict Bangla (০-৯) and English (0-9) numeric, BDT currency, meal, and date formatters.
/// Never mixes Bangla and English numerals, units, or month names.
class AppFormatters {
  AppFormatters._();

  static const List<String> _bnDigits = <String>[
    '০',
    '১',
    '২',
    '৩',
    '৪',
    '৫',
    '৬',
    '৭',
    '৮',
    '৯',
  ];

  static const List<String> _bnMonthsFull = <String>[
    'জানুয়ারি',
    'ফেব্রুয়ারি',
    'মার্চ',
    'এপ্রিল',
    'মে',
    'জুন',
    'জুলাই',
    'আগস্ট',
    'সেপ্টেম্বর',
    'অক্টোবর',
    'নভেম্বর',
    'ডিসেম্বর',
  ];

  static const List<String> _bnMonthsShort = <String>[
    'জানু',
    'ফেব্রু',
    'মার্চ',
    'এপ্রিল',
    'মে',
    'জুন',
    'জুলাই',
    'আগস্ট',
    'সেপ্টে',
    'অক্টো',
    'নভে',
    'ডিসে',
  ];

  static const List<String> _enMonthsFull = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _enMonthsShort = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _bnWeekdays = <String>[
    'সোম',
    'মঙ্গল',
    'বুধ',
    'বৃহঃ',
    'শুক্র',
    'শনি',
    'রবি',
  ];

  static const List<String> _enWeekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// Converts ASCII digits to Bengali digits when [isBangla] is true,
  /// or Bengali digits back to ASCII when [isBangla] is false.
  static String digits(String input, bool isBangla) {
    if (isBangla) {
      final buffer = StringBuffer();
      for (final codeUnit in input.codeUnits) {
        if (codeUnit >= 48 && codeUnit <= 57) {
          buffer.write(_bnDigits[codeUnit - 48]);
        } else {
          buffer.writeCharCode(codeUnit);
        }
      }
      return buffer.toString();
    } else {
      return toAsciiDigits(input);
    }
  }

  /// Normalizes user input (accepting both ০-৯ and 0-9) into parseable ASCII digits.
  static String toAsciiDigits(String input) {
    var result = input;
    for (var i = 0; i < 10; i++) {
      result = result.replaceAll(_bnDigits[i], '$i');
    }
    return result;
  }

  /// Normalizes phone input (including Bengali digits, spaces, dashes, and +880/880)
  /// into a canonical digit string for consistent Firestore lookup.
  static String normalizePhone(String raw) {
    var cleaned = toAsciiDigits(raw).replaceAll(RegExp(r'[\s\-\(\)]+'), '');
    if (cleaned.startsWith('+880') && cleaned.length >= 14) {
      cleaned = '0${cleaned.substring(4)}';
    } else if (cleaned.startsWith('880') && cleaned.length >= 13) {
      cleaned = '0${cleaned.substring(3)}';
    } else if (cleaned.startsWith('+')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned.replaceAll(RegExp(r'[^0-9]'), '');
  }

  /// Parses double from either Bengali or English numerals.
  static double? parseAmount(String raw) {
    final cleaned = toAsciiDigits(raw)
        .replaceAll(',', '')
        .replaceAll('৳', '')
        .replaceAll('BDT', '')
        .trim();
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  static String number(
    num value,
    bool isBangla, {
    int decimalDigits = 0,
  }) {
    final isNegative = value < 0;
    final absVal = value.abs();
    final fixed = absVal.toStringAsFixed(decimalDigits);
    final parts = fixed.split('.');
    final groupedInt = _groupSouthAsian(parts[0]);
    final joined = parts.length > 1 && decimalDigits > 0
        ? '$groupedInt.${parts[1]}'
        : groupedInt;
    final localized = digits(joined, isBangla);
    return isNegative ? '-$localized' : localized;
  }

  static String compactDecimal(double value, bool isBangla) {
    final rounded = (value * 100).round() / 100;
    final hasFraction = (rounded - rounded.truncateToDouble()).abs() >= 0.01;
    final decimals = hasFraction
        ? ((rounded * 10 - (rounded * 10).truncateToDouble()).abs() >= 0.01
            ? 2
            : 1)
        : 0;
    return number(rounded, isBangla, decimalDigits: decimals);
  }

  /// Formats BDT currency strictly in active language:
  /// Bangla: `৳ ১২,৪৫০` or `৳ ১২৪.৫`
  /// English: `BDT 12,450` or `BDT 124.5`
  static String currency(
    double amount,
    bool isBangla, {
    bool forceDecimals = false,
    bool showSign = false,
  }) {
    final isNeg = amount < -0.005;
    final isPos = amount > 0.005;
    final absAmount = amount.abs();
    final hasFraction =
        (absAmount - absAmount.roundToDouble()).abs() >= 0.05 || forceDecimals;
    final formattedNum = number(
      absAmount,
      isBangla,
      decimalDigits: hasFraction ? 1 : 0,
    );
    final core = isBangla ? '৳ $formattedNum' : 'BDT $formattedNum';
    if (isNeg) return '- $core';
    if (showSign && isPos) return '+ $core';
    return core;
  }

  static String meals(double count, bool isBangla, {bool withUnit = true}) {
    final numStr = compactDecimal(count, isBangla);
    if (!withUnit) return numStr;
    return isBangla ? '$numStr মিল' : '$numStr ${count == 1 ? 'meal' : 'meals'}';
  }

  static String membersCount(int count, bool isBangla) {
    final n = digits('$count', isBangla);
    return isBangla ? '$n জন সদস্য' : '$n ${count == 1 ? 'member' : 'members'}';
  }

  /// Formats `YYYY-MM` into `ডিসেম্বর ২০২৬` or `December 2026`.
  static String monthYear(String monthKey, bool isBangla, {bool short = false}) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return digits(monthKey, isBangla);
    final year = int.tryParse(parts[0]) ?? RealTimeClock.now().year;
    final month = (int.tryParse(parts[1]) ?? 1).clamp(1, 12);
    final mName = isBangla
        ? (short ? _bnMonthsShort[month - 1] : _bnMonthsFull[month - 1])
        : (short ? _enMonthsShort[month - 1] : _enMonthsFull[month - 1]);
    final yStr = digits('$year', isBangla);
    return '$mName $yStr';
  }

  static String date(DateTime dt, bool isBangla, {bool includeYear = true}) {
    final dayStr = digits('${dt.day}', isBangla);
    final mName =
        isBangla ? _bnMonthsShort[dt.month - 1] : _enMonthsShort[dt.month - 1];
    if (!includeYear) {
      return '$dayStr $mName';
    }
    final yStr = digits('${dt.year}', isBangla);
    return '$dayStr $mName $yStr';
  }

  static String weekdayShort(DateTime dt, bool isBangla) {
    final idx = (dt.weekday - 1).clamp(0, 6);
    return isBangla ? _bnWeekdays[idx] : _enWeekdays[idx];
  }

  static int daysSince(DateTime dt, [DateTime? anchor]) {
    final n = anchor ?? RealTimeClock.now();
    final start = DateTime(dt.year, dt.month, dt.day);
    final today = DateTime(n.year, n.month, n.day);
    final diff = today.difference(start).inDays;
    return diff < 0 ? 0 : diff;
  }

  static String daysAgoLabel(int days, bool isBangla) {
    if (days <= 0) {
      return isBangla ? 'আজ আনা হয়েছে' : 'Brought today';
    }
    if (isBangla) {
      return '${digits('$days', true)} দিন হয়েছে';
    }
    return '$days ${days == 1 ? 'day' : 'days'} ago';
  }

  static String timestamp(DateTime dt, bool isBangla) {
    final now = RealTimeClock.now();
    final isToday =
        now.year == dt.year && now.month == dt.month && now.day == dt.day;
    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = yesterday.year == dt.year &&
        yesterday.month == dt.month &&
        yesterday.day == dt.day;

    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minStr = dt.minute.toString().padLeft(2, '0');
    final timeDigits = digits('$hour12:$minStr', isBangla);
    final period = isBangla
        ? (dt.hour < 12 ? 'পূর্বাহ্ণ' : 'অপরাহ্ণ')
        : (dt.hour < 12 ? 'AM' : 'PM');
    final timePart = isBangla ? '$period $timeDigits' : '$timeDigits $period';

    if (isToday) {
      return isBangla ? 'আজ, $timePart' : 'Today, $timePart';
    }
    if (isYesterday) {
      return isBangla ? 'গতকাল, $timePart' : 'Yesterday, $timePart';
    }
    return '${date(dt, isBangla, includeYear: false)}, $timePart';
  }

  static String currentMonthKey([DateTime? date]) {
    final d = date ?? RealTimeClock.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}';
  }

  static List<String> recentMonthKeys({int count = 6, DateTime? anchor}) {
    final now = anchor ?? RealTimeClock.now();
    final list = <String>[];
    for (var i = 0; i < count; i++) {
      final dt = DateTime(now.year, now.month - i, 1);
      list.add('${dt.year}-${dt.month.toString().padLeft(2, '0')}');
    }
    return list;
  }

  static bool isNotificationWithinDays(
    DateTime createdAt, {
    int days = 7,
    DateTime? anchor,
  }) {
    final now = anchor ?? RealTimeClock.now();
    final cutoff = now.subtract(Duration(days: days));
    return !createdAt.isBefore(cutoff);
  }

  static bool isMonthRetained(
    String monthKey, {
    int count = 5,
    DateTime? anchor,
  }) {
    return recentMonthKeys(count: count, anchor: anchor).contains(monthKey);
  }

  static bool isMonthExpired(
    String monthKey, {
    int count = 5,
    DateTime? anchor,
  }) {
    if (!RegExp(r'^\d{4}-\d{2}$').hasMatch(monthKey)) return false;
    final keys = recentMonthKeys(count: count, anchor: anchor);
    if (keys.isEmpty) return false;
    return monthKey.compareTo(keys.last) < 0;
  }

  static String _groupSouthAsian(String intPart) {
    if (intPart.length <= 3) return intPart;
    final lastThree = intPart.substring(intPart.length - 3);
    var rest = intPart.substring(0, intPart.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) {
      groups.insert(0, rest);
    }
    return '${groups.join(',')},$lastThree';
  }
}
