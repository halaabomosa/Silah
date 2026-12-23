import 'package:flutter/material.dart';

/// Midnight Blue & Gold palette.
/// The original names (navy900, navy700, steel, gold, cream, mist, ok, bad)
/// are kept so every existing reference keeps working.
class AppColors {
  static const navy950 = Color(0xFF060E22);
  static const navy900 = Color(0xFF0A1630);
  static const navy800 = Color(0xFF0F1F45);
  static const navy700 = Color(0xFF14264D);
  static const navy600 = Color(0xFF1C3263);
  static const steel = Color(0xFF5C7499);
  static const steelLight = Color(0xFF8DA2C4);
  static const gold = Color(0xFFE3B55B);
  static const goldLight = Color(0xFFF3D28C);
  static const goldDeep = Color(0xFFB98A2F);
  static const goldInk = Color(0xFF8A6214); // gold readable on light surfaces
  static const cream = Color(0xFFF4EAD0);
  static const ivory = Color(0xFFFBF6EA);
  static const mist = Color(0xFFE7ECF4);
  static const ok = Color(0xFF5FCB8A);
  static const bad = Color(0xFFFF8A80);

  // Sunset tones used by the "next prayer" hero card.
  static const dusk1 = Color(0xFF2B2A5C);
  static const dusk2 = Color(0xFF7A4A6B);
  static const dusk3 = Color(0xFFD98C4E);

  static const goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldLight, gold, goldDeep],
  );
}

class AppTheme {
  static ThemeData dark() => _build(
        const ColorScheme.dark(
          primary: AppColors.gold,
          onPrimary: AppColors.navy900,
          secondary: AppColors.steel,
          onSecondary: Colors.white,
          surface: AppColors.navy700,
          onSurface: AppColors.cream,
          surfaceContainerHighest: AppColors.navy600,
          outline: Color(0xFF3A4E78),
          outlineVariant: Color(0xFF26386A),
          error: Color(0xFFFF8A80),
        ),
        AppColors.navy900,
        Brightness.dark,
      );

  static ThemeData light() => _build(
        const ColorScheme.light(
          primary: AppColors.goldInk,
          onPrimary: Colors.white,
          secondary: AppColors.steel,
          onSecondary: Colors.white,
          surface: Color(0xFFFFFCF4),
          onSurface: AppColors.navy900,
          surfaceContainerHighest: Color(0xFFF1E7CF),
          outline: Color(0xFFD9C69A),
          outlineVariant: Color(0xFFEADFC4),
          error: Color(0xFFB3261E),
        ),
        const Color(0xFFF7F1E1),
        Brightness.light,
      );

  static ThemeData _build(ColorScheme cs, Color bg, Brightness b) {
    final dark = b == Brightness.dark;
    final hairline = dark
        ? AppColors.gold.withValues(alpha: 0.22)
        : AppColors.goldInk.withValues(alpha: 0.25);
    final base = ThemeData(useMaterial3: true, colorScheme: cs, brightness: b);
    final text = base.textTheme.apply(
      bodyColor: cs.onSurface,
      displayColor: cs.onSurface,
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: hairline),
    );

    return base.copyWith(
      scaffoldBackgroundColor: bg,
      textTheme: text,
      dividerColor: hairline,
      dividerTheme: DividerThemeData(color: hairline, thickness: 1, space: 20),
      iconTheme: IconThemeData(color: cs.onSurface.withValues(alpha: 0.85)),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: cs.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
            color: cs.onSurface,
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3),
        iconTheme: IconThemeData(color: cs.primary),
        actionsIconTheme: IconThemeData(color: cs.primary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          disabledBackgroundColor: cs.primary.withValues(alpha: 0.35),
          disabledForegroundColor: cs.onPrimary.withValues(alpha: 0.7),
          minimumSize: const Size(64, 56),
          elevation: 3,
          shadowColor: AppColors.gold.withValues(alpha: 0.45),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 0.3),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.primary,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: cs.primary.withValues(alpha: 0.7)),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: dark ? AppColors.navy700 : cs.surface,
        selectedColor: cs.primary,
        disabledColor: cs.onSurface.withValues(alpha: 0.1),
        side: BorderSide(color: hairline),
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w700),
        secondaryLabelStyle:
            TextStyle(color: cs.onPrimary, fontWeight: FontWeight.w800),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected)
                  ? cs.primary
                  : (dark ? AppColors.navy800 : cs.surface)),
          foregroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return s.contains(WidgetState.selected) ? cs.onPrimary : cs.onSurface;
          }),
          iconColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected) ? cs.onPrimary : cs.primary),
          side: WidgetStatePropertyAll(BorderSide(color: hairline)),
          textStyle: const WidgetStatePropertyAll(
              TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? (dark ? AppColors.navy900 : Colors.white)
                : (dark ? AppColors.steelLight : AppColors.steel)),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? cs.primary
                : (dark ? AppColors.navy800 : const Color(0xFFEDE4CF))),
        trackOutlineColor: WidgetStatePropertyAll(hairline),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? cs.primary : null),
        checkColor: WidgetStatePropertyAll(cs.onPrimary),
        side: BorderSide(color: cs.primary.withValues(alpha: 0.7), width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: cs.primary,
        linearTrackColor: dark
            ? AppColors.navy900.withValues(alpha: 0.7)
            : const Color(0xFFEDE4CF),
        circularTrackColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? AppColors.navy800 : Colors.white,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
            borderSide: BorderSide(color: cs.primary, width: 1.6)),
        labelStyle: TextStyle(color: cs.onSurface.withValues(alpha: 0.75)),
        floatingLabelStyle: TextStyle(color: cs.primary),
        prefixIconColor: cs.primary,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: cs.primary,
        textColor: cs.onSurface,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? AppColors.navy800 : AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: hairline),
        ),
        titleTextStyle: TextStyle(
            color: cs.onSurface, fontSize: 21, fontWeight: FontWeight.w800),
        contentTextStyle: TextStyle(
            color: cs.onSurface.withValues(alpha: 0.85),
            fontSize: 16,
            height: 1.5),
        iconColor: cs.primary,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? AppColors.navy800 : AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: cs.primary.withValues(alpha: 0.6),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          side: BorderSide(color: hairline),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? AppColors.cream : AppColors.navy800,
        contentTextStyle: TextStyle(
            color: dark ? AppColors.navy900 : AppColors.cream,
            fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: cs.primary,
        unselectedLabelColor: cs.onSurface.withValues(alpha: 0.6),
        indicatorColor: cs.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: hairline,
        labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        unselectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: dark ? AppColors.cream : AppColors.navy800,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: TextStyle(color: dark ? AppColors.navy900 : AppColors.cream),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: dark ? AppColors.navy800 : AppColors.ivory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? AppColors.navy950 : AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: cs.primary.withValues(alpha: dark ? 0.16 : 0.14),
        indicatorShape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
              color: s.contains(WidgetState.selected)
                  ? cs.primary
                  : cs.onSurface.withValues(alpha: 0.6),
              size: 26,
            )),
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontSize: 12,
              color: s.contains(WidgetState.selected)
                  ? cs.primary
                  : cs.onSurface.withValues(alpha: 0.65),
              fontWeight: s.contains(WidgetState.selected)
                  ? FontWeight.w800
                  : FontWeight.w600,
            )),
      ),
    );
  }
}
