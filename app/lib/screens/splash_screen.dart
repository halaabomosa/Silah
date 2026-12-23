import 'package:flutter/material.dart';
import '../core/silah_logo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// شاشة التحميل بعد السبلاش بتاع أندرويد: نفس اللوجو في نفس المكان،
/// وبعدين اسم التطبيق بيظهر تحته بنعومة.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(
        parent: _c, curve: const Interval(0.25, 1, curve: Curves.easeOut));
    return Scaffold(
      body: IslamicBackdrop(
        child: SafeArea(
          child: Stack(children: [
            // اللوجو في نص الشاشة بالظبط (زي سبلاش أندرويد)
            const Center(
              child: SizedBox(
                width: 100,
                height: 125,
                child: CustomPaint(painter: SilahLogoPainter()),
              ),
            ),
            Align(
              alignment: const Alignment(0, 0.32),
              child: FadeTransition(
                opacity: fade,
                child: const Text(
                  'silah',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 34,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w500,
                    color: AppColors.goldLight,
                  ),
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0, 0.85),
              child: FadeTransition(
                opacity: fade,
                child: const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.gold),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
