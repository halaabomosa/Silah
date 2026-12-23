import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/ornaments.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/providers.dart';

class TasbihScreen extends ConsumerStatefulWidget {
  const TasbihScreen({super.key});
  @override
  ConsumerState<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends ConsumerState<TasbihScreen> {
  int _count = 0;
  int _goal = 33;

  @override
  void initState() {
    super.initState();
    final p = ref.read(sharedPrefsProvider);
    _count = p.getInt('tasbih_count') ?? 0;
    _goal = p.getInt('tasbih_goal') ?? 33;
  }

  void _save() {
    final p = ref.read(sharedPrefsProvider);
    p.setInt('tasbih_count', _count);
    p.setInt('tasbih_goal', _goal);
  }

  void _tap() {
    setState(() => _count++);
    if (_goal > 0 && _count % _goal == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final cs = Theme.of(context).colorScheme;
    const n = 33;
    final lit = _goal == 0 ? _count % n : (_count % _goal) * n ~/ _goal;
    final full = _goal > 0 && _count > 0 && _count % _goal == 0;
    final frac = _goal == 0
        ? (_count % n) / n
        : (full ? 1.0 : (_count % _goal) / _goal);
    return IslamicBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(tr('tasbih'))),
        body: SafeArea(
          child: Column(children: [
            const SizedBox(height: 6),
            Wrap(spacing: 10, alignment: WrapAlignment.center, children: [
              for (final g in const [33, 99, 100, 0])
                ChoiceChip(
                  label: Text(g == 0 ? '∞' : '$g'),
                  selected: _goal == g,
                  onSelected: (_) {
                    setState(() => _goal = g);
                    _save();
                  },
                ),
            ]),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _tap,
                child: LayoutBuilder(builder: (context, box) {
                  final d = min(box.maxWidth * 0.62, box.maxHeight * 0.64)
                      .clamp(120.0, 300.0);
                  final beadsH = min(box.maxHeight - d - 32, d * 0.55);
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: d + 28,
                        height: d + 28,
                        child: CustomPaint(
                          painter: _ProgressRingPainter(
                              value: frac, color: AppColors.gold, track: cs.primary.withValues(alpha: 0.15)),
                          child: Center(
                            child: Container(
                              width: d,
                              height: d,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const RadialGradient(
                                  center: Alignment(-0.2, -0.3),
                                  colors: [Color(0xFFFFFBF0), AppColors.cream, Color(0xFFE9D7AE)],
                                  stops: [0.0, 0.7, 1.0],
                                ),
                                border: Border.all(color: AppColors.gold, width: 4),
                                boxShadow: [
                                  BoxShadow(
                                      color: AppColors.gold.withValues(alpha: 0.35),
                                      blurRadius: 30,
                                      spreadRadius: 2),
                                ],
                              ),
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  transitionBuilder: (ch, a) =>
                                      ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(a), child: ch),
                                  child: FittedBox(
                                    key: ValueKey(_count),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      child: Text('$_count',
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(
                                              fontSize: d * 0.3,
                                              height: 1.05,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.navy900)),
                                    ),
                                  ),
                                ),
                                if (_goal > 0)
                                  Text('/ $_goal',
                                      textDirection: TextDirection.ltr,
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.goldInk)),
                                Text(tr('times'),
                                    style: TextStyle(
                                        fontSize: 15,
                                        color: AppColors.navy900.withValues(alpha: 0.7))),
                              ]),
                            ),
                          ),
                        ),
                      ),
                      if (beadsH > 40) const SizedBox(height: 4),
                      if (beadsH > 40)
                        SizedBox(
                          width: min(box.maxWidth * 0.78, 340),
                          height: beadsH,
                          child: CustomPaint(
                            painter: BeadsArcPainter(total: n, lit: lit, full: full),
                          ),
                        ),
                    ],
                  );
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: CreamCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Column(children: [
                  Text(tr('tasbih_quote'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: ref.watch(settingsProvider).lang == 'ar' ? null : 'serif',
                          fontSize: 17,
                          height: 1.5,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text('— ${tr('tasbih_quote_ref')}',
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.goldInk,
                          fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            Text(tr('tap_to_count'),
                style: TextStyle(color: cs.onSurface.withValues(alpha: 0.7))),
            TextButton.icon(
              onPressed: () {
                setState(() => _count = 0);
                _save();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: Text(tr('reset')),
            ),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }
}

/// Gold progress ring around the counter (visual only).
class _ProgressRingPainter extends CustomPainter {
  final double value;
  final Color color, track;
  _ProgressRingPainter({required this.value, required this.color, required this.track});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 4;
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = track
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
    if (value <= 0) return;
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -pi / 2,
        2 * pi * value,
        false,
        Paint()
          ..shader = const SweepGradient(
            colors: [AppColors.goldDeep, AppColors.goldLight, AppColors.gold],
          ).createShader(Rect.fromCircle(center: c, radius: r))
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 5);
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter old) =>
      old.value != value || old.color != color || old.track != track;
}
