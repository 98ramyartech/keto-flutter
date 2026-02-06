import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for iOS.',
        );
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
      case TargetPlatform.fuchsia:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyCxtuDiXBRmB-4hvhuRRvOGAFZsYHe7avI",
    authDomain: "keto00.firebaseapp.com",
    projectId: "keto00",
    storageBucket: "keto00.firebasestorage.app",
    messagingSenderId: "497270439300",
    appId: "1:497270439300:android:a2cc2c35ecbac2962871d1",
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyCxtuDiXBRmB-4hvhuRRvOGAFZsYHe7avI",
    appId: "1:497270439300:android:a2cc2c35ecbac2962871d1",
    messagingSenderId: "497270439300",
    projectId: "keto00",
    storageBucket: "keto00.firebasestorage.app",
  );
}
