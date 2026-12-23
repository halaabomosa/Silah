import 'package:firebase_core/firebase_core.dart';

/// املأ القيمتين المكتوب عليهم PASTE من Firebase Console (انظر README).
class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    // نفس الـ Web API Key اللي حطيته في كود الـ ESP32 (AIza...)
    apiKey: 'PASTE_WEB_API_KEY',
    // Project settings → Your apps → Android app → App ID
    appId: 'PASTE_ANDROID_APP_ID',
    messagingSenderId: 'PASTE_SENDER_ID',
    projectId: 'PASTE_PROJECT_ID',
    databaseURL:
        'https://PASTE_PROJECT_ID-default-rtdb.firebaseio.com',
  );
}
