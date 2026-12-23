import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/providers.dart';

/// تحذير ثم مسح كل الإحصائيات (الصلوات والنقاط والسلسلة والشارات والتقارير).
Future<void> confirmAndReset(BuildContext context, WidgetRef ref) async {
  final tr = ref.read(trProvider);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.bad.withValues(alpha: 0.12),
          border: Border.all(color: AppColors.bad.withValues(alpha: 0.6), width: 1.5),
        ),
        child: const Icon(Icons.warning_amber_rounded, size: 40, color: AppColors.bad),
      ),
      title: Text(tr('reset_warn_title')),
      content: SingleChildScrollView(child: Text(tr('reset_warn_body'))),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false), child: Text(tr('cancel'))),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(tr('reset_confirm'),
              style: const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await ref
        .read(logRepoProvider)
        ?.resetAll()
        .timeout(const Duration(seconds: 10));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('reset_done'))));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('reset_failed'))));
    }
  }
}
