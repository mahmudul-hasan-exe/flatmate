import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase configuration generated for FlatMate (flatmate-bd-2026).
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        // Fallback to Android options in Flutter widget tests.
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBFLVS5maf3Vo82HoqMzWK7Ov1_d58A0Ss',
    appId: '1:468209613053:android:f89efe0e21508f34dce694',
    messagingSenderId: '468209613053',
    projectId: 'flatmate-bd-2026',
    storageBucket: 'flatmate-bd-2026.firebasestorage.app',
  );
}
