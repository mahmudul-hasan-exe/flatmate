import 'dart:io';

import 'package:flutter/foundation.dart';

/// Provides real-world wall-clock time verified against HTTPS server `Date`
/// headers, falling back seamlessly to device local time when offline.
class RealTimeClock {
  RealTimeClock._();

  static Duration _serverOffset = Duration.zero;
  static bool _hasSynced = false;

  static bool get hasSynced => _hasSynced;

  /// Current real local [DateTime].
  static DateTime now() => DateTime.now().add(_serverOffset);

  /// Current real local calendar date (midnight).
  static DateTime today() {
    final n = now();
    return DateTime(n.year, n.month, n.day);
  }

  /// Syncs offset against network `Date` headers if device clock drifts > 60s.
  static Future<bool> sync() async {
    if (kIsWeb) return false;
    const endpoints = <String>[
      'https://www.google.com',
      'https://firebase.google.com',
    ];
    for (final url in endpoints) {
      HttpClient? client;
      try {
        client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 4);
        final req = await client.headUrl(Uri.parse(url));
        final res = await req.close().timeout(const Duration(seconds: 4));
        final dateHeader = res.headers.value(HttpHeaders.dateHeader);
        if (dateHeader != null && dateHeader.isNotEmpty) {
          final serverUtc = HttpDate.parse(dateHeader).toUtc();
          final deviceUtc = DateTime.now().toUtc();
          final diff = serverUtc.difference(deviceUtc);
          _serverOffset =
              diff.abs() > const Duration(seconds: 60) ? diff : Duration.zero;
          _hasSynced = true;
          return true;
        }
      } catch (_) {
        // Try next endpoint or keep fallback local clock.
      } finally {
        client?.close(force: true);
      }
    }
    return false;
  }
}
