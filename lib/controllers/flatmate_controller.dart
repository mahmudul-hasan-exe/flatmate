import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/formatters.dart';
import '../models/flat_models.dart';
import '../models/monthly_summary.dart';
import '../services/firebase_repository.dart';
import '../services/local_notification_service.dart';
import '../services/real_time_clock.dart';
import 'settings_controller.dart';

class FlatMateController extends ChangeNotifier {
  static const _kSessionUid = 'flatmate_session_uid';
  static const _kSessionUserJson = 'flatmate_session_user_json';
  static const _kNotifiedIdsPrefix = 'flatmate_notified_ids_';
  static const _kNotifiedAnchorMsPrefix = 'flatmate_notified_anchor_ms_';
  static const _kMonthlyReportNotifiedPrefix =
      'flatmate_monthly_report_notified_';

  final FirebaseRepository _repo;
  final SettingsController _settings;

  StreamSubscription<AppUser?>? _userSub;
  StreamSubscription<List<AppUser>>? _allUsersSub;
  StreamSubscription<FlatModel?>? _flatSub;
  StreamSubscription<List<ExpenseModel>>? _expensesSub;
  StreamSubscription<List<MealEntryModel>>? _mealsSub;
  StreamSubscription<List<FoodLogModel>>? _foodLogsSub;
  StreamSubscription<List<SettlementModel>>? _settlementsSub;
  StreamSubscription<List<FlatNotificationModel>>? _notifsSub;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  bool _initializing = true;
  bool _loadingFlat = false;
  bool _busy = false;
  bool _isOffline = false;
  bool _explicitlyLeftFlat = false;
  bool _realTimeSyncFinished = false;

  AppUser? _user;
  FlatModel? _flat;
  String _selectedMonthKey = AppFormatters.currentMonthKey();
  bool _manualMonthSelection = false;

  List<AppUser> _registeredUsers = const [];
  List<ExpenseModel> _allExpenses = const [];
  List<MealEntryModel> _allMeals = const [];
  List<FoodLogModel> _allFoodLogs = const [];
  List<SettlementModel> _allSettlements = const [];
  List<FlatNotificationModel> _notifications = const [];
  DateTime _notifWatchStartedAt = RealTimeClock.now();
  final Set<String> _inFlightNotifiedIds = <String>{};
  final Set<String> _sentMonthlyReportKeys = <String>{};
  final Set<String> _pruningKeys = <String>{};
  final Map<String, Set<String>> _pendingPruneDocIds = <String, Set<String>>{};
  Future<void> _notifDispatchChain = Future<void>.value();
  bool _lastExpenseAlerts = true;
  bool _lastSettlementAlerts = true;
  bool _lastMonthlyReportAlerts = true;

  FlatMateController({
    required FirebaseRepository repository,
    required SettingsController settings,
  })  : _repo = repository,
        _settings = settings {
    _init();
  }

  bool get isInitializing => _initializing;
  bool get isLoadingFlat => _loadingFlat;
  bool get isBusy => _busy;
  bool get isOffline => _isOffline;
  AppUser? get user => _user;
  FlatModel? get flat => _flat;
  bool get isAuthenticated => _user != null;
  bool get isManager =>
      _user?.isManager == true ||
      (_user != null && _flat?.memberById(_user!.uid)?.isManager == true);
  bool get hasActiveFlat => _flat != null;
  List<AppUser> get registeredUsers => _registeredUsers;
  List<AppUser> get allManageableMembers {
    final byUid = <String, AppUser>{};
    final seenPhones = <String, String>{};
    for (final u in _registeredUsers) {
      byUid[u.uid] = u;
      final norm = AppFormatters.normalizePhone(u.phone);
      if (norm.length >= 6) {
        seenPhones[norm] = u.uid;
      }
    }
    for (final m in _flat?.members ?? const <FlatMember>[]) {
      final norm = AppFormatters.normalizePhone(m.phone);
      final existingUidByPhone =
          norm.length >= 6 ? seenPhones[norm] : null;
      final targetUid = byUid.containsKey(m.uid)
          ? m.uid
          : (existingUidByPhone ?? m.uid);
      final existing = byUid[targetUid];
      if (existing == null) {
        byUid[m.uid] = AppUser(
          uid: m.uid,
          name: m.name,
          phone: m.phone,
          isManager: m.isManager,
          activeFlatId: _flat?.id,
          createdAt: m.joinedAt,
        );
        if (norm.length >= 6) {
          seenPhones[norm] = m.uid;
        }
      } else if (m.isManager && !existing.isManager) {
        byUid[targetUid] = existing.copyWith(isManager: true);
      }
    }
    return byUid.values.toList();
  }
  String get selectedMonthKey => _selectedMonthKey;
  DateTime get currentDate => RealTimeClock.now();

  /// Last 5 months anchored to the real current date.
  List<String> get availableMonthKeys =>
      AppFormatters.recentMonthKeys(count: 5);

  List<ExpenseModel> get monthExpenses => _allExpenses
      .where((e) => e.monthKey == _selectedMonthKey)
      .toList();

  List<MealEntryModel> get monthMeals =>
      _allMeals.where((m) => m.monthKey == _selectedMonthKey).toList();

  List<FoodLogModel> get monthFoodLogs =>
      _allFoodLogs.where((f) => f.monthKey == _selectedMonthKey).toList();

  List<SettlementModel> get monthSettlements => _allSettlements
      .where((s) => s.monthKey == _selectedMonthKey)
      .toList();

  static bool isNotificationEnabled(
    FlatNotificationModel item,
    SettingsController settings,
  ) {
    switch (item.type) {
      case NotificationType.expense:
        return settings.expenseAlerts;
      case NotificationType.meal:
        return settings.mealReminders;
      case NotificationType.settlement:
        return settings.settlementAlerts;
      case NotificationType.member:
        return true;
    }
  }

  List<FlatNotificationModel> get notifications => _notifications
      .where((n) => isNotificationEnabled(n, _settings))
      .toList();

  int get unreadNotificationCount {
    final uid = _user?.uid;
    if (uid == null) return 0;
    return notifications.where((n) => n.isUnreadFor(uid)).length;
  }

  MonthlySummary get monthlySummary {
    return MonthlySummary.calculate(
      monthKey: _selectedMonthKey,
      members: _flat?.members ?? const [],
      expenses: _allExpenses,
      meals: const [],
      settlements: _allSettlements,
    );
  }

  void _init() {
    _lastExpenseAlerts = _settings.expenseAlerts;
    _lastSettlementAlerts = _settings.settlementAlerts;
    _lastMonthlyReportAlerts = _settings.monthlyReportAlerts;
    _settings.addListener(_onSettingsChanged);

    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      final offline = results.contains(ConnectivityResult.none) &&
          results.length == 1;
      if (_isOffline != offline) {
        _isOffline = offline;
        notifyListeners();
      }
    });

    _syncRealTime();
    _restoreSession();
  }

  void _onSettingsChanged() {
    final prevExpense = _lastExpenseAlerts;
    final prevSettlement = _lastSettlementAlerts;
    final prevReport = _lastMonthlyReportAlerts;

    _lastExpenseAlerts = _settings.expenseAlerts;
    _lastSettlementAlerts = _settings.settlementAlerts;
    _lastMonthlyReportAlerts = _settings.monthlyReportAlerts;

    if (prevExpense && !_settings.expenseAlerts) {
      for (final n in _notifications) {
        if (n.type == NotificationType.expense) {
          unawaited(
            LocalNotificationService.instance.cancelNotification(
              n.id.hashCode & 0x7fffffff,
            ),
          );
        }
      }
    }
    if (prevSettlement && !_settings.settlementAlerts) {
      for (final n in _notifications) {
        if (n.type == NotificationType.settlement) {
          unawaited(
            LocalNotificationService.instance.cancelNotification(
              n.id.hashCode & 0x7fffffff,
            ),
          );
        }
      }
    }
    if (prevReport && !_settings.monthlyReportAlerts) {
      final flatId = _flat?.id;
      final recent = AppFormatters.recentMonthKeys(count: 2);
      if (flatId != null && recent.length >= 2) {
        unawaited(
          LocalNotificationService.instance.cancelNotification(
            _monthlyReportNotificationId(flatId, recent[1]),
          ),
        );
      }
    }

    if ((!prevExpense && _settings.expenseAlerts) ||
        (!prevSettlement && _settings.settlementAlerts) ||
        (!prevReport && _settings.monthlyReportAlerts)) {
      unawaited(LocalNotificationService.instance.requestPermissionIfNeeded());
    }

    if (!prevReport && _settings.monthlyReportAlerts) {
      _maybeSendMonthlyReportNotification();
    }

    notifyListeners();
  }

  Future<void> _syncRealTime() async {
    final changed = await RealTimeClock.sync();
    _realTimeSyncFinished = true;
    final realMonth = AppFormatters.currentMonthKey();
    final validMonths = availableMonthKeys;
    var stateUpdated = changed;
    if ((!_manualMonthSelection && _selectedMonthKey != realMonth) ||
        !validMonths.contains(_selectedMonthKey)) {
      _selectedMonthKey = realMonth;
      stateUpdated = true;
    }
    final currentFlatId = _flat?.id;
    if (currentFlatId != null && currentFlatId.isNotEmpty) {
      if (_pruneLoadedCollections(currentFlatId)) {
        stateUpdated = true;
      }
      _flushPendingPrunes(currentFlatId);
    }
    if (stateUpdated) {
      notifyListeners();
    }
  }

  Future<void> onAppResumed() => _syncRealTime();

  Future<void> _persistSessionUser(AppUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSessionUid, user.uid);
      await prefs.setString(_kSessionUserJson, jsonEncode(user.toLocalJson()));
    } catch (_) {}
  }

  AppUser? _readLocalSessionUser(SharedPreferences prefs, String expectedUid) {
    try {
      final raw = prefs.getString(_kSessionUserJson);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final user = AppUser.fromLocalJson(decoded);
      if (user.uid != expectedUid || user.uid.isEmpty) return null;
      return user;
    } catch (_) {
      return null;
    }
  }

  Future<void> _restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final savedUid = prefs.getString(_kSessionUid);
      if (savedUid == null || savedUid.isEmpty) {
        _user = null;
        _initializing = false;
        notifyListeners();
        return;
      }

      final cachedLocalUser = _readLocalSessionUser(prefs, savedUid);
      if (cachedLocalUser != null) {
        await _activateSession(cachedLocalUser, persist: false);
        return;
      }

      AppUser? loadedUser;
      try {
        loadedUser = await _repo.getUserById(savedUid, preferCache: true);
      } catch (_) {}

      final restoredUser = loadedUser ??
          AppUser(
            uid: savedUid,
            name: savedUid,
            phone: savedUid,
            createdAt: RealTimeClock.now(),
          );
      await _activateSession(restoredUser, persist: true);
    } catch (_) {
      _user = null;
      _initializing = false;
      notifyListeners();
    }
  }

  Future<void> _activateSession(
    AppUser user, {
    bool persist = true,
  }) async {
    if (persist) {
      await _persistSessionUser(user);
    }

    _explicitlyLeftFlat = false;

    // Immediately show authenticated UI using saved session before network calls.
    await _userSub?.cancel();
    _user = user;
    if ((user.activeFlatId ?? '').isNotEmpty && _flat == null) {
      _loadingFlat = true;
    }
    _initializing = false;
    _syncAllUsersSubscription();
    notifyListeners();

    FlatModel? initialFlat;
    try {
      initialFlat = await _repo.resolveFlatForUser(
        user,
        preferCache: !persist,
      );
    } catch (_) {}

    final isMemberManager =
        initialFlat?.memberById(user.uid)?.isManager == true;
    final effectiveUser = user.copyWith(
      activeFlatId: initialFlat?.id ?? user.activeFlatId,
      isManager: user.isManager || isMemberManager,
    );
    final flatId = effectiveUser.activeFlatId;

    _user = effectiveUser;
    unawaited(_persistSessionUser(effectiveUser));
    _syncAllUsersSubscription();
    await _bindFlatStreams(flatId, initialFlat: initialFlat);
    unawaited(LocalNotificationService.instance.requestPermissionIfNeeded());
    notifyListeners();

    _userSub = _repo.watchUser(user.uid).listen((updatedUser) async {
      if (updatedUser == null) return;
      final prevFlatId = _user?.activeFlatId;
      final prevManager = _user?.isManager;

      var resolvedUpdatedUser = updatedUser;
      if ((updatedUser.activeFlatId ?? '').isEmpty && !_explicitlyLeftFlat) {
        if (_flat != null && _flat!.memberIds.contains(updatedUser.uid)) {
          resolvedUpdatedUser = updatedUser.copyWith(activeFlatId: _flat!.id);
        } else {
          try {
            final fallbackFlat = await _repo.resolveFlatForUser(updatedUser);
            if (fallbackFlat != null) {
              resolvedUpdatedUser =
                  updatedUser.copyWith(activeFlatId: fallbackFlat.id);
              if (_flat == null) {
                await _bindFlatStreams(
                  fallbackFlat.id,
                  initialFlat: fallbackFlat,
                );
              }
            }
          } catch (_) {}
        }
      }

      _user = resolvedUpdatedUser;
      unawaited(_persistSessionUser(resolvedUpdatedUser));
      if (prevManager != resolvedUpdatedUser.isManager) {
        _syncAllUsersSubscription();
        final activeFlatId = resolvedUpdatedUser.activeFlatId;
        if (activeFlatId != null &&
            _flat != null &&
            _flat!.memberById(resolvedUpdatedUser.uid)?.isManager !=
                resolvedUpdatedUser.isManager) {
          _repo.syncMemberManagerFlag(
            flatId: activeFlatId,
            uid: resolvedUpdatedUser.uid,
            isManager: resolvedUpdatedUser.isManager,
          );
        }
      }
      if (prevFlatId != resolvedUpdatedUser.activeFlatId &&
          ((resolvedUpdatedUser.activeFlatId ?? '').isNotEmpty ||
              _explicitlyLeftFlat)) {
        _bindFlatStreams(resolvedUpdatedUser.activeFlatId);
      } else if (!_loadingFlat &&
          _flat == null &&
          (resolvedUpdatedUser.activeFlatId ?? '').isNotEmpty) {
        _bindFlatStreams(resolvedUpdatedUser.activeFlatId);
      }
      notifyListeners();
    });
  }

  void _syncAllUsersSubscription() {
    if (isManager) {
      if (_allUsersSub == null) {
        _repo.getAllUsers().then((users) {
          if (isManager && users.isNotEmpty) {
            _registeredUsers = users;
            notifyListeners();
          }
        }).catchError((_) {});
        _allUsersSub = _repo.watchAllUsers().listen((users) {
          _registeredUsers = users;
          notifyListeners();
        });
      }
    } else {
      _allUsersSub?.cancel();
      _allUsersSub = null;
      _registeredUsers = const [];
    }
  }

  Future<void> _clearFlatSubscriptions() async {
    await _flatSub?.cancel();
    await _expensesSub?.cancel();
    await _mealsSub?.cancel();
    await _foodLogsSub?.cancel();
    await _settlementsSub?.cancel();
    await _notifsSub?.cancel();
    _flat = null;
    _allExpenses = const [];
    _allMeals = const [];
    _allFoodLogs = const [];
    _allSettlements = const [];
    _notifications = const [];
    _pendingPruneDocIds.clear();
  }

  Future<void> _bindFlatStreams(
    String? flatId, {
    FlatModel? initialFlat,
  }) async {
    await _clearFlatSubscriptions();
    _notifWatchStartedAt = RealTimeClock.now();
    _inFlightNotifiedIds.clear();
    if (flatId == null || flatId.isEmpty) {
      _loadingFlat = false;
      notifyListeners();
      return;
    }

    if (initialFlat != null) {
      _flat = initialFlat;
      _loadingFlat = false;
      notifyListeners();
    } else {
      _loadingFlat = true;
      notifyListeners();
    }

    _flatSub = _repo.watchFlat(flatId).listen((f) {
      final wasManager = isManager;
      _flat = f;
      _loadingFlat = false;
      final uid = _user?.uid;
      final flatMemberManager =
          uid != null && f?.memberById(uid)?.isManager == true;
      if (flatMemberManager && _user != null && !_user!.isManager) {
        _user = _user!.copyWith(isManager: true);
        _repo.setUserManager(targetUid: uid, isManager: true);
      }
      if (wasManager != isManager) {
        _syncAllUsersSubscription();
      }
      notifyListeners();
    });

    _expensesSub = _repo.watchExpenses(flatId).listen((items) {
      _allExpenses = _retainAndSchedulePrune<ExpenseModel>(
        flatId: flatId,
        subcollection: 'expenses',
        items: items,
        isRetained: (e) => AppFormatters.isMonthRetained(e.monthKey, count: 5),
        isExpired: (e) => AppFormatters.isMonthExpired(e.monthKey, count: 5),
        idOf: (e) => e.id,
      );
      notifyListeners();
      _maybeSendMonthlyReportNotification();
    });

    _mealsSub = _repo.watchMeals(flatId).listen((items) {
      _allMeals = _retainAndSchedulePrune<MealEntryModel>(
        flatId: flatId,
        subcollection: 'meals',
        items: items,
        isRetained: (m) => AppFormatters.isMonthRetained(m.monthKey, count: 5),
        isExpired: (m) => AppFormatters.isMonthExpired(m.monthKey, count: 5),
        idOf: (m) => m.id,
      );
      notifyListeners();
    });

    _foodLogsSub = _repo.watchFoodLogs(flatId).listen((items) {
      _allFoodLogs = _retainAndSchedulePrune<FoodLogModel>(
        flatId: flatId,
        subcollection: 'foodLogs',
        items: items,
        isRetained: (f) => AppFormatters.isMonthRetained(f.monthKey, count: 5),
        isExpired: (f) => AppFormatters.isMonthExpired(f.monthKey, count: 5),
        idOf: (f) => f.id,
      );
      notifyListeners();
    });

    _settlementsSub = _repo.watchSettlements(flatId).listen((items) {
      _allSettlements = _retainAndSchedulePrune<SettlementModel>(
        flatId: flatId,
        subcollection: 'settlements',
        items: items,
        isRetained: (s) => AppFormatters.isMonthRetained(s.monthKey, count: 5),
        isExpired: (s) => AppFormatters.isMonthExpired(s.monthKey, count: 5),
        idOf: (s) => s.id,
      );
      notifyListeners();
    });

    _notifsSub = _repo.watchNotifications(flatId).listen((items) {
      final retained = _retainAndSchedulePrune<FlatNotificationModel>(
        flatId: flatId,
        subcollection: 'notifications',
        items: items,
        isRetained: (n) =>
            AppFormatters.isNotificationWithinDays(n.createdAt, days: 7),
        isExpired: (n) =>
            !AppFormatters.isNotificationWithinDays(n.createdAt, days: 7),
        idOf: (n) => n.id,
      );
      _notifications = retained;
      notifyListeners();
      final uid = _user?.uid;
      if (uid != null && uid.isNotEmpty) {
        _enqueueLocalNotifications(uid, flatId, retained);
      }
    });
  }

  List<T> _retainAndSchedulePrune<T>({
    required String flatId,
    required String subcollection,
    required List<T> items,
    required bool Function(T) isRetained,
    required bool Function(T) isExpired,
    required String Function(T) idOf,
  }) {
    final retained = <T>[];
    final expiredIds = <String>[];
    for (final item in items) {
      if (isRetained(item)) {
        retained.add(item);
      } else if (isExpired(item)) {
        final id = idOf(item);
        if (id.isNotEmpty) expiredIds.add(id);
      }
    }
    if (expiredIds.isNotEmpty) {
      if (_realTimeSyncFinished) {
        _scheduleSubcollectionPrune(
          flatId: flatId,
          subcollection: subcollection,
          docIds: expiredIds,
        );
      } else {
        final key = '$flatId|$subcollection';
        (_pendingPruneDocIds[key] ??= <String>{}).addAll(expiredIds);
      }
    }
    return retained;
  }

  bool _pruneLoadedCollections(String flatId) {
    final prevExp = _allExpenses.length;
    final prevMeals = _allMeals.length;
    final prevLogs = _allFoodLogs.length;
    final prevSet = _allSettlements.length;
    final prevNotifs = _notifications.length;

    _allExpenses = _retainAndSchedulePrune<ExpenseModel>(
      flatId: flatId,
      subcollection: 'expenses',
      items: _allExpenses,
      isRetained: (e) => AppFormatters.isMonthRetained(e.monthKey, count: 5),
      isExpired: (e) => AppFormatters.isMonthExpired(e.monthKey, count: 5),
      idOf: (e) => e.id,
    );
    _allMeals = _retainAndSchedulePrune<MealEntryModel>(
      flatId: flatId,
      subcollection: 'meals',
      items: _allMeals,
      isRetained: (m) => AppFormatters.isMonthRetained(m.monthKey, count: 5),
      isExpired: (m) => AppFormatters.isMonthExpired(m.monthKey, count: 5),
      idOf: (m) => m.id,
    );
    _allFoodLogs = _retainAndSchedulePrune<FoodLogModel>(
      flatId: flatId,
      subcollection: 'foodLogs',
      items: _allFoodLogs,
      isRetained: (f) => AppFormatters.isMonthRetained(f.monthKey, count: 5),
      isExpired: (f) => AppFormatters.isMonthExpired(f.monthKey, count: 5),
      idOf: (f) => f.id,
    );
    _allSettlements = _retainAndSchedulePrune<SettlementModel>(
      flatId: flatId,
      subcollection: 'settlements',
      items: _allSettlements,
      isRetained: (s) => AppFormatters.isMonthRetained(s.monthKey, count: 5),
      isExpired: (s) => AppFormatters.isMonthExpired(s.monthKey, count: 5),
      idOf: (s) => s.id,
    );
    _notifications = _retainAndSchedulePrune<FlatNotificationModel>(
      flatId: flatId,
      subcollection: 'notifications',
      items: _notifications,
      isRetained: (n) =>
          AppFormatters.isNotificationWithinDays(n.createdAt, days: 7),
      isExpired: (n) =>
          !AppFormatters.isNotificationWithinDays(n.createdAt, days: 7),
      idOf: (n) => n.id,
    );

    return prevExp != _allExpenses.length ||
        prevMeals != _allMeals.length ||
        prevLogs != _allFoodLogs.length ||
        prevSet != _allSettlements.length ||
        prevNotifs != _notifications.length;
  }

  void _flushPendingPrunes(String flatId) {
    final matchingKeys = _pendingPruneDocIds.keys
        .where((k) => k.startsWith('$flatId|'))
        .toList();
    for (final key in matchingKeys) {
      final ids = _pendingPruneDocIds.remove(key);
      if (ids == null || ids.isEmpty) continue;
      final subcollection = key.split('|').last;
      _scheduleSubcollectionPrune(
        flatId: flatId,
        subcollection: subcollection,
        docIds: ids.toList(),
      );
    }
  }

  void _scheduleSubcollectionPrune({
    required String flatId,
    required String subcollection,
    required List<String> docIds,
  }) {
    final pruneKey = '$flatId|$subcollection';
    if (docIds.isEmpty || _pruningKeys.contains(pruneKey)) return;
    _pruningKeys.add(pruneKey);
    unawaited(() async {
      try {
        await _repo.deleteSubcollectionDocs(
          flatId: flatId,
          subcollection: subcollection,
          docIds: docIds,
        );
      } catch (_) {
        // Ignore transient network errors; next snapshot will retry.
      } finally {
        _pruningKeys.remove(pruneKey);
      }
    }());
  }

  void _enqueueLocalNotifications(
    String uid,
    String flatId,
    List<FlatNotificationModel> items,
  ) {
    _notifDispatchChain = _notifDispatchChain.then((_) async {
      if (_user?.uid != uid || _flat?.id != flatId) return;
      try {
        final prefs = await SharedPreferences.getInstance();
        final idsKey = '$_kNotifiedIdsPrefix${uid}_$flatId';
        final anchorKey = '$_kNotifiedAnchorMsPrefix${uid}_$flatId';
        var anchorMs = prefs.getInt(anchorKey);
        final seenIds = <String>{...?prefs.getStringList(idsKey)};

        final nowMs = RealTimeClock.now().millisecondsSinceEpoch;
        if (anchorMs == null || anchorMs > nowMs) {
          anchorMs = _notifWatchStartedAt.millisecondsSinceEpoch;
          if (anchorMs > nowMs) anchorMs = nowMs;
          await prefs.setInt(anchorKey, anchorMs);
        }

        for (final item in items.reversed) {
          if (item.id.isEmpty || seenIds.contains(item.id)) continue;
          seenIds.add(item.id);
          if (item.createdAt.millisecondsSinceEpoch > anchorMs) {
            await _maybeShowLocalNotification(item, uid, seenIds);
          }
        }

        final trimmed = seenIds.length > 80
            ? seenIds.toList().sublist(seenIds.length - 80)
            : seenIds.toList();
        await prefs.setStringList(idsKey, trimmed);
      } catch (_) {
        // Ignore storage/plugin errors in headless tests.
      }
    });
  }

  Future<void> _maybeShowLocalNotification(
    FlatNotificationModel item,
    String uid,
    Set<String> seenIds,
  ) async {
    seenIds.add(item.id);
    if (_inFlightNotifiedIds.contains(item.id)) return;
    _inFlightNotifiedIds.add(item.id);
    if (item.actorUid == uid || !item.isUnreadFor(uid)) return;
    if (!isNotificationEnabled(item, _settings)) return;
    final strings = _settings.strings;
    await LocalNotificationService.instance.showNotification(
      id: item.id.hashCode & 0x7fffffff,
      title: item.title(strings),
      body: item.body(strings),
      payload: item.id,
    );
  }

  static int _monthlyReportNotificationId(String flatId, String monthKey) =>
      'monthly_report_${flatId}_$monthKey'.hashCode & 0x7fffffff;

  void _maybeSendMonthlyReportNotification() {
    if (!_settings.monthlyReportAlerts) return;
    final uid = _user?.uid;
    final flatId = _flat?.id;
    if (uid == null || uid.isEmpty || flatId == null || flatId.isEmpty) return;

    final recent = AppFormatters.recentMonthKeys(count: 2);
    if (recent.length < 2) return;
    final prevMonthKey = recent[1];
    final prevExpenses = _allExpenses
        .where(
          (e) =>
              e.monthKey == prevMonthKey &&
              e.category != ExpenseCategory.foodMoney,
        )
        .toList();
    if (prevExpenses.isEmpty) return;

    final reportKey =
        '$_kMonthlyReportNotifiedPrefix${uid}_${flatId}_$prevMonthKey';
    if (_sentMonthlyReportKeys.contains(reportKey)) return;

    _notifDispatchChain = _notifDispatchChain.then((_) async {
      if (!_settings.monthlyReportAlerts) return;
      if (_user?.uid != uid || _flat?.id != flatId) return;
      if (_sentMonthlyReportKeys.contains(reportKey)) return;
      try {
        final prefs = await SharedPreferences.getInstance();
        if (prefs.getBool(reportKey) == true) {
          _sentMonthlyReportKeys.add(reportKey);
          return;
        }
        _sentMonthlyReportKeys.add(reportKey);
        await prefs.setBool(reportKey, true);

        final totalSpend = prevExpenses.fold<double>(
          0,
          (sum, e) => sum + e.amount,
        );
        final strings = _settings.strings;
        final monthLabel = AppFormatters.monthYear(
          prevMonthKey,
          strings.isBangla,
        );
        final totalFormatted = AppFormatters.currency(
          totalSpend,
          strings.isBangla,
        );
        await LocalNotificationService.instance.showNotification(
          id: _monthlyReportNotificationId(flatId, prevMonthKey),
          title: strings.prefMonthlyReport,
          body: strings.monthlyReportNotifBody(monthLabel, totalFormatted),
          payload: 'monthly_report:$prevMonthKey',
        );
      } catch (_) {
        // Ignore storage/plugin errors in headless tests.
      }
    });
  }

  void selectMonth(String monthKey) {
    final currentKey = AppFormatters.currentMonthKey();
    _manualMonthSelection = monthKey != currentKey;
    if (_selectedMonthKey == monthKey) return;
    _selectedMonthKey = monthKey;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // User Actions
  // ---------------------------------------------------------------------------

  Future<void> signIn({
    required String phone,
    required String password,
  }) async {
    _setBusy(true);
    try {
      final loggedIn = await _repo.signInWithPhone(
        phone: phone,
        password: password,
      );
      await _activateSession(loggedIn);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    _setBusy(true);
    try {
      final created = await _repo.registerWithPhone(
        name: name,
        phone: phone,
        password: password,
      );
      await _activateSession(created);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> updateProfile({
    required String name,
    required String phone,
  }) async {
    if (_user == null) return;
    _setBusy(true);
    try {
      await _repo.updateProfile(
        uid: _user!.uid,
        name: name,
        phone: phone,
        activeFlatId: _flat?.id,
      );
    } finally {
      _setBusy(false);
    }
  }

  Future<void> createFlat({
    required String name,
    required String address,
    required double baseRent,
  }) async {
    if (_user == null) return;
    _setBusy(true);
    try {
      final created = await _repo.createFlat(
        user: _user!,
        flatName: name,
        address: address,
        baseRent: baseRent,
      );
      _explicitlyLeftFlat = false;
      _user = _user!.copyWith(activeFlatId: created.id);
      unawaited(_persistSessionUser(_user!));
      await _bindFlatStreams(created.id, initialFlat: created);
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> joinFlatByCode(String code) async {
    if (_user == null) return false;
    _setBusy(true);
    try {
      final joined = await _repo.joinFlatByCode(
        user: _user!,
        inviteCode: code,
      );
      if (joined == null) return false;
      _explicitlyLeftFlat = false;
      _user = _user!.copyWith(activeFlatId: joined.id);
      unawaited(_persistSessionUser(_user!));
      await _bindFlatStreams(joined.id, initialFlat: joined);
      return true;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> addRoommate({
    required String name,
    required String phone,
  }) async {
    if (_flat == null || _user == null || !isManager) return;
    _setBusy(true);
    try {
      await _repo.addRoommateToFlat(
        flat: _flat!,
        name: name,
        phone: phone,
        actor: _user!,
      );
    } finally {
      _setBusy(false);
    }
  }

  Future<void> refreshData() async {
    await _syncRealTime();
    final uid = _user?.uid;
    if (uid == null) return;
    try {
      final freshUser = await _repo.getUserById(uid, preferCache: false);
      if (freshUser != null) {
        _user = freshUser;
        final fId = freshUser.activeFlatId;
        if (fId != null && fId.isNotEmpty) {
          final freshFlat = await _repo.getFlatById(fId, preferCache: false);
          if (freshFlat != null) {
            _flat = freshFlat;
          }
        }
        _syncAllUsersSubscription();
        if (isManager) {
          _registeredUsers = await _repo.getAllUsers();
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> updateGasCylinderDate(DateTime date) async {
    if (_flat == null || !isManager) return;
    await _repo.updateSupplyDate(
      flatId: _flat!.id,
      gasCylinderDate: date,
      updateGas: true,
    );
  }

  Future<void> transferSoleManager({required String targetUid}) async {
    if (!isManager) return;
    final usersToSync = _registeredUsers;
    await _repo.transferSoleManager(
      newManagerUid: targetUid,
      allUsers: usersToSync,
      activeFlatId: _flat?.id,
    );

    if (_flat != null) {
      final updatedMembers = _flat!.members
          .map(
            (m) => FlatMember(
              uid: m.uid,
              name: m.name,
              phone: m.phone,
              isManager: m.uid == targetUid,
              joinedAt: m.joinedAt,
            ),
          )
          .toList();
      _flat = FlatModel(
        id: _flat!.id,
        name: _flat!.name,
        address: _flat!.address,
        inviteCode: _flat!.inviteCode,
        baseRent: _flat!.baseRent,
        createdBy: _flat!.createdBy,
        memberIds: _flat!.memberIds,
        members: updatedMembers,
        createdAt: _flat!.createdAt,
        gasCylinderDate: _flat!.gasCylinderDate,
      );
    }

    if (_user != null) {
      _user = _user!.copyWith(isManager: _user!.uid == targetUid);
      unawaited(_persistSessionUser(_user!));
    }
    _syncAllUsersSubscription();
    notifyListeners();
  }

  Future<void> setUserManager({
    required String targetUid,
    required bool makeManager,
  }) async {
    if (!isManager) return;
    final membersList = allManageableMembers;
    if (!makeManager) {
      final managerCount = membersList.where((u) => u.isManager).length;
      final targetIsCurrentlyManager =
          membersList.any((u) => u.uid == targetUid && u.isManager);
      if (targetIsCurrentlyManager && managerCount <= 1) {
        throw const FlatAuthException('keep-one-manager');
      }
    }
    final hasUserDoc = _registeredUsers.any((u) => u.uid == targetUid);
    if (hasUserDoc) {
      await _repo.setUserManager(
        targetUid: targetUid,
        isManager: makeManager,
        activeFlatId: _flat?.id,
      );
    } else if (_flat != null) {
      await _repo.syncMemberManagerFlag(
        flatId: _flat!.id,
        uid: targetUid,
        isManager: makeManager,
      );
    }
    if (_user?.uid == targetUid) {
      _user = _user!.copyWith(isManager: makeManager);
      _syncAllUsersSubscription();
      notifyListeners();
    }
  }

  Future<void> addExpense({
    required String title,
    required ExpenseCategory category,
    required double amount,
    required FlatMember paidBy,
    required List<String> splitAmongUids,
    required String note,
    required DateTime date,
  }) async {
    if (_flat == null || !isManager) return;
    final monthKey =
        '${date.year}-${date.month.toString().padLeft(2, '0')}';
    final exp = ExpenseModel(
      id: '',
      flatId: _flat!.id,
      monthKey: monthKey,
      title: title.trim(),
      category: category,
      amount: amount,
      paidByUid: paidBy.uid,
      paidByName: paidBy.name,
      splitAmongUids: splitAmongUids,
      note: note.trim(),
      date: date,
      createdAt: RealTimeClock.now(),
    );
    await _repo.addExpense(
      flatId: _flat!.id,
      expense: exp,
      createNotification: true,
    );
  }

  Future<void> addOutOfPocketBazaar({
    required FlatMember buyer,
    required String title,
    required double amount,
    required String note,
    required DateTime date,
    bool reimburseNow = false,
    PaymentMethod method = PaymentMethod.cash,
  }) async {
    if (_flat == null || _user == null) return;
    if (!isManager && buyer.uid != _user!.uid) return;

    final monthKey =
        '${date.year}-${date.month.toString().padLeft(2, '0')}';
    final now = RealTimeClock.now();
    final exp = ExpenseModel(
      id: '',
      flatId: _flat!.id,
      monthKey: monthKey,
      title: title.trim(),
      category: ExpenseCategory.grocery,
      amount: amount,
      paidByUid: buyer.uid,
      paidByName: buyer.name,
      splitAmongUids: _flat!.memberIds,
      note: note.trim(),
      date: date,
      createdAt: now,
    );
    await _repo.addExpense(
      flatId: _flat!.id,
      expense: exp,
      createNotification: true,
    );

    if (reimburseNow && isManager) {
      FlatMember? managerMember;
      for (final m in _flat!.members) {
        if (m.isManager) {
          managerMember = m;
          break;
        }
      }
      managerMember ??= _flat!.memberById(_user!.uid);
      if (managerMember != null && managerMember.uid != buyer.uid) {
        final s = SettlementModel(
          id: '',
          flatId: _flat!.id,
          monthKey: monthKey,
          fromUid: managerMember.uid,
          fromName: managerMember.name,
          toUid: buyer.uid,
          toName: buyer.name,
          amount: amount,
          method: method,
          note: note.trim().isNotEmpty
              ? note.trim()
              : _settings.strings.bazaarReimbursementDefaultNote,
          date: date,
          createdAt: now,
        );
        await _repo.addSettlement(
          flatId: _flat!.id,
          settlement: s,
          createNotification: true,
        );
      }
    }
  }

  Future<void> deleteExpense(String expenseId) async {
    if (_flat == null || !isManager) return;
    await _repo.deleteExpense(flatId: _flat!.id, expenseId: expenseId);
  }

  Future<void> saveDailyMeals({
    required DateTime date,
    required Map<String, ({double b, double l, double d, double g})> counts,
  }) async {
    if (_flat == null || _user == null || !isManager) return;
    final mKey = '${date.year}-${date.month.toString().padLeft(2, '0')}';
    final dKey =
        '$mKey-${date.day.toString().padLeft(2, '0')}';
    final now = RealTimeClock.now();

    final entries = <MealEntryModel>[];
    for (final m in _flat!.members) {
      final c = counts[m.uid] ?? (b: 0.0, l: 0.0, d: 0.0, g: 0.0);
      entries.add(
        MealEntryModel(
          id: '${dKey}_${m.uid}',
          flatId: _flat!.id,
          monthKey: mKey,
          dateKey: dKey,
          date: date,
          memberUid: m.uid,
          memberName: m.name,
          breakfast: c.b,
          lunch: c.l,
          dinner: c.d,
          guest: c.g,
          updatedByUid: _user!.uid,
          updatedAt: now,
        ),
      );
    }

    await _repo.saveDailyMealsBatch(
      flatId: _flat!.id,
      entries: entries,
      actor: _user!,
      createNotification: true,
    );
  }

  Future<void> saveFoodLog({
    required DateTime date,
    required FlatMember member,
    required String breakfastText,
    required String lunchText,
    required String dinnerText,
  }) async {
    if (_flat == null || _user == null) return;
    if (!isManager && member.uid != _user!.uid) return;
    final mKey = '${date.year}-${date.month.toString().padLeft(2, '0')}';
    final dKey = '$mKey-${date.day.toString().padLeft(2, '0')}';
    final log = FoodLogModel(
      id: '${dKey}_${member.uid}',
      flatId: _flat!.id,
      monthKey: mKey,
      dateKey: dKey,
      date: date,
      memberUid: member.uid,
      memberName: member.name,
      breakfastText: breakfastText.trim(),
      lunchText: lunchText.trim(),
      dinnerText: dinnerText.trim(),
      updatedByUid: _user!.uid,
      updatedAt: RealTimeClock.now(),
    );
    await _repo.saveFoodLog(
      flatId: _flat!.id,
      log: log,
      actor: _user!,
      createNotification: true,
    );
  }

  Future<void> addSettlement({
    required FlatMember from,
    required FlatMember to,
    required double amount,
    required PaymentMethod method,
    required String note,
    required DateTime date,
  }) async {
    if (_flat == null || !isManager) return;
    final mKey = '${date.year}-${date.month.toString().padLeft(2, '0')}';
    final s = SettlementModel(
      id: '',
      flatId: _flat!.id,
      monthKey: mKey,
      fromUid: from.uid,
      fromName: from.name,
      toUid: to.uid,
      toName: to.name,
      amount: amount,
      method: method,
      note: note.trim(),
      date: date,
      createdAt: RealTimeClock.now(),
    );
    await _repo.addSettlement(
      flatId: _flat!.id,
      settlement: s,
      createNotification: true,
    );
  }

  Future<void> deleteSettlement(String settlementId) async {
    if (_flat == null || !isManager) return;
    await _repo.deleteSettlement(flatId: _flat!.id, settlementId: settlementId);
  }

  Future<void> markAllNotificationsRead() async {
    if (_flat == null || _user == null) return;
    final unread = notifications
        .where((n) => n.isUnreadFor(_user!.uid))
        .toList();
    await _repo.markAllNotificationsRead(
      flatId: _flat!.id,
      uid: _user!.uid,
      unread: unread,
    );
  }

  Future<void> markNotificationRead(String notificationId) async {
    if (_flat == null || _user == null) return;
    await _repo.markNotificationRead(
      flatId: _flat!.id,
      notificationId: notificationId,
      uid: _user!.uid,
    );
  }

  Future<void> leaveCurrentFlat() async {
    if (_user == null) return;
    _setBusy(true);
    try {
      _explicitlyLeftFlat = true;
      _user = _user!.copyWith(clearFlat: true);
      unawaited(_persistSessionUser(_user!));
      await _repo.leaveActiveFlat(_user!.uid);
      await _clearFlatSubscriptions();
      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    _explicitlyLeftFlat = false;
    await _userSub?.cancel();
    _userSub = null;
    await _allUsersSub?.cancel();
    _allUsersSub = null;
    _registeredUsers = const [];
    await _clearFlatSubscriptions();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSessionUid);
    await prefs.remove(_kSessionUserJson);
    _user = null;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _settings.removeListener(_onSettingsChanged);
    _userSub?.cancel();
    _allUsersSub?.cancel();
    _flatSub?.cancel();
    _expensesSub?.cancel();
    _mealsSub?.cancel();
    _foodLogsSub?.cancel();
    _settlementsSub?.cancel();
    _notifsSub?.cancel();
    _connSub?.cancel();
    super.dispose();
  }
}
