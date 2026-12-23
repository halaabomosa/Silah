import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';

/// ورقة بتسأل: الجلسة المكتملة دي فرض ولا سنة/نافلة؟
/// لو المستخدم قفلها من غير اختيار ("اسألني لاحقاً") مفيش حاجة بتتسجل.
Future<void> showClassifySheet(
    BuildContext context, WidgetRef ref, SessionEntry s) async {
  final tr = ref.read(trProvider);
  final messenger = ScaffoldMessenger.maybeOf(context);

  final result = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('classify_rakats').replaceAll('{n}', '${s.rakats}'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.gold),
              ),
              const SizedBox(height: 8),
              Text(tr('classify_q'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              Text(tr('classify_pick'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final p in kPrayers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton(
                    onPressed: () => Navigator.pop(c, 'fard:$p'),
                    child: Text(
                        tr('classify_fard').replaceAll('{p}', tr(p))),
                  ),
                ),
              const SizedBox(height: 4),
              OutlinedButton(
                onPressed: () => Navigator.pop(c, 'sunnah'),
                child: Text(tr('classify_sunnah')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(tr('classify_later')),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  if (result == null) return;
  final repo = ref.read(logRepoProvider);
  if (repo == null) return;

  try {
    if (result.startsWith('fard:')) {
      final p = result.substring(5);
      await repo.classifySession(s, fard: true, prayer: p);
      messenger?.showSnackBar(SnackBar(
          content: Text(tr('classify_saved_fard').replaceAll('{p}', tr(p)))));
    } else {
      await repo.classifySession(s, fard: false);
      messenger?.showSnackBar(SnackBar(
          content: Text(
              tr('classify_saved_sunnah').replaceAll('{n}', '${s.rakats}'))));
    }
  } catch (_) {
    messenger?.showSnackBar(const SnackBar(content: Text('تعذّر الحفظ، جرّب تاني')));
  }
}
