import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Manages OS-level local notifications for flatmate alerts.
class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  static const String _channelId = 'flatmate_alerts';
  static const String _channelName = 'FlatMate বিজ্ঞপ্তি';
  static const String _channelDescription =
      'খরচ, মিল, বকেয়া ও সদস্য সংক্রান্ত তাৎক্ষণিক বিজ্ঞপ্তি';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _permissionRequested = false;

  bool get _isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  /// Initializes the underlying notification plugin and Android channel.
  Future<void> init() async {
    if (_initialized || !_isSupportedPlatform) return;
    try {
      const androidSettings = AndroidInitializationSettings(
        '@drawable/ic_stat_flatmate',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );
      await _plugin.initialize(settings: settings);

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDescription,
            importance: Importance.max,
          ),
        );
      }

      _initialized = true;
    } catch (_) {
      // Ignore in headless tests or environments without platform channels.
    }
  }

  /// Requests OS notification permission on Android 13+ and iOS once per session.
  Future<void> requestPermissionIfNeeded() async {
    if (!_isSupportedPlatform || _permissionRequested) return;
    _permissionRequested = true;
    await init();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.requestNotificationsPermission();
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
      }
    } catch (_) {
      // Ignore in tests or unsupported environments.
    }
  }

  /// Shows an immediate local notification in the system tray.
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_isSupportedPlatform) return;
    await init();
    if (!_initialized) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          presentBanner: true,
          presentList: true,
        ),
      );
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (_) {
      // Ignore in tests or if OS permission has not been granted.
    }
  }

  /// Cancels an active notification in the system tray by ID.
  Future<void> cancelNotification(int id) async {
    if (!_isSupportedPlatform || !_initialized) return;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {
      // Ignore in tests or unsupported environments.
    }
  }
}
