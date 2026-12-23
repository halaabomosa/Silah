import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'data/providers.dart';
import 'firebase_options.dart';
import 'services/notification_service.dart';
import 'setup_required.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final o = DefaultFirebaseOptions.android;
  if (o.apiKey.startsWith('PASTE') || o.appId.startsWith('PASTE')) {
    runApp(const SetupRequiredApp(message: 'firebase_options.dart still has PASTE placeholders.'));
    return;
  }
  try {
    await Firebase.initializeApp(options: o);
  } catch (e) {
    runApp(SetupRequiredApp(message: 'Firebase.initializeApp failed:\n$e'));
    return;
  }
  try {
    FirebaseDatabase.instance.setPersistenceEnabled(true);
  } catch (_) {}

  final prefs = await SharedPreferences.getInstance();
  await NotificationService.instance.init();
  runApp(ProviderScope(
    overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
    child: const RakatApp(),
  ));
}
