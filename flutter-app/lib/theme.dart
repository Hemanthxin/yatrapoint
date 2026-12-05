import 'package:flutter/material.dart';

class Brand {
  static const green = Color(0xFF16A34A);
  static const greenDark = Color(0xFF15803D);
  static const forest = Color(0xFF0F3D2E);
  static const cream = Color(0xFFFAF6EC);
  static const sand = Color(0xFFF1EADB);
  static const ink = Color(0xFF0B1B2B);
  static const muted = Color(0xFF5B6675);
  static const navy = Color(0xFF1B3E7A);
  static const amber = Color(0xFFF59E0B);
  static const sunset = Color(0xFFF2A65A);

  static const serif = 'Fraunces';
  static const script = 'Caveat';

  /// Soft, warm shadow used on cards and floating elements.
  static List<BoxShadow> shadow([double strength = 1]) => [
        BoxShadow(
          color: const Color(0xFF3B2F1A).withAlpha((18 * strength).round()),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
        BoxShadow(
          color: const Color(0xFF3B2F1A).withAlpha((10 * strength).round()),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ink = dark ? const Color(0xFFF3EFE6) : Brand.ink;
  final surface = dark ? const Color(0xFF0E1612) : Brand.cream;
  final card = dark ? const Color(0xFF16211B) : Colors.white;
  final line = dark ? const Color(0xFF243229) : const Color(0xFFECE4D3);

  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.green,
    brightness: brightness,
    primary: dark ? const Color(0xFF4ADE80) : Brand.green,
    surface: surface,
    onSurface: ink,
  );

  final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      fontFamily: 'Inter');
  final t = base.textTheme.apply(bodyColor: ink, displayColor: ink);
  TextStyle? serif(TextStyle? s,
          {FontWeight w = FontWeight.w700, double? spacing}) =>
      s?.copyWith(
          fontFamily: Brand.serif,
          fontWeight: w,
          letterSpacing: spacing ?? -0.3,
          height: 1.15);

  final textTheme = t.copyWith(
    displayLarge: serif(t.displayLarge),
    displayMedium: serif(t.displayMedium),
    displaySmall: serif(t.displaySmall),
    headlineLarge: serif(t.headlineLarge),
    headlineMedium: serif(t.headlineMedium),
    headlineSmall: serif(t.headlineSmall),
    titleLarge: serif(t.titleLarge, w: FontWeight.w600, spacing: -0.2),
    titleMedium: t.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.1),
    titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    bodyLarge: t.bodyLarge?.copyWith(height: 1.5),
    bodyMedium: t.bodyMedium?.copyWith(height: 1.45),
    labelLarge:
        t.labelLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.1),
  );

  return base.copyWith(
    textTheme: textTheme,
    scaffoldBackgroundColor: surface,
    dividerTheme: DividerThemeData(color: line, thickness: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 22),
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF16211B) : Colors.white,
      hintStyle: TextStyle(color: Brand.muted.withAlpha(200)),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
            fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 15.5),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: ink,
        side: BorderSide(color: line, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
            fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontWeight: FontWeight.w700)),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: card,
      selectedColor: scheme.primary.withAlpha(36),
      side: BorderSide(color: line),
      labelStyle: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
          color: ink,
          fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle:
          const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700),
      unselectedLabelStyle:
          const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w500),
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: line,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primary.withAlpha(34),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color:
              s.contains(WidgetState.selected) ? scheme.primary : Brand.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : Brand.muted),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Brand.forest,
      contentTextStyle:
          const TextStyle(fontFamily: 'Inter', color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
