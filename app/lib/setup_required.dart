import 'package:flutter/material.dart';
import 'core/theme.dart';

/// بتظهر بدل الكراش لو Firebase مش متظبط (قيم PASTE لسه موجودة أو الاتصال فشل).
class SetupRequiredApp extends StatelessWidget {
  final String message;
  const SetupRequiredApp({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: ListView(children: [
                const Icon(Icons.settings_suggest_rounded, size: 64, color: AppColors.gold),
                const SizedBox(height: 16),
                const Text('محتاج إعداد Firebase',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                const Text(
                  'افتح الملف lib/firebase_options.dart وحط قيمتين:\n'
                  '1) apiKey: الـ Web API Key (يبدأ بـ AIza)\n'
                  '2) appId: الـ App ID بتاع تطبيق Android (شكله 1:123456789012:android:xxxx)\n\n'
                  'أو شغّل setup.ps1 وهو هيسألك عليهم. بعدها اعمل flutter run تاني.',
                  style: TextStyle(fontSize: 17, height: 1.8),
                ),
                const SizedBox(height: 20),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: SelectableText(message,
                      style: const TextStyle(fontSize: 13, color: Colors.white70)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
