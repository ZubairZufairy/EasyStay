import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'demo-dev-api-key',
    appId: '1:000000000000:web:dev000000000000',
    messagingSenderId: '000000000000',
    projectId: 'easystay-dev',
    storageBucket: 'easystay-dev.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'demo-dev-api-key',
    appId: '1:000000000000:android:dev000000000000',
    messagingSenderId: '000000000000',
    projectId: 'easystay-dev',
    storageBucket: 'easystay-dev.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'demo-dev-api-key',
    appId: '1:000000000000:ios:dev000000000000',
    messagingSenderId: '000000000000',
    projectId: 'easystay-dev',
    storageBucket: 'easystay-dev.appspot.com',
    iosBundleId: 'com.easystay.app.dev',
  );
}