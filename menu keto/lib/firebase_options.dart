// Basic Firebase options adapted from the web app config.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return _webOptions;
  }

  static const FirebaseOptions _webOptions = FirebaseOptions(
    apiKey: "AIzaSyCxtuDiXBRmB-4hvhuRRvOGAFZsYHe7avI",
    authDomain: "keto00.firebaseapp.com",
    projectId: "keto00",
    storageBucket: "keto00.firebasestorage.app",
    messagingSenderId: "497270439300",
    appId: "1:497270439300:android:ebb1e8a948efc5cd2871d1",
  );
}
