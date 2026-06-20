import 'package:firebase_core/firebase_core.dart';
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
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBGPAkqM8ZXseGztruUisb7r6FeSgvhVas',
    authDomain: 'sos-app-2d86e.firebaseapp.com',
    projectId: 'sos-app-2d86e',
    storageBucket: 'sos-app-2d86e.firebasestorage.app',
    messagingSenderId: '603156985388',
    appId: 'WEB_APP_ID_HERE',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBGPAkqM8ZXseGztruUisb7r6FeSgvhVas',
    appId: '1:603156985388:android:6c57a603180a147226c389',
    messagingSenderId: '603156985388',
    projectId: 'sos-app-2d86e',
    storageBucket: 'sos-app-2d86e.firebasestorage.app',
  );
}