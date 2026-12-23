import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';

/// Decorative Islamic illustrations drawn in code (no image assets / packages).
/// Everything here is purely visual and stateless.

// ---------------------------------------------------------------------------
// Stars
// ---------------------------------------------------------------------------
class StarfieldPainter extends CustomPainter {
  final Color color;
  final double density; // stars per 10,000 px²
  final int seed;
  const StarfieldPainter(
      {this.color = Colors.white, this.density = 1.1, this.seed = 7});

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(seed);
    final n = (size.width * size.height / 10000 * density).clamp(0, 260).toInt();
    final p = Paint();
    for (var i = 0; i < n; i++) {
      final o = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final r = 0.4 + rnd.nextDouble() * 1.1;
      p.color = color.withValues(alpha: 0.15 + rnd.nextDouble() * 0.55);
      canvas.drawCircle(o, r, p);
    }
    // a few four-point sparkles
    final sp = Paint()..color = color.withValues(alpha: 0.7);
    for (var i = 0; i < max(2, n ~/ 40); i++) {
      final c = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height * 0.7);
      final s = 2.5 + rnd.nextDouble() * 3;
      final path = Path()
        ..moveTo(c.dx, c.dy - s)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s)
        ..close();
      canvas.drawPath(path, sp);
    }
  }

  @override
  bool shouldRepaint(covariant StarfieldPainter old) =>
      old.color != color || old.density != density || old.seed != seed;
}

// ---------------------------------------------------------------------------
// Crescent moon
// ---------------------------------------------------------------------------
class CrescentPainter extends CustomPainter {
  final Color color;
  final bool glow;
  const CrescentPainter({this.color = AppColors.goldLight, this.glow = true});

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = size.center(Offset.zero);
    if (glow) {
      canvas.drawCircle(
          c,
          r * 1.5,
          Paint()
            ..shader = RadialGradient(colors: [
              color.withValues(alpha: 0.35),
              color.withValues(alpha: 0.0),
            ]).createShader(Rect.fromCircle(center: c, radius: r * 1.5)));
    }
    final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.82));
    final inner = Path()
      ..addOval(Rect.fromCircle(
          center: c + Offset(r * 0.38, -r * 0.22), radius: r * 0.72));
    final moon = Path.combine(PathOperation.difference, outer, inner);
    canvas.drawPath(
        moon,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDeep],
          ).createShader(Rect.fromCircle(center: c, radius: r)));
  }

  @override
  bool shouldRepaint(covariant CrescentPainter old) =>
      old.color != color || old.glow != glow;
}

// ---------------------------------------------------------------------------
// Mosque skyline silhouette
// ---------------------------------------------------------------------------
class MosqueSkylinePainter extends CustomPainter {
  final Color color;
  final Color? windowColor;
  final Color? topGlow; // soft glow behind the domes (sunset / city lights)
  const MosqueSkylinePainter(
      {required this.color, this.windowColor, this.topGlow});

  static void _dome(Path p, double cx, double baseY, double r, double groundY) {
    p.addRect(Rect.fromLTRB(cx - r * 0.92, baseY, cx + r * 0.92, groundY));
    p.moveTo(cx - r, baseY);
    p.cubicTo(cx - r * 1.18, baseY - r * 0.95, cx - r * 0.25, baseY - r * 1.15,
        cx, baseY - r * 1.62);
    p.cubicTo(cx + r * 0.25, baseY - r * 1.15, cx + r * 1.18, baseY - r * 0.95,
        cx + r, baseY);
    p.close();
    // finial
    p.addRect(Rect.fromLTRB(cx - r * 0.035, baseY - r * 1.95, cx + r * 0.035, baseY - r * 1.55));
    p.addOval(Rect.fromCircle(center: Offset(cx, baseY - r * 1.98), radius: r * 0.07));
  }

  static void _minaret(Path p, double cx, double w, double topY, double groundY) {
    p.addRect(Rect.fromLTRB(cx - w / 2, topY, cx + w / 2, groundY));
    final span = groundY - topY;
    for (final f in const [0.18, 0.45]) {
      final y = topY + span * f;
      p.addRect(Rect.fromLTRB(cx - w * 0.85, y, cx + w * 0.85, y + w * 0.35));
    }
    p.moveTo(cx - w * 0.62, topY);
    p.lineTo(cx, topY - w * 2.3);
    p.lineTo(cx + w * 0.62, topY);
    p.close();
    p.addOval(Rect.fromCircle(center: Offset(cx, topY - w * 2.55), radius: w * 0.22));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final ground = h;
    if (topGlow != null) {
      final rect = Rect.fromCircle(center: Offset(w * 0.5, h * 0.55), radius: w * 0.45);
      canvas.drawOval(
          rect,
          Paint()
            ..shader = RadialGradient(colors: [
              topGlow!.withValues(alpha: 0.45),
              topGlow!.withValues(alpha: 0.0),
            ]).createShader(rect));
    }
    final p = Path();
    // low skyline / wall
    p.addRect(Rect.fromLTRB(0, h * 0.86, w, ground));
    p.addRect(Rect.fromLTRB(w * 0.22, h * 0.66, w * 0.78, ground));
    // domes
    // radii are capped by the height so wide/short canvases never clip
    _dome(p, w * 0.5, h * 0.54, min(w * 0.115, h * 0.26), ground);
    _dome(p, w * 0.31, h * 0.68, min(w * 0.065, h * 0.32), ground);
    _dome(p, w * 0.69, h * 0.68, min(w * 0.065, h * 0.32), ground);
    _dome(p, w * 0.07, h * 0.82, min(w * 0.04, h * 0.38), ground);
    _dome(p, w * 0.93, h * 0.82, min(w * 0.04, h * 0.38), ground);
    // minarets
    final mw = min(w * 0.026, h * 0.09);
    _minaret(p, w * 0.17, mw, h * 0.26, ground);
    _minaret(p, w * 0.83, mw, h * 0.26, ground);
    _minaret(p, w * 0.395, mw * 0.62, h * 0.44, ground);
    _minaret(p, w * 0.605, mw * 0.62, h * 0.44, ground);
    canvas.drawPath(p, Paint()..color = color);

    if (windowColor != null) {
      final wp = Paint()..color = windowColor!;
      final glowP = Paint()
        ..color = windowColor!.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      void arch(double cx, double top, double ww, double hh) {
        final r = RRect.fromRectAndCorners(
            Rect.fromLTWH(cx - ww / 2, top, ww, hh),
            topLeft: Radius.circular(ww / 2),
            topRight: Radius.circular(ww / 2));
        canvas.drawRRect(r, glowP);
        canvas.drawRRect(r, wp);
      }

      final ww = w * 0.014;
      for (var i = 0; i < 9; i++) {
        arch(w * (0.27 + i * 0.0575), h * 0.76, ww, h * 0.06);
      }
      arch(w * 0.5, h * 0.66, w * 0.03, h * 0.12);
    }
  }

  @override
  bool shouldRepaint(covariant MosqueSkylinePainter old) =>
      old.color != color || old.windowColor != windowColor || old.topGlow != topGlow;
}

// ---------------------------------------------------------------------------
// Arch logo (Silah mark)
// ---------------------------------------------------------------------------
class ArchLogoPainter extends CustomPainter {
  final Color color;
  const ArchLogoPainter({this.color = AppColors.gold});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final shader = AppColors.goldGradient.createShader(Offset.zero & size);
    final stroke = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.07
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // pointed outer arch
    final arch = Path()
      ..moveTo(w * 0.1, h)
      ..lineTo(w * 0.1, h * 0.42)
      ..cubicTo(w * 0.1, h * 0.2, w * 0.38, h * 0.12, w * 0.5, h * 0.02)
      ..cubicTo(w * 0.62, h * 0.12, w * 0.9, h * 0.2, w * 0.9, h * 0.42)
      ..lineTo(w * 0.9, h);
    canvas.drawPath(arch, stroke);
    // small mosque inside
    final fill = Paint()..shader = shader;
    final m = Path()
      ..moveTo(w * 0.3, h)
      ..lineTo(w * 0.3, h * 0.66)
      ..cubicTo(w * 0.3, h * 0.5, w * 0.45, h * 0.5, w * 0.5, h * 0.4)
      ..cubicTo(w * 0.55, h * 0.5, w * 0.7, h * 0.5, w * 0.7, h * 0.66)
      ..lineTo(w * 0.7, h)
      ..close();
    final door = Path()
      ..addRRect(RRect.fromRectAndCorners(
          Rect.fromLTWH(w * 0.44, h * 0.78, w * 0.12, h * 0.22),
          topLeft: Radius.circular(w * 0.06),
          topRight: Radius.circular(w * 0.06)));
    canvas.drawPath(Path.combine(PathOperation.difference, m, door), fill);
    canvas.drawRect(Rect.fromLTWH(w * 0.49, h * 0.3, w * 0.02, h * 0.1), fill);
  }

  @override
  bool shouldRepaint(covariant ArchLogoPainter old) => old.color != color;
}

// ---------------------------------------------------------------------------
// Faint geometric pattern (8-point stars)
// ---------------------------------------------------------------------------
class GeometricPatternPainter extends CustomPainter {
  final Color color;
  final double cell;
  const GeometricPatternPainter({required this.color, this.cell = 56});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    final r = cell * 0.32;
    for (double y = 0; y < size.height + cell; y += cell) {
      for (double x = 0; x < size.width + cell; x += cell) {
        final c = Offset(x, y);
        final sq1 = Path()..addRect(Rect.fromCircle(center: c, radius: r * 0.72));
        canvas.drawPath(sq1, p);
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(pi / 4);
        canvas.drawRect(Rect.fromCircle(center: Offset.zero, radius: r * 0.72), p);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant GeometricPatternPainter old) =>
      old.color != color || old.cell != cell;
}

// ---------------------------------------------------------------------------
// Kaaba illustration
// ---------------------------------------------------------------------------
class KaabaPainter extends CustomPainter {
  const KaabaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // top face
    final top = Path()
      ..moveTo(w * 0.5, h * 0.06)
      ..lineTo(w * 0.95, h * 0.24)
      ..lineTo(w * 0.5, h * 0.4)
      ..lineTo(w * 0.05, h * 0.24)
      ..close();
    // left / right faces
    final left = Path()
      ..moveTo(w * 0.05, h * 0.24)
      ..lineTo(w * 0.5, h * 0.4)
      ..lineTo(w * 0.5, h * 0.96)
      ..lineTo(w * 0.05, h * 0.8)
      ..close();
    final right = Path()
      ..moveTo(w * 0.95, h * 0.24)
      ..lineTo(w * 0.5, h * 0.4)
      ..lineTo(w * 0.5, h * 0.96)
      ..lineTo(w * 0.95, h * 0.8)
      ..close();
    canvas.drawPath(
        Path()
          ..addPath(top, Offset.zero)
          ..addPath(left, Offset.zero)
          ..addPath(right, Offset.zero),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.drawPath(top, Paint()..color = const Color(0xFF2A2A2E));
    canvas.drawPath(left, Paint()..color = const Color(0xFF111114));
    canvas.drawPath(right, Paint()..color = const Color(0xFF1B1B20));

    // gold band (hizam)
    final gold = Paint()..shader = AppColors.goldGradient.createShader(Offset.zero & size);
    final bandL = Path()
      ..moveTo(w * 0.05, h * 0.33)
      ..lineTo(w * 0.5, h * 0.49)
      ..lineTo(w * 0.5, h * 0.55)
      ..lineTo(w * 0.05, h * 0.39)
      ..close();
    final bandR = Path()
      ..moveTo(w * 0.95, h * 0.33)
      ..lineTo(w * 0.5, h * 0.49)
      ..lineTo(w * 0.5, h * 0.55)
      ..lineTo(w * 0.95, h * 0.39)
      ..close();
    canvas.drawPath(bandL, gold);
    canvas.drawPath(bandR, gold);
    // door
    final door = Path()
      ..moveTo(w * 0.64, h * 0.62)
      ..lineTo(w * 0.76, h * 0.575)
      ..lineTo(w * 0.76, h * 0.82)
      ..lineTo(w * 0.64, h * 0.865)
      ..close();
    canvas.drawPath(door, gold);
    // edge highlight
    canvas.drawLine(Offset(w * 0.5, h * 0.4), Offset(w * 0.5, h * 0.96),
        Paint()
          ..color = AppColors.gold.withValues(alpha: 0.35)
          ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(covariant KaabaPainter old) => false;
}

// ---------------------------------------------------------------------------
// Prayer beads (misbaha) illustration
// ---------------------------------------------------------------------------
/// Draws [total] beads on a gentle ellipse, with the first [lit] beads glowing
/// gold to visualise progress. Purely visual.
class BeadsArcPainter extends CustomPainter {
  final int total;
  final int lit;
  final bool full;
  final Color bead;
  final Color litColor;
  const BeadsArcPainter({
    required this.total,
    required this.lit,
    required this.full,
    this.bead = const Color(0xFF7A4A2A),
    this.litColor = AppColors.gold,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.42);
    final rx = size.width * 0.42;
    final ry = size.height * 0.34;
    final br = min(size.width / (total * 0.75), size.height * 0.11).clamp(3.0, 12.0);
    // string
    canvas.drawOval(
        Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
        Paint()
          ..color = const Color(0xFF4A2E1A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4);
    // tassel at the bottom
    final tTop = c + Offset(0, ry);
    final tassel = Paint()
      ..color = litColor.withValues(alpha: 0.85)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var k = -3; k <= 3; k++) {
      canvas.drawLine(tTop + Offset(0, br * 1.6),
          tTop + Offset(k * br * 0.35, br * 4.2), tassel);
    }
    canvas.drawCircle(tTop + Offset(0, br * 1.5), br * 0.9, Paint()..color = litColor);

    for (var i = 0; i < total; i++) {
      // start at the bottom (near the tassel) and go clockwise
      final a = pi / 2 + 2 * pi * (i + 0.5) / total;
      final o = c + Offset(cos(a) * rx, sin(a) * ry);
      final active = full || i < lit;
      final col = active ? litColor : bead;
      final rect = Rect.fromCircle(center: o, radius: br);
      if (active) {
        canvas.drawCircle(
            o,
            br * 1.6,
            Paint()
              ..color = litColor.withValues(alpha: 0.25)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      }
      canvas.drawCircle(
          o,
          br,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.4, -0.5),
              colors: [Color.lerp(col, Colors.white, 0.45)!, col, Color.lerp(col, Colors.black, 0.35)!],
              stops: const [0.0, 0.55, 1.0],
            ).createShader(rect));
    }
  }

  @override
  bool shouldRepaint(covariant BeadsArcPainter old) =>
      old.total != total || old.lit != lit || old.full != full ||
      old.bead != bead || old.litColor != litColor;
}
