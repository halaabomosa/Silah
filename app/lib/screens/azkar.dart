import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/log_repository.dart';
import '../data/models.dart';
import '../data/providers.dart';

class AzkarScreen extends ConsumerStatefulWidget {
  const AzkarScreen({super.key});
  @override
  ConsumerState<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends ConsumerState<AzkarScreen> {
  String _cat = 'all';

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final s = ref.watch(settingsProvider);
    final data = ref.watch(azkarProvider);

    return IslamicBackdrop(
      pattern: true,
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(tr('azkar'))),
      body: data.when(
        loading: () => const Loading(),
        error: (e, _) => ErrorBox(
            message: tr('error_generic'),
            retryLabel: tr('retry'),
            onRetry: () => ref.invalidate(azkarProvider)),
        data: (d) {
          final items = d.items.where((z) {
            if (_cat == 'all') return true;
            if (_cat == 'fav') return s.favorites.contains(z.id);
            return z.category == _cat;
          }).toList();
          return Column(children: [
            SizedBox(
              height: 60,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  _chip('all', tr('all')),
                  _chip('fav', tr('favorites')),
                  for (final c in d.categories)
                    _chip(c.id, s.lang == 'ar' ? c.ar : c.en),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(child: Text(tr('empty_list')))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemCount: items.length + 1,
                      itemBuilder: (c, i) {
                        if (i == items.length) {
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(tr('reviewed_note'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(c).colorScheme.onSurface.withValues(alpha: 0.6))),
                          );
                        }
                        final z = items[i];
                        final fav = s.favorites.contains(z.id);
                        final rem = s.reminderIds.contains(z.id);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: AppCard(
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => ZikrDetailScreen(zikr: z))),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const _Ornament(),
                                const SizedBox(height: 8),
                                Text(z.arabic,
                                    textDirection: TextDirection.rtl,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 22, height: 1.9)),
                                if (z.translation.isNotEmpty && s.lang == 'en')
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(z.translation,
                                        style: TextStyle(
                                            height: 1.5,
                                            color: Theme.of(c).colorScheme.onSurface.withValues(alpha: 0.8))),
                                  ),
                                const SizedBox(height: 8),
                                const Divider(height: 16),
                                Row(children: [
                                  Pill('× ${z.repeat}', color: AppColors.gold),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(z.source,
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(c).colorScheme.onSurface.withValues(alpha: 0.65)),
                                        overflow: TextOverflow.ellipsis),
                                  ),
                                  IconButton(
                                    tooltip: tr('favorites'),
                                    onPressed: () => ref
                                        .read(settingsProvider.notifier)
                                        .toggleFavorite(z.id),
                                    icon: Icon(fav ? Icons.star_rounded : Icons.star_border_rounded,
                                        color: fav ? AppColors.gold : null),
                                  ),
                                  IconButton(
                                    tooltip: tr('reminder'),
                                    onPressed: () => ref
                                        .read(settingsProvider.notifier)
                                        .toggleReminder(z.id),
                                    icon: Icon(
                                        rem
                                            ? Icons.notifications_active_rounded
                                            : Icons.notifications_none_rounded,
                                        color: rem ? AppColors.gold : null),
                                  ),
                                ]),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ]);
        },
      ),
      ),
    );
  }

  Widget _chip(String id, String label) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ChoiceChip(
          label: Text(label),
          selected: _cat == id,
          onSelected: (_) => setState(() => _cat = id),
        ),
      );
}

class ZikrDetailScreen extends ConsumerStatefulWidget {
  final Zikr zikr;
  const ZikrDetailScreen({super.key, required this.zikr});
  @override
  ConsumerState<ZikrDetailScreen> createState() => _ZikrDetailState();
}

class _ZikrDetailState extends ConsumerState<ZikrDetailScreen> {
  late int _left = widget.zikr.repeat;
  bool _recorded = false;

  void _tap() {
    if (_left <= 0) return;
    setState(() => _left--);
    if (_left == 0) {
      HapticFeedback.heavyImpact();
      if (!_recorded) {
        _recorded = true;
        ref.read(logRepoProvider)?.markAzkarDay(todayKey());
      }
    } else {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final z = widget.zikr;
    final cs = Theme.of(context).colorScheme;
    final done = _left == 0;
    return IslamicBackdrop(
      pattern: true,
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(tr('azkar'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FadeInUp(
            child: CreamCard(
              padding: const EdgeInsets.all(22),
              child: Column(children: [
                const _Ornament(),
                const SizedBox(height: 10),
                Text(z.arabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 26, height: 2, color: AppColors.navy900)),
                if (z.source.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(z.source,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.goldInk,
                          fontWeight: FontWeight.w700)),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 28),
          Center(
            child: GestureDetector(
              onTap: _tap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.2, -0.3),
                    colors: done
                        ? [const Color(0xFFEFFFF4), const Color(0xFFCDEFD9)]
                        : [const Color(0xFFFFFBF0), AppColors.cream],
                  ),
                  border: Border.all(color: done ? AppColors.ok : AppColors.gold, width: 4),
                  boxShadow: [
                    BoxShadow(
                        color: (done ? AppColors.ok : AppColors.gold).withValues(alpha: 0.35),
                        blurRadius: 28,
                        spreadRadius: 2),
                  ],
                ),
                child: Center(
                  child: done
                      ? const Icon(Icons.check_rounded, size: 90, color: Color(0xFF2E9A5C))
                      : Text('$_left',
                          style: const TextStyle(
                              fontSize: 76, fontWeight: FontWeight.w800, color: AppColors.navy900)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
              child: Text(done ? tr('completed') : tr('tap_to_count'),
                  style: TextStyle(
                      fontWeight: done ? FontWeight.w800 : FontWeight.w500,
                      color: done ? AppColors.ok : cs.onSurface.withValues(alpha: 0.75)))),
          const SizedBox(height: 14),
          Center(
            child: TextButton.icon(
              onPressed: () => setState(() => _left = z.repeat),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(tr('reset')),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

/// Small gold ornament (line · diamond · line) used above zikr text.
class _Ornament extends StatelessWidget {
  const _Ornament();
  @override
  Widget build(BuildContext context) {
    const c = AppColors.gold;
    Widget line(bool rev) => Container(
          width: 38,
          height: 1.2,
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: rev
                    ? [c, c.withValues(alpha: 0)]
                    : [c.withValues(alpha: 0), c]),
          ),
        );
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      line(false),
      const SizedBox(width: 6),
      Transform.rotate(
        angle: 0.785,
        child: Container(width: 6, height: 6, color: c),
      ),
      const SizedBox(width: 6),
      line(true),
    ]);
  }
}
