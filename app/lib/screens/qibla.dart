import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/cities.dart';
import '../core/ornaments.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/providers.dart';
import '../logic/qibla.dart';

class QiblaScreen extends ConsumerStatefulWidget {
  const QiblaScreen({super.key});
  @override
  ConsumerState<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends ConsumerState<QiblaScreen> {
  bool _wasAligned = false;

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final s = ref.watch(settingsProvider);
    final qibla = qiblaBearing(s.lat, s.lng);
    final stream = FlutterCompass.events;
    final city = cityById(s.cityId);
    final place = s.useGps
        ? tr('my_location')
        : (s.lang == 'ar' ? city?.ar : city?.en) ?? '';

    return IslamicBackdrop(
      mosque: true,
      mosqueHeight: 170,
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(tr('qibla'))),
      body: SafeArea(child: stream == null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(tr('no_compass'), textAlign: TextAlign.center)))
          : StreamBuilder<CompassEvent>(
              stream: stream,
              builder: (c, snap) {
                final heading = snap.data?.heading;
                if (heading == null) {
                  return const Loading();
                }
                final diff = ((qibla - heading + 540) % 360) - 180;
                final aligned = diff.abs() < 3;
                if (aligned && !_wasAligned) HapticFeedback.mediumImpact();
                _wasAligned = aligned;
                return LayoutBuilder(builder: (context, box) {
                  final compact = box.maxHeight < 560;
                  return Column(children: [
                    const SizedBox(height: 8),
                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Stack(alignment: Alignment.center, children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _CompassPainter(
                                    heading: heading,
                                    qibla: qibla,
                                    aligned: aligned,
                                    ring: Theme.of(context).colorScheme.secondary,
                                    accent: AppColors.gold,
                                    text: AppColors.cream,
                                  ),
                                ),
                              ),
                              const FractionallySizedBox(
                                widthFactor: 0.3,
                                heightFactor: 0.3,
                                child: CustomPaint(painter: KaabaPainter()),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                    Text('${qibla.round()}°',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                            fontSize: compact ? 44 : 56,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.onSurface)),
                    Text(tr('toward_makkah'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.75))),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Text(
                          aligned ? tr('facing_qibla') : tr('calibrate_hint'),
                          key: ValueKey(aligned),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: aligned ? FontWeight.w800 : FontWeight.w500,
                              color: aligned ? AppColors.ok : null),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                      child: _PlaceCard(place: place, aligned: aligned),
                    ),
                  ]);
                });
              },
            )),
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  final String place;
  final bool aligned;
  const _PlaceCard({required this.place, required this.aligned});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: dark
              ? AppColors.navy800.withValues(alpha: 0.85)
              : AppColors.ivory.withValues(alpha: 0.92),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
        ),
        child: Row(children: [
          Icon(Icons.place_rounded, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(place,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          Icon(
            aligned ? Icons.check_circle_rounded : Icons.explore_rounded,
            color: aligned ? AppColors.ok : Theme.of(context).colorScheme.primary,
          ),
        ]),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double heading, qibla;
  final bool aligned;
  final Color ring, accent, text;
  _CompassPainter({
    required this.heading,
    required this.qibla,
    required this.aligned,
    required this.ring,
    required this.accent,
    required this.text,
  });

  void _label(Canvas canvas, String t, Offset o, Color color, double size) {
    final tp = TextPainter(
      text: TextSpan(
          text: t,
          style: TextStyle(
              color: color,
              fontSize: size,
              fontWeight: FontWeight.w700,
              fontFamily: 'serif')),
      textDirection: TextDirection.ltr,
    )..layout();
    // keep letters upright relative to the ring
    tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 16;
    final pointer = aligned ? AppColors.ok : accent;

    // soft halo + midnight disc
    canvas.drawCircle(
        c,
        r * 1.12,
        Paint()
          ..shader = RadialGradient(colors: [
            pointer.withValues(alpha: aligned ? 0.35 : 0.18),
            pointer.withValues(alpha: 0.0),
          ]).createShader(Rect.fromCircle(center: c, radius: r * 1.12)));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = const RadialGradient(colors: [
            Color(0xFF2B4380),
            AppColors.navy700,
            AppColors.navy900,
          ], stops: [
            0.0,
            0.55,
            1.0
          ]).createShader(Rect.fromCircle(center: c, radius: r)));

    final goldStroke = Paint()
      ..shader = AppColors.goldGradient
          .createShader(Rect.fromCircle(center: c, radius: r))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawCircle(c, r, goldStroke);
    canvas.drawCircle(
        c,
        r * 0.8,
        Paint()
          ..color = accent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // ring that turns with the phone heading (north)
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-heading * pi / 180);
    for (var a = 0; a < 360; a += 5) {
      final major = a % 30 == 0;
      canvas.save();
      canvas.rotate(a * pi / 180);
      canvas.drawLine(
          Offset(0, -r + 4),
          Offset(0, -r + (major ? 16 : 9)),
          Paint()
            ..color = accent.withValues(alpha: major ? 0.9 : 0.4)
            ..strokeWidth = major ? 2 : 1);
      canvas.restore();
    }
    // cardinal gold beads on the outer ring
    for (var a = 0; a < 4; a++) {
      final ang = a * pi / 2;
      final o = Offset(sin(ang) * r, -cos(ang) * r);
      canvas.drawCircle(o, 5.5, Paint()..color = accent);
      canvas.drawCircle(o, 2.2, Paint()..color = AppColors.navy900);
    }
    _label(canvas, 'N', Offset(0, -r * 0.66), accent, 24);
    _label(canvas, 'S', Offset(0, r * 0.66), text.withValues(alpha: 0.8), 19);
    _label(canvas, 'E', Offset(r * 0.66, 0), text.withValues(alpha: 0.8), 19);
    _label(canvas, 'W', Offset(-r * 0.66, 0), text.withValues(alpha: 0.8), 19);
    canvas.restore();

    // fixed marker = where the phone is pointing
    final top = Path()
      ..moveTo(c.dx, c.dy - r + 22)
      ..lineTo(c.dx - 6, c.dy - r + 10)
      ..lineTo(c.dx + 6, c.dy - r + 10)
      ..close();
    canvas.drawPath(top, Paint()..color = text.withValues(alpha: 0.85));

    // Qibla pointer
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate((qibla - heading) * pi / 180);
    canvas.drawLine(
        Offset(0, -r * 0.34),
        Offset(0, -r * 0.8),
        Paint()
          ..color = pointer.withValues(alpha: 0.85)
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round);
    final head = Path()
      ..moveTo(0, -r - 16)
      ..lineTo(-13, -r + 6)
      ..lineTo(0, -r)
      ..lineTo(13, -r + 6)
      ..close();
    canvas.drawPath(
        head,
        Paint()
          ..color = pointer.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawPath(head, Paint()..color = pointer);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CompassPainter old) =>
      old.heading != heading || old.qibla != qibla || old.aligned != aligned;
}
