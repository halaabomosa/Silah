import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';

/// لوجو صلة: قوس محراب + مسجد بقبة + هلال. نفس شكل أيقونة التطبيق بالظبط.
/// بيترسم جوه مساحة نسبتها 400×500.
class SilahLogoPainter extends CustomPainter {
  const SilahLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / 400, size.height / 500);
    canvas.save();
    canvas.translate((size.width - 400 * s) / 2, (size.height - 500 * s) / 2);
    canvas.scale(s);

    final shader =
        AppColors.goldGradient.createShader(const Rect.fromLTWH(0, 0, 400, 500));
    final stroke = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 32
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..shader = shader;

    final arch = Path()
      ..moveTo(20, 500)
      ..lineTo(20, 215)
      ..cubicTo(20, 105, 150, 62, 200, 14)
      ..cubicTo(250, 62, 380, 105, 380, 215)
      ..lineTo(380, 500);
    canvas.drawPath(arch, stroke);

    final mosque = Path()
      ..moveTo(110, 500)
      ..lineTo(110, 360)
      ..cubicTo(110, 300, 165, 290, 200, 235)
      ..cubicTo(235, 290, 290, 300, 290, 360)
      ..lineTo(290, 500)
      ..close();
    final door = Path()
      ..addRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(178, 420, 44, 80),
          topLeft: const Radius.circular(22), topRight: const Radius.circular(22)));
    canvas.drawPath(Path.combine(PathOperation.difference, mosque, door), fill);

    canvas.drawRect(const Rect.fromLTWH(196, 214, 8, 24), fill);

    final outer = Path()
      ..addOval(Rect.fromCircle(center: const Offset(200, 174), radius: 46));
    final inner = Path()
      ..addOval(Rect.fromCircle(center: const Offset(216, 164), radius: 38));
    canvas.drawPath(Path.combine(PathOperation.difference, outer, inner), fill);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SilahLogoPainter old) => false;
}
