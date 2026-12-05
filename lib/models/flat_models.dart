import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flatmate/core/icons/iconly.dart';

import '../core/l10n/app_strings.dart';
import '../core/l10n/formatters.dart';
import '../services/real_time_clock.dart';

class AppUser {
  final String uid;
  final String name;
  final String phone;
  final bool isManager;
  final String? activeFlatId;
  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    this.phone = '',
    this.isManager = false,
    this.activeFlatId,
    required this.createdAt,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      name: (data['name'] as String?)?.trim().isNotEmpty == true
          ? (data['name'] as String).trim()
          : 'FlatMate',
      phone: data['phone'] as String? ?? '',
      isManager: _parseBool(data['isManager']),
      activeFlatId: data['activeFlatId'] as String?,
      createdAt: _parseTimestamp(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'phone': phone,
        'isManager': isManager,
        'activeFlatId': activeFlatId,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  Map<String, dynamic> toLocalJson() => {
        'uid': uid,
        'name': name,
        'phone': phone,
        'isManager': isManager,
        'activeFlatId': activeFlatId,
        'createdAtMs': createdAt.millisecondsSinceEpoch,
      };

  factory AppUser.fromLocalJson(Map<String, dynamic> data) {
    final rawName = (data['name'] as String?)?.trim() ?? '';
    final ms = (data['createdAtMs'] as num?)?.toInt();
    return AppUser(
      uid: data['uid'] as String? ?? '',
      name: rawName.isNotEmpty ? rawName : 'FlatMate',
      phone: data['phone'] as String? ?? '',
      isManager: _parseBool(data['isManager']),
      activeFlatId: data['activeFlatId'] as String?,
      createdAt: ms != null
          ? DateTime.fromMillisecondsSinceEpoch(ms)
          : RealTimeClock.now(),
    );
  }

  AppUser copyWith({
    String? name,
    String? phone,
    bool? isManager,
    String? activeFlatId,
    bool clearFlat = false,
  }) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      isManager: isManager ?? this.isManager,
      activeFlatId: clearFlat ? null : (activeFlatId ?? this.activeFlatId),
      createdAt: createdAt,
    );
  }
}

class FlatMember {
  final String uid;
  final String name;
  final String phone;
  final bool isManager;
  final DateTime joinedAt;

  const FlatMember({
    required this.uid,
    required this.name,
    this.phone = '',
    this.isManager = false,
    required this.joinedAt,
  });

  factory FlatMember.fromMap(Map<String, dynamic> map) {
    return FlatMember(
      uid: map['uid'] as String? ?? '',
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      isManager: _parseBool(map['isManager']),
      joinedAt: _parseTimestamp(map['joinedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'phone': phone,
        'isManager': isManager,
        'joinedAt': Timestamp.fromDate(joinedAt),
      };
}

class FlatModel {
  final String id;
  final String name;
  final String address;
  final String inviteCode;
  final double baseRent;
  final String createdBy;
  final List<String> memberIds;
  final List<FlatMember> members;
  final DateTime createdAt;
  final DateTime? gasCylinderDate;

  const FlatModel({
    required this.id,
    required this.name,
    required this.address,
    required this.inviteCode,
    required this.baseRent,
    required this.createdBy,
    required this.memberIds,
    required this.members,
    required this.createdAt,
    this.gasCylinderDate,
  });

  factory FlatModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawMembers = data['members'] as List<dynamic>? ?? const [];
    final members = rawMembers
        .whereType<Map<String, dynamic>>()
        .map(FlatMember.fromMap)
        .toList();
    final rawIds = data['memberIds'] as List<dynamic>? ?? const [];
    return FlatModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      address: data['address'] as String? ?? '',
      inviteCode: data['inviteCode'] as String? ?? '',
      baseRent: (data['baseRent'] as num?)?.toDouble() ?? 0,
      createdBy: data['createdBy'] as String? ?? '',
      memberIds: rawIds.map((e) => '$e').toList(),
      members: members,
      createdAt: _parseTimestamp(data['createdAt']),
      gasCylinderDate: data['gasCylinderDate'] != null
          ? _parseTimestamp(data['gasCylinderDate'])
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'address': address,
        'inviteCode': inviteCode,
        'baseRent': baseRent,
        'createdBy': createdBy,
        'memberIds': memberIds,
        'members': members.map((m) => m.toMap()).toList(),
        'createdAt': Timestamp.fromDate(createdAt),
        if (gasCylinderDate != null)
          'gasCylinderDate': Timestamp.fromDate(gasCylinderDate!),
      };

  FlatMember? memberById(String uid) {
    for (final m in members) {
      if (m.uid == uid) return m;
    }
    return null;
  }
}

enum ExpenseCategory {
  foodMoney,
  grocery,
  rent,
  electricity,
  gas,
  gasCylinder,
  water,
  internet,
  maid,
  service,
  household;

  bool get isFoodMoney => this == ExpenseCategory.foodMoney;

  bool get isMealPool => this == ExpenseCategory.grocery;

  bool get isFoodSection =>
      this == ExpenseCategory.foodMoney || this == ExpenseCategory.grocery;

  bool get isBill =>
      this == ExpenseCategory.rent ||
      this == ExpenseCategory.electricity ||
      this == ExpenseCategory.gas ||
      this == ExpenseCategory.gasCylinder ||
      this == ExpenseCategory.water ||
      this == ExpenseCategory.internet ||
      this == ExpenseCategory.maid ||
      this == ExpenseCategory.service;

  String label(AppStrings s) {
    switch (this) {
      case ExpenseCategory.foodMoney:
        return s.catFoodMoney;
      case ExpenseCategory.grocery:
        return s.catGrocery;
      case ExpenseCategory.rent:
        return s.catRent;
      case ExpenseCategory.electricity:
        return s.catElectricity;
      case ExpenseCategory.gas:
        return s.catGas;
      case ExpenseCategory.gasCylinder:
        return s.catGasCylinder;
      case ExpenseCategory.water:
        return s.catWater;
      case ExpenseCategory.internet:
        return s.catInternet;
      case ExpenseCategory.maid:
        return s.catMaid;
      case ExpenseCategory.service:
        return s.catService;
      case ExpenseCategory.household:
        return s.catHousehold;
    }
  }

  IconData get icon {
    switch (this) {
      case ExpenseCategory.foodMoney:
        return IconlyLight.wallet;
      case ExpenseCategory.grocery:
        return IconlyLight.bag;
      case ExpenseCategory.rent:
        return IconlyLight.home;
      case ExpenseCategory.electricity:
        return IconlyLight.activity;
      case ExpenseCategory.gas:
        return IconlyLight.chart;
      case ExpenseCategory.gasCylinder:
        return IconlyLight.chart;
      case ExpenseCategory.water:
        return IconlyLight.filter_2;
      case ExpenseCategory.internet:
        return IconlyLight.discovery;
      case ExpenseCategory.maid:
        return IconlyLight.user;
      case ExpenseCategory.service:
        return IconlyLight.shield_done;
      case ExpenseCategory.household:
        return IconlyLight.category;
    }
  }

  static ExpenseCategory fromKey(String? key) {
    for (final c in ExpenseCategory.values) {
      if (c.name == key) return c;
    }
    return ExpenseCategory.grocery;
  }
}

class ExpenseModel {
  final String id;
  final String flatId;
  final String monthKey;
  final String title;
  final ExpenseCategory category;
  final double amount;
  final String paidByUid;
  final String paidByName;
  final List<String> splitAmongUids;
  final String note;
  final DateTime date;
  final DateTime createdAt;

  const ExpenseModel({
    required this.id,
    required this.flatId,
    required this.monthKey,
    required this.title,
    required this.category,
    required this.amount,
    required this.paidByUid,
    required this.paidByName,
    required this.splitAmongUids,
    this.note = '',
    required this.date,
    required this.createdAt,
  });

  factory ExpenseModel.fromFirestore(String flatId, DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final splitRaw = data['splitAmongUids'] as List<dynamic>? ?? const [];
    return ExpenseModel(
      id: doc.id,
      flatId: flatId,
      monthKey: data['monthKey'] as String? ?? AppFormatters.currentMonthKey(),
      title: data['title'] as String? ?? '',
      category: ExpenseCategory.fromKey(data['category'] as String?),
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      paidByUid: data['paidByUid'] as String? ?? '',
      paidByName: data['paidByName'] as String? ?? '',
      splitAmongUids: splitRaw.map((e) => '$e').toList(),
      note: data['note'] as String? ?? '',
      date: _parseTimestamp(data['date']),
      createdAt: _parseTimestamp(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'monthKey': monthKey,
        'title': title,
        'category': category.name,
        'amount': amount,
        'paidByUid': paidByUid,
        'paidByName': paidByName,
        'splitAmongUids': splitAmongUids,
        'note': note,
        'date': Timestamp.fromDate(date),
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

enum NotificationType {
  expense,
  member;

  static NotificationType fromKey(String? key) {
    for (final t in NotificationType.values) {
      if (t.name == key) return t;
    }
    return NotificationType.expense;
  }
}

/// Semantic notification model that renders strictly in the active language.
class FlatNotificationModel {
  final String id;
  final String flatId;
  final NotificationType type;
  final String actorUid;
  final String actorName;
  final String categoryKey;
  final double amount;
  final List<String> readByUids;
  final DateTime createdAt;

  const FlatNotificationModel({
    required this.id,
    required this.flatId,
    required this.type,
    required this.actorUid,
    required this.actorName,
    this.categoryKey = '',
    this.amount = 0,
    required this.readByUids,
    required this.createdAt,
  });

  bool isUnreadFor(String uid) => !readByUids.contains(uid);

  String title(AppStrings s) {
    switch (type) {
      case NotificationType.expense:
        final cat = ExpenseCategory.fromKey(categoryKey).label(s);
        return s.isBangla ? 'নতুন খরচ: $cat' : 'New expense: $cat';
      case NotificationType.member:
        return s.isBangla ? 'নতুন সদস্য যুক্ত হয়েছেন' : 'New flatmate joined';
    }
  }

  String body(AppStrings s) {
    final amt = AppFormatters.currency(amount, s.isBangla);
    switch (type) {
      case NotificationType.expense:
        if (categoryKey == ExpenseCategory.grocery.name) {
          return s.isBangla
              ? '$actorName বাজার করেছেন $amt'
              : '$actorName shopped $amt';
        }
        return s.isBangla
            ? '$actorName পরিশোধ করেছেন $amt'
            : '$actorName paid $amt';
      case NotificationType.member:
        return s.isBangla
            ? '$actorName ফ্ল্যাটে যুক্ত হয়েছেন'
            : '$actorName joined the flat workspace';
    }
  }

  IconData get icon {
    switch (type) {
      case NotificationType.expense:
        return IconlyLight.wallet;
      case NotificationType.member:
        return IconlyLight.add_user;
    }
  }

  factory FlatNotificationModel.fromFirestore(
    String flatId,
    DocumentSnapshot doc,
  ) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawRead = data['readByUids'] as List<dynamic>? ?? const [];
    return FlatNotificationModel(
      id: doc.id,
      flatId: flatId,
      type: NotificationType.fromKey(data['type'] as String?),
      actorUid: data['actorUid'] as String? ?? '',
      actorName: data['actorName'] as String? ?? '',
      categoryKey: data['categoryKey'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      readByUids: rawRead.map((e) => '$e').toList(),
      createdAt: _parseTimestamp(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'type': type.name,
        'actorUid': actorUid,
        'actorName': actorName,
        'categoryKey': categoryKey,
        'amount': amount,
        'readByUids': readByUids,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

DateTime _parseTimestamp(dynamic raw) {
  if (raw is Timestamp) return raw.toDate();
  if (raw is DateTime) return raw;
  if (raw is String) return DateTime.tryParse(raw) ?? RealTimeClock.now();
  return RealTimeClock.now();
}

bool _parseBool(dynamic raw) {
  if (raw is bool) return raw;
  if (raw is String) return raw.trim().toLowerCase() == 'true';
  if (raw is num) return raw != 0;
  return false;
}
