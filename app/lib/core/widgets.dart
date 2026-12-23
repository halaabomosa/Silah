import 'package:flutter/material.dart';
import 'ornaments.dart';
import 'theme.dart';

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Rounded premium card: deep navy with a gold hairline in dark mode,
/// warm ivory with a gold hairline in light mode. Same API as before.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final radius = BorderRadius.circular(22);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        color: color,
        gradient: color != null
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? const [AppColors.navy700, AppColors.navy800]
                    : const [Color(0xFFFFFDF8), Color(0xFFFBF3E2)],
              ),
        border: Border.all(
            color: (dark ? AppColors.gold : AppColors.goldInk)
                .withValues(alpha: dark ? 0.18 : 0.2)),
        boxShadow: [
          BoxShadow(
            color: dark
                ? Colors.black.withValues(alpha: 0.28)
                : AppColors.goldDeep.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Soft cream card (used for quotes and Arabic text), readable in both modes.
class CreamCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const CreamCard(
      {super.key, required this.child, this.padding = const EdgeInsets.all(20)});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.ivory, AppColors.cream],
          ),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.55)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 8)),
          ],
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: AppColors.navy900),
          child: IconTheme.merge(
              data: const IconThemeData(color: AppColors.goldInk), child: child),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Row(children: [
        Transform.rotate(
          angle: 0.785,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
                color: cs.primary, borderRadius: BorderRadius.circular(1.5)),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(text,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                  color: cs.onSurface)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                cs.primary.withValues(alpha: 0.5),
                cs.primary.withValues(alpha: 0.0),
              ]),
            ),
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ]),
    );
  }
}

class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) => Center(
      child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.primary, strokeWidth: 2.6));
}

class ErrorBox extends StatelessWidget {
  final String message;
  final String retryLabel;
  final VoidCallback? onRetry;
  const ErrorBox(
      {super.key,
      required this.message,
      this.retryLabel = 'Retry',
      this.onRetry});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: cs.primary.withValues(alpha: 0.6), width: 1.5),
              color: cs.primary.withValues(alpha: 0.08),
            ),
            child: Icon(Icons.cloud_off_rounded, size: 40, color: cs.primary),
          ),
          const SizedBox(height: 16),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, height: 1.5)),
          if (onRetry != null) ...[
            const SizedBox(height: 20),
            ElevatedButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ]),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  const Pill(this.label, {super.key, required this.color, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: color.withValues(alpha: 0.55)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6)
          ],
          Flexible(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ),
        ]),
      );
}

/// Gold-ringed circular icon, as used for the quick actions.
class GoldRingIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final bool filled;
  const GoldRingIcon(this.icon, {super.key, this.size = 58, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: filled
            ? AppColors.goldGradient
            : RadialGradient(colors: dark
                ? [AppColors.navy600, AppColors.navy800]
                : [Colors.white, const Color(0xFFF6ECD6)]),
        border: Border.all(color: cs.primary.withValues(alpha: 0.85), width: 1.4),
        boxShadow: [
          BoxShadow(
              color: AppColors.gold.withValues(alpha: dark ? 0.18 : 0.15),
              blurRadius: 14,
              spreadRadius: 1),
        ],
      ),
      child: Icon(icon,
          size: size * 0.46, color: filled ? AppColors.navy900 : cs.primary),
    );
  }
}

/// Full-screen midnight gradient with subtle stars, an optional geometric
/// pattern and an optional mosque skyline along the bottom.
/// In light mode it becomes a warm ivory backdrop with faint gold details.
class IslamicBackdrop extends StatelessWidget {
  final Widget child;
  final bool mosque;
  final bool pattern;
  final double mosqueHeight;
  const IslamicBackdrop({
    super.key,
    required this.child,
    this.mosque = false,
    this.pattern = false,
    this.mosqueHeight = 150,
  });

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [AppColors.navy950, AppColors.navy900, AppColors.navy800]
              : const [Color(0xFFFBF6EA), Color(0xFFF7F1E1), Color(0xFFF1E6CC)],
        ),
      ),
      child: Stack(children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: dark
                    ? const StarfieldPainter(color: AppColors.cream, density: 0.9)
                    : StarfieldPainter(
                        color: AppColors.goldDeep.withValues(alpha: 0.6),
                        density: 0.35),
              ),
            ),
          ),
        ),
        if (pattern)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: GeometricPatternPainter(
                      color: (dark ? AppColors.gold : AppColors.goldInk)
                          .withValues(alpha: dark ? 0.045 : 0.06)),
                ),
              ),
            ),
          ),
        if (mosque)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: mosqueHeight,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: MosqueSkylinePainter(
                    color: dark
                        ? AppColors.navy950.withValues(alpha: 0.9)
                        : AppColors.goldDeep.withValues(alpha: 0.16),
                    windowColor: dark ? AppColors.gold.withValues(alpha: 0.55) : null,
                    topGlow: dark ? AppColors.gold.withValues(alpha: 0.35) : null,
                  ),
                ),
              ),
            ),
          ),
        Positioned.fill(child: child),
      ]),
    );
  }
}

/// Premium gold-gradient pill button. Behaves like an ElevatedButton
/// (pass null to [onPressed] to disable it).
class GoldButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final Widget? icon;
  final double height;
  const GoldButton(
      {super.key,
      required this.onPressed,
      required this.child,
      this.icon,
      this.height = 56});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled ? 1 : 0.55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.goldGradient,
          borderRadius: BorderRadius.circular(height),
          boxShadow: [
            BoxShadow(
                color: AppColors.gold.withValues(alpha: enabled ? 0.35 : 0.1),
                blurRadius: 18,
                offset: const Offset(0, 6)),
          ],
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: AppColors.navy900,
            disabledForegroundColor: AppColors.navy900,
            minimumSize: Size(64, height),
            elevation: 0,
          ),
          child: icon == null
              ? child
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  icon!,
                  const SizedBox(width: 8),
                  Flexible(child: child),
                ]),
        ),
      ),
    );
  }
}

/// Gentle fade + rise used when a screen's content first appears.
class FadeInUp extends StatelessWidget {
  final Widget child;
  final int delayMs;
  const FadeInUp({super.key, required this.child, this.delayMs = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 650 + delayMs),
        curve: Interval(delayMs / (650 + delayMs), 1, curve: Curves.easeOutCubic),
        builder: (c, v, ch) => Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: ch),
        ),
        child: child,
      );
}
