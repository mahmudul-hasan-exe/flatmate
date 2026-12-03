import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/l10n/formatters.dart';
import '../models/flat_models.dart';
import 'real_time_clock.dart';

class FlatAuthException implements Exception {
  final String code;
  const FlatAuthException(this.code);

  @override
  String toString() => 'FlatAuthException($code)';
}

class FirebaseRepository {
  final FirebaseFirestore _db;

  FirebaseRepository({
    FirebaseFirestore? firestore,
  }) : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _flats =>
      _db.collection('flats');

  // ---------------------------------------------------------------------------
  // Firestore-Managed Authentication & User Profile (Phone + Password)
  // ---------------------------------------------------------------------------

  Future<AppUser?> getUserById(String uid, {bool preferCache = false}) async {
    if (preferCache) {
      try {
        final cached = await _users
            .doc(uid)
            .get(const GetOptions(source: Source.cache));
        if (cached.exists && cached.data() != null) {
          return AppUser.fromMap(cached.id, cached.data()!);
        }
      } catch (_) {}
    }
    final doc = await _users.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return AppUser.fromMap(doc.id, doc.data()!);
  }

  Future<AppUser?> _findUserByPhone(String normalizedPhone) async {
    if (normalizedPhone.length < 6) return null;
    try {
      final doc = await _users.doc(normalizedPhone).get();
      if (doc.exists && doc.data() != null) {
        return AppUser.fromMap(doc.id, doc.data()!);
      }
      final query = await _users
          .where('phone', isEqualTo: normalizedPhone)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) {
        final d = query.docs.first;
        return AppUser.fromMap(d.id, d.data());
      }
    } catch (_) {}
    return null;
  }

  Future<AppUser> signInWithPhone({
    required String phone,
    required String password,
  }) async {
    final normalized = AppFormatters.normalizePhone(phone);
    if (normalized.length < 6) {
      throw const FlatAuthException('invalid-phone');
    }

    var doc = await _users.doc(normalized).get();
    if (!doc.exists || doc.data() == null) {
      final query = await _users
          .where('phone', isEqualTo: normalized)
          .limit(1)
          .get();
      if (query.docs.isEmpty) {
        throw const FlatAuthException('user-not-found');
      }
      final qDoc = query.docs.first;
      final data = qDoc.data();
      final storedPassword = data['password'] as String? ?? '';
      if (storedPassword != password) {
        throw const FlatAuthException('wrong-password');
      }
      return AppUser.fromMap(qDoc.id, data);
    }

    final data = doc.data()!;
    final storedPassword = data['password'] as String? ?? '';
    if (storedPassword != password) {
      throw const FlatAuthException('wrong-password');
    }
    return AppUser.fromMap(doc.id, data);
  }

  Future<AppUser> registerWithPhone({
    required String name,
    required String phone,
    required String password,
  }) async {
    final normalized = AppFormatters.normalizePhone(phone);
    if (normalized.length < 6) {
      throw const FlatAuthException('invalid-phone');
    }

    final existingById = await _users.doc(normalized).get();
    if (existingById.exists) {
      throw const FlatAuthException('phone-already-in-use');
    }
    final existingByField = await _users
        .where('phone', isEqualTo: normalized)
        .limit(1)
        .get();
    if (existingByField.docs.isNotEmpty) {
      throw const FlatAuthException('phone-already-in-use');
    }

    final now = RealTimeClock.now();
    final trimmedName = name.trim();
    await _users.doc(normalized).set({
      'name': trimmedName,
      'phone': normalized,
      'password': password,
      'isManager': false,
      'activeFlatId': null,
      'createdAt': Timestamp.fromDate(now),
    });

    return AppUser(
      uid: normalized,
      name: trimmedName,
      phone: normalized,
      isManager: false,
      createdAt: now,
    );
  }

  Stream<AppUser?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return AppUser.fromMap(snap.id, snap.data()!);
    });
  }

  Future<List<AppUser>> getAllUsers() async {
    final snap = await _users.get();
    final list = snap.docs
        .map((d) => AppUser.fromMap(d.id, d.data()))
        .toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Stream<List<AppUser>> watchAllUsers() {
    return _users.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AppUser.fromMap(d.id, d.data()))
          .toList();
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return list;
    });
  }

  Future<void> transferSoleManager({
    required String newManagerUid,
    required List<AppUser> allUsers,
    String? activeFlatId,
  }) async {
    final batch = _db.batch();
    var hasBatchWrites = false;

    for (final u in allUsers) {
      final shouldBeManager = u.uid == newManagerUid;
      if (u.isManager != shouldBeManager) {
        batch.set(
          _users.doc(u.uid),
          {'isManager': shouldBeManager},
          SetOptions(merge: true),
        );
        hasBatchWrites = true;
      }
    }

    if (!allUsers.any((u) => u.uid == newManagerUid) &&
        !newManagerUid.startsWith('member_')) {
      batch.set(
        _users.doc(newManagerUid),
        {'isManager': true},
        SetOptions(merge: true),
      );
      hasBatchWrites = true;
    }

    if (hasBatchWrites) {
      await batch.commit();
    }

    if (activeFlatId != null && activeFlatId.isNotEmpty) {
      final flatSnap = await _flats.doc(activeFlatId).get();
      if (flatSnap.exists) {
        final flat = FlatModel.fromFirestore(flatSnap);
        var changed = false;
        final updatedMembers = flat.members.map((m) {
          final shouldBeManager = m.uid == newManagerUid;
          if (m.isManager == shouldBeManager) return m;
          changed = true;
          return FlatMember(
            uid: m.uid,
            name: m.name,
            phone: m.phone,
            isManager: shouldBeManager,
            joinedAt: m.joinedAt,
          );
        }).toList();
        if (changed) {
          await _flats.doc(activeFlatId).update({
            'members': updatedMembers.map((m) => m.toMap()).toList(),
          });
        }
      }
    }
  }

  Future<void> setUserManager({
    required String targetUid,
    required bool isManager,
    String? activeFlatId,
  }) async {
    await _users.doc(targetUid).set(
      {'isManager': isManager},
      SetOptions(merge: true),
    );
    if (activeFlatId != null && activeFlatId.isNotEmpty) {
      await syncMemberManagerFlag(
        flatId: activeFlatId,
        uid: targetUid,
        isManager: isManager,
      );
    }
  }

  Future<void> syncMemberManagerFlag({
    required String flatId,
    required String uid,
    required bool isManager,
  }) async {
    final flatSnap = await _flats.doc(flatId).get();
    if (!flatSnap.exists) return;
    final flat = FlatModel.fromFirestore(flatSnap);
    var changed = false;
    final updatedMembers = flat.members.map((m) {
      if (m.uid == uid && m.isManager != isManager) {
        changed = true;
        return FlatMember(
          uid: m.uid,
          name: m.name,
          phone: m.phone,
          isManager: isManager,
          joinedAt: m.joinedAt,
        );
      }
      return m;
    }).toList();
    if (changed) {
      await _flats.doc(flatId).update({
        'members': updatedMembers.map((m) => m.toMap()).toList(),
      });
    }
  }

  Future<void> updateProfile({
    required String uid,
    required String name,
    required String phone,
    String? activeFlatId,
  }) async {
    final normalized = AppFormatters.normalizePhone(phone);
    final savedPhone = normalized.isNotEmpty ? normalized : phone.trim();
    await _users.doc(uid).set(
      {
        'name': name.trim(),
        'phone': savedPhone,
      },
      SetOptions(merge: true),
    );

    if (activeFlatId != null) {
      final flatSnap = await _flats.doc(activeFlatId).get();
      if (flatSnap.exists) {
        final flat = FlatModel.fromFirestore(flatSnap);
        final updatedMembers = flat.members.map((m) {
          if (m.uid == uid) {
            return FlatMember(
              uid: m.uid,
              name: name.trim(),
              phone: savedPhone,
              isManager: m.isManager,
              joinedAt: m.joinedAt,
            );
          }
          return m;
        }).toList();
        await _flats.doc(activeFlatId).update({
          'members': updatedMembers.map((m) => m.toMap()).toList(),
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Flat Creation, Invite-Code Joining & Roommate Management
  // ---------------------------------------------------------------------------

  Future<FlatModel> createFlat({
    required AppUser user,
    required String flatName,
    required String address,
    required double baseRent,
  }) async {
    final code = _generateInviteCode();
    final now = RealTimeClock.now();
    final flatRef = _flats.doc();

    final creatorMember = FlatMember(
      uid: user.uid,
      name: user.name,
      phone: user.phone,
      isManager: user.isManager,
      joinedAt: now,
    );

    final members = <FlatMember>[creatorMember];
    final memberIds = <String>[user.uid];

    final flat = FlatModel(
      id: flatRef.id,
      name: flatName.trim(),
      address: address.trim(),
      inviteCode: code,
      baseRent: baseRent,
      createdBy: user.uid,
      memberIds: memberIds,
      members: members,
      createdAt: now,
    );

    await flatRef.set(flat.toMap());
    await _users.doc(user.uid).set(
      {'activeFlatId': flat.id},
      SetOptions(merge: true),
    );

    return flat;
  }

  Future<FlatModel?> joinFlatByCode({
    required AppUser user,
    required String inviteCode,
  }) async {
    final normalized =
        AppFormatters.toAsciiDigits(inviteCode).trim().toUpperCase();
    final query = await _flats
        .where('inviteCode', isEqualTo: normalized)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    final doc = query.docs.first;
    final flat = FlatModel.fromFirestore(doc);

    final updatedMemberIds = List<String>.from(flat.memberIds);
    final updatedMembers = List<FlatMember>.from(flat.members);
    final userNormPhone = AppFormatters.normalizePhone(user.phone);
    var changed = false;

    if (!updatedMemberIds.contains(user.uid)) {
      final placeholderIdx = userNormPhone.length >= 6
          ? updatedMembers.indexWhere(
              (m) =>
                  m.uid.startsWith('member_') &&
                  AppFormatters.normalizePhone(m.phone) == userNormPhone,
            )
          : -1;
      if (placeholderIdx >= 0) {
        final placeholder = updatedMembers[placeholderIdx];
        updatedMembers[placeholderIdx] = FlatMember(
          uid: user.uid,
          name: placeholder.name.isNotEmpty ? placeholder.name : user.name,
          phone: userNormPhone,
          isManager: placeholder.isManager || user.isManager,
          joinedAt: placeholder.joinedAt,
        );
        final idIdx = updatedMemberIds.indexOf(placeholder.uid);
        if (idIdx >= 0) {
          updatedMemberIds[idIdx] = user.uid;
        } else {
          updatedMemberIds.add(user.uid);
        }
        changed = true;
      } else {
        updatedMemberIds.add(user.uid);
        updatedMembers.add(
          FlatMember(
            uid: user.uid,
            name: user.name,
            phone: userNormPhone.isNotEmpty ? userNormPhone : user.phone,
            isManager: user.isManager,
            joinedAt: RealTimeClock.now(),
          ),
        );
        changed = true;
      }
    }

    if (changed) {
      await _flats.doc(flat.id).update({
        'memberIds': updatedMemberIds,
        'members': updatedMembers.map((m) => m.toMap()).toList(),
      });

      await _addNotification(
        flatId: flat.id,
        type: NotificationType.member,
        actorUid: user.uid,
        actorName: user.name,
      );
    }

    await _users.doc(user.uid).set(
      {'activeFlatId': flat.id},
      SetOptions(merge: true),
    );

    final refreshed = await _flats.doc(flat.id).get();
    return FlatModel.fromFirestore(refreshed);
  }

  Future<void> addRoommateToFlat({
    required FlatModel flat,
    required String name,
    required String phone,
    required AppUser actor,
  }) async {
    final normalizedPhone = AppFormatters.normalizePhone(phone);
    final savedPhone =
        normalizedPhone.isNotEmpty ? normalizedPhone : phone.trim();
    final existingUser = await _findUserByPhone(normalizedPhone);

    final memberUid = existingUser?.uid ??
        'member_${RealTimeClock.now().millisecondsSinceEpoch}';

    final alreadyInFlat = flat.memberIds.contains(memberUid) ||
        (normalizedPhone.length >= 6 &&
            flat.members.any(
              (m) => AppFormatters.normalizePhone(m.phone) == normalizedPhone,
            ));

    if (!alreadyInFlat) {
      final newMember = FlatMember(
        uid: memberUid,
        name: name.trim(),
        phone: savedPhone,
        isManager: existingUser?.isManager ?? false,
        joinedAt: RealTimeClock.now(),
      );
      final updatedMembers = [...flat.members, newMember];
      final updatedIds = [...flat.memberIds, memberUid];

      await _flats.doc(flat.id).update({
        'memberIds': updatedIds,
        'members': updatedMembers.map((m) => m.toMap()).toList(),
      });

      await _addNotification(
        flatId: flat.id,
        type: NotificationType.member,
        actorUid: actor.uid,
        actorName: newMember.name,
      );
    }

    if (existingUser != null) {
      try {
        await _users.doc(existingUser.uid).set(
          {'activeFlatId': flat.id},
          SetOptions(merge: true),
        );
      } catch (_) {}
    }
  }

  /// Resolves the flat a user belongs to via activeFlatId, memberIds, or
  /// matching normalized phone number (and links placeholder member records).
  Future<FlatModel?> resolveFlatForUser(
    AppUser user, {
    bool preferCache = false,
  }) async {
    final activeId = user.activeFlatId;
    if (activeId != null && activeId.isNotEmpty) {
      try {
        final direct = await getFlatById(activeId, preferCache: preferCache);
        if (direct != null) return direct;
      } catch (_) {}
      if (preferCache) {
        try {
          final direct = await getFlatById(activeId, preferCache: false);
          if (direct != null) return direct;
        } catch (_) {}
      }
    }

    Future<FlatModel?> queryByMemberUid({required bool cacheOnly}) async {
      final snap = cacheOnly
          ? await _flats
              .where('memberIds', arrayContains: user.uid)
              .limit(1)
              .get(const GetOptions(source: Source.cache))
          : await _flats
              .where('memberIds', arrayContains: user.uid)
              .limit(1)
              .get();
      if (snap.docs.isEmpty) return null;
      return FlatModel.fromFirestore(snap.docs.first);
    }

    FlatModel? byUid;
    if (preferCache) {
      try {
        byUid = await queryByMemberUid(cacheOnly: true);
      } catch (_) {}
    }
    if (byUid == null) {
      try {
        byUid = await queryByMemberUid(cacheOnly: false);
      } catch (_) {}
    }
    if (byUid == null && !preferCache) {
      try {
        byUid = await queryByMemberUid(cacheOnly: true);
      } catch (_) {}
    }

    if (byUid != null) {
      try {
        await _users.doc(user.uid).set(
          {'activeFlatId': byUid.id},
          SetOptions(merge: true),
        );
      } catch (_) {}
      return byUid;
    }

    final normPhone = AppFormatters.normalizePhone(user.phone);
    if (normPhone.length < 6) return null;

    Future<List<FlatModel>> fetchAllFlats({required bool cacheOnly}) async {
      final snap = cacheOnly
          ? await _flats.get(const GetOptions(source: Source.cache))
          : await _flats.get();
      return snap.docs.map(FlatModel.fromFirestore).toList();
    }

    var candidates = const <FlatModel>[];
    if (preferCache) {
      try {
        candidates = await fetchAllFlats(cacheOnly: true);
      } catch (_) {}
    }
    if (candidates.isEmpty) {
      try {
        candidates = await fetchAllFlats(cacheOnly: false);
      } catch (_) {}
    }
    if (candidates.isEmpty && !preferCache) {
      try {
        candidates = await fetchAllFlats(cacheOnly: true);
      } catch (_) {}
    }

    for (final flat in candidates) {
      final matchIdx = flat.members.indexWhere(
        (m) => AppFormatters.normalizePhone(m.phone) == normPhone,
      );
      if (matchIdx < 0) continue;

      final matchedMember = flat.members[matchIdx];
      var resolvedFlat = flat;

      if (!flat.memberIds.contains(user.uid)) {
        final updatedMembers = List<FlatMember>.from(flat.members);
        final updatedIds = List<String>.from(flat.memberIds);

        if (matchedMember.uid.startsWith('member_')) {
          updatedMembers[matchIdx] = FlatMember(
            uid: user.uid,
            name: matchedMember.name.isNotEmpty
                ? matchedMember.name
                : user.name,
            phone: normPhone,
            isManager: matchedMember.isManager || user.isManager,
            joinedAt: matchedMember.joinedAt,
          );
          final idIdx = updatedIds.indexOf(matchedMember.uid);
          if (idIdx >= 0) {
            updatedIds[idIdx] = user.uid;
          } else {
            updatedIds.add(user.uid);
          }
          try {
            await _migratePlaceholderMemberReferences(
              flatId: flat.id,
              oldUid: matchedMember.uid,
              newUid: user.uid,
              newName: updatedMembers[matchIdx].name,
            );
          } catch (_) {}
        } else {
          updatedMembers.add(
            FlatMember(
              uid: user.uid,
              name: user.name,
              phone: normPhone,
              isManager: user.isManager,
              joinedAt: RealTimeClock.now(),
            ),
          );
          updatedIds.add(user.uid);
        }

        try {
          await _flats.doc(flat.id).update({
            'memberIds': updatedIds,
            'members': updatedMembers.map((m) => m.toMap()).toList(),
          });
          resolvedFlat = FlatModel(
            id: flat.id,
            name: flat.name,
            address: flat.address,
            inviteCode: flat.inviteCode,
            baseRent: flat.baseRent,
            createdBy: flat.createdBy,
            memberIds: updatedIds,
            members: updatedMembers,
            createdAt: flat.createdAt,
            gasCylinderDate: flat.gasCylinderDate,
          );
        } catch (_) {}
      }

      try {
        final updates = <String, dynamic>{'activeFlatId': resolvedFlat.id};
        if (matchedMember.isManager && !user.isManager) {
          updates['isManager'] = true;
        }
        await _users.doc(user.uid).set(updates, SetOptions(merge: true));
      } catch (_) {}

      return resolvedFlat;
    }

    return null;
  }

  Future<void> _migratePlaceholderMemberReferences({
    required String flatId,
    required String oldUid,
    required String newUid,
    required String newName,
  }) async {
    final flatDoc = _flats.doc(flatId);
    final batch = _db.batch();
    var hasWrites = false;

    final expensesSnap = await flatDoc.collection('expenses').get();
    for (final doc in expensesSnap.docs) {
      final data = doc.data();
      final updates = <String, dynamic>{};
      if (data['paidByUid'] == oldUid) {
        updates['paidByUid'] = newUid;
        updates['paidByName'] = newName;
      }
      final splitRaw = data['splitAmongUids'] as List<dynamic>? ?? const [];
      if (splitRaw.contains(oldUid)) {
        updates['splitAmongUids'] = splitRaw
            .map((e) => e == oldUid ? newUid : '$e')
            .toSet()
            .toList();
      }
      if (updates.isNotEmpty) {
        batch.update(doc.reference, updates);
        hasWrites = true;
      }
    }

    final settlementsSnap = await flatDoc.collection('settlements').get();
    for (final doc in settlementsSnap.docs) {
      final data = doc.data();
      final updates = <String, dynamic>{};
      if (data['fromUid'] == oldUid) {
        updates['fromUid'] = newUid;
        updates['fromName'] = newName;
      }
      if (data['toUid'] == oldUid) {
        updates['toUid'] = newUid;
        updates['toName'] = newName;
      }
      if (updates.isNotEmpty) {
        batch.update(doc.reference, updates);
        hasWrites = true;
      }
    }

    if (hasWrites) {
      await batch.commit();
    }
  }

  Future<void> leaveActiveFlat(String uid) async {
    await _users.doc(uid).set(
      {'activeFlatId': null},
      SetOptions(merge: true),
    );
  }

  Future<FlatModel?> getFlatById(
    String flatId, {
    bool preferCache = false,
  }) async {
    if (preferCache) {
      try {
        final cached = await _flats
            .doc(flatId)
            .get(const GetOptions(source: Source.cache));
        if (cached.exists && cached.data() != null) {
          return FlatModel.fromFirestore(cached);
        }
      } catch (_) {}
    }
    final doc = await _flats.doc(flatId).get();
    if (!doc.exists || doc.data() == null) return null;
    return FlatModel.fromFirestore(doc);
  }

  Stream<FlatModel?> watchFlat(String flatId) {
    return _flats.doc(flatId).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return FlatModel.fromFirestore(snap);
    });
  }

  Future<void> updateSupplyDate({
    required String flatId,
    DateTime? gasCylinderDate,
    bool updateGas = false,
  }) async {
    if (!updateGas) return;
    await _flats.doc(flatId).update({
      'gasCylinderDate':
          gasCylinderDate != null ? Timestamp.fromDate(gasCylinderDate) : null,
    });
  }

  // ---------------------------------------------------------------------------
  // Expenses (Rent, Utilities, Groceries, Household)
  // ---------------------------------------------------------------------------

  Stream<List<ExpenseModel>> watchExpenses(String flatId) {
    return _flats
        .doc(flatId)
        .collection('expenses')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => ExpenseModel.fromFirestore(flatId, d))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  Future<void> addExpense({
    required String flatId,
    required ExpenseModel expense,
    required bool createNotification,
  }) async {
    await _flats
        .doc(flatId)
        .collection('expenses')
        .add(expense.toMap());

    if (createNotification) {
      await _addNotification(
        flatId: flatId,
        type: NotificationType.expense,
        actorUid: expense.paidByUid,
        actorName: expense.paidByName,
        categoryKey: expense.category.name,
        amount: expense.amount,
      );
    }
  }

  Future<void> deleteExpense({
    required String flatId,
    required String expenseId,
  }) async {
    await _flats.doc(flatId).collection('expenses').doc(expenseId).delete();
  }

  // ---------------------------------------------------------------------------
  // Daily Meals
  // ---------------------------------------------------------------------------

  Stream<List<MealEntryModel>> watchMeals(String flatId) {
    return _flats.doc(flatId).collection('meals').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => MealEntryModel.fromFirestore(flatId, d))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  Stream<List<FoodLogModel>> watchFoodLogs(String flatId) {
    return _flats.doc(flatId).collection('foodLogs').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => FoodLogModel.fromFirestore(flatId, d))
          .toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  Future<void> saveFoodLog({
    required String flatId,
    required FoodLogModel log,
    AppUser? actor,
    bool createNotification = false,
  }) async {
    final docId = '${log.dateKey}_${log.memberUid}';
    await _flats
        .doc(flatId)
        .collection('foodLogs')
        .doc(docId)
        .set(log.toMap());
    if (createNotification && actor != null && log.hasAnyEntry) {
      await _addNotification(
        flatId: flatId,
        type: NotificationType.meal,
        actorUid: actor.uid,
        actorName: actor.name,
      );
    }
  }

  Future<void> saveDailyMealsBatch({
    required String flatId,
    required List<MealEntryModel> entries,
    required AppUser actor,
    required bool createNotification,
  }) async {
    final batch = _db.batch();
    var totalLogged = 0.0;
    for (final entry in entries) {
      final docId = '${entry.dateKey}_${entry.memberUid}';
      final ref = _flats.doc(flatId).collection('meals').doc(docId);
      batch.set(ref, entry.toMap());
      totalLogged += entry.totalMeals;
    }
    await batch.commit();

    if (createNotification && totalLogged > 0) {
      await _addNotification(
        flatId: flatId,
        type: NotificationType.meal,
        actorUid: actor.uid,
        actorName: actor.name,
        mealCount: totalLogged,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Settlements & Payment History
  // ---------------------------------------------------------------------------

  Stream<List<SettlementModel>> watchSettlements(String flatId) {
    return _flats
        .doc(flatId)
        .collection('settlements')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => SettlementModel.fromFirestore(flatId, d))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  Future<void> addSettlement({
    required String flatId,
    required SettlementModel settlement,
    required bool createNotification,
  }) async {
    await _flats
        .doc(flatId)
        .collection('settlements')
        .add(settlement.toMap());

    if (createNotification) {
      await _addNotification(
        flatId: flatId,
        type: NotificationType.settlement,
        actorUid: settlement.fromUid,
        actorName: settlement.fromName,
        targetName: settlement.toName,
        amount: settlement.amount,
      );
    }
  }

  Future<void> deleteSettlement({
    required String flatId,
    required String settlementId,
  }) async {
    await _flats
        .doc(flatId)
        .collection('settlements')
        .doc(settlementId)
        .delete();
  }

  // ---------------------------------------------------------------------------
  // Notifications
  // ---------------------------------------------------------------------------

  Stream<List<FlatNotificationModel>> watchNotifications(String flatId) {
    return _flats
        .doc(flatId)
        .collection('notifications')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => FlatNotificationModel.fromFirestore(flatId, d))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> markAllNotificationsRead({
    required String flatId,
    required String uid,
    required List<FlatNotificationModel> unread,
  }) async {
    if (unread.isEmpty) return;
    final batch = _db.batch();
    for (final n in unread) {
      final ref = _flats.doc(flatId).collection('notifications').doc(n.id);
      batch.update(ref, {
        'readByUids': FieldValue.arrayUnion([uid]),
      });
    }
    await batch.commit();
  }

  Future<void> markNotificationRead({
    required String flatId,
    required String notificationId,
    required String uid,
  }) async {
    await _flats
        .doc(flatId)
        .collection('notifications')
        .doc(notificationId)
        .update({
      'readByUids': FieldValue.arrayUnion([uid]),
    });
  }

  /// Deletes specific documents from a flat subcollection in batches of 400.
  Future<void> deleteSubcollectionDocs({
    required String flatId,
    required String subcollection,
    required List<String> docIds,
  }) async {
    if (flatId.isEmpty || docIds.isEmpty) return;
    const chunkSize = 400;
    final colRef = _flats.doc(flatId).collection(subcollection);
    for (var i = 0; i < docIds.length; i += chunkSize) {
      final end =
          (i + chunkSize) > docIds.length ? docIds.length : i + chunkSize;
      final batch = _db.batch();
      for (final id in docIds.sublist(i, end)) {
        if (id.isNotEmpty) {
          batch.delete(colRef.doc(id));
        }
      }
      await batch.commit();
    }
  }

  Future<void> _addNotification({
    required String flatId,
    required NotificationType type,
    required String actorUid,
    required String actorName,
    String targetName = '',
    String categoryKey = '',
    double amount = 0,
    double mealCount = 0,
  }) async {
    final notif = FlatNotificationModel(
      id: '',
      flatId: flatId,
      type: type,
      actorUid: actorUid,
      actorName: actorName,
      targetName: targetName,
      categoryKey: categoryKey,
      amount: amount,
      mealCount: mealCount,
      readByUids: [actorUid],
      createdAt: RealTimeClock.now(),
    );
    await _flats.doc(flatId).collection('notifications').add(notif.toMap());
  }

  String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    final suffix = List.generate(4, (_) => chars[rand.nextInt(chars.length)])
        .join();
    return 'FM$suffix';
  }
}
