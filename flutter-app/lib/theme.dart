import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Brand constants that read the same in both themes.
/// Anything that must change between Light and Dark lives in [AppColors].
class Brand {
  /// The app's single accent on Light (Dark uses the brighter AppColors.terra).
  static const accent = Color(0xFFB9481C);

  /// Near-black warm ink for solid blocks.
  static const slab = Color(0xFF1E1C18);

  /// One small corner everywhere: crisp, like cut paper.
  static const double corner = 4;
  static const cream = Color(0xFFFAF6EC);
  static const sand = Color(0xFFF1EADB);
  static const ink = Color(0xFF0B1B2B);
  // One mid-grey that stays readable on both white and pure black.
  static const muted = Color(0xFF6E7681);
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

/// The website's dashboard tokens (`--s-*` in site.css), for Light and for the
/// AMOLED-black Dark theme. Read with `context.c`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.paper,
    required this.cream,
    required this.sand,
    required this.ink,
    required this.soft,
    required this.muted,
    required this.line,
    required this.forest,
    required this.onForest,
    required this.onForestMuted,
    required this.terra,
    required this.gold,
    required this.onAccent,
    required this.isDark,
  });

  final Color bg, paper, cream, sand, ink, soft, muted, line;
  final Color forest, onForest, onForestMuted;
  final Color terra, gold, onAccent;
  final bool isDark;

  static const light = AppColors(
    bg: Color(0xFFFAF6EC),
    paper: Color(0xFFFFFCF6),
    cream: Color(0xFFF7F2E8),
    sand: Color(0xFFECE2CF),
    ink: Color(0xFF1B1916),
    soft: Color(0xFF4F4A41),
    muted: Color(0xFF746D60),
    line: Color(0xFFD9CDB6),
    forest: Brand.slab,
    onForest: Colors.white,
    onForestMuted: Color(0xFFC4BCAC),
    terra: Brand.accent,
    gold: Color(0xFFE9B44C),
    onAccent: Colors.white,
    isDark: false,
  );

  /// Pure #000000 page, neutral greys, no green anywhere.
  static const dark = AppColors(
    bg: Color(0xFF000000),
    paper: Color(0xFF0B0B0B),
    cream: Color(0xFF141414),
    sand: Color(0xFF1E1E1E),
    ink: Color(0xFFF4F4F4),
    soft: Color(0xFFC2C2C2),
    muted: Color(0xFF8C8C8C),
    line: Color(0xFF232323),
    forest: Color(0xFF111111),
    onForest: Colors.white,
    onForestMuted: Color(0xFFA8A8A8),
    terra: Color(0xFFF08A52),
    gold: Color(0xFFF2C25B),
    onAccent: Color(0xFF000000),
    isDark: true,
  );

  /// Big banner blocks: a barely-there wash of ink, never a colour ramp.
  List<Color> get heroGradient => isDark
      ? const [Color(0xFF2A2A2A), Color(0xFF0A0A0A)]
      : const [Color(0xFF2B2822), Brand.slab];

  /// Accent badges are one flat colour.
  List<Color> get accentGradient => [terra, terra];

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: l(bg, other.bg),
      paper: l(paper, other.paper),
      cream: l(cream, other.cream),
      sand: l(sand, other.sand),
      ink: l(ink, other.ink),
      soft: l(soft, other.soft),
      muted: l(muted, other.muted),
      line: l(line, other.line),
      forest: l(forest, other.forest),
      onForest: l(onForest, other.onForest),
      onForestMuted: l(onForestMuted, other.onForestMuted),
      terra: l(terra, other.terra),
      gold: l(gold, other.gold),
      onAccent: l(onAccent, other.onAccent),
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>() ?? AppColors.light;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final c = dark ? AppColors.dark : AppColors.light;

  final ColorScheme scheme = dark
      ? ColorScheme.dark(
          primary: c.terra,
          onPrimary: Colors.black,
          primaryContainer: const Color(0xFF2A1A10),
          onPrimaryContainer: c.terra,
          secondary: c.gold,
          onSecondary: Colors.black,
          secondaryContainer: const Color(0xFF2A1A10),
          onSecondaryContainer: c.terra,
          surface: Colors.black,
          onSurface: c.ink,
          onSurfaceVariant: c.soft,
          surfaceTint: Colors.transparent,
          surfaceContainerLowest: Colors.black,
          surfaceContainerLow: const Color(0xFF0A0A0A),
          surfaceContainer: const Color(0xFF101010),
          surfaceContainerHigh: const Color(0xFF161616),
          surfaceContainerHighest: const Color(0xFF1C1C1C),
          outline: const Color(0xFF3A3A3A),
          outlineVariant: const Color(0xFF262626),
          error: const Color(0xFFFF6B6B),
          onError: Colors.black,
          inverseSurface: const Color(0xFFF4F4F4),
          onInverseSurface: Colors.black,
        )
      : ColorScheme.fromSeed(
          seedColor: Brand.accent,
          brightness: brightness,
          primary: Brand.accent,
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFFF3E0D2),
          onPrimaryContainer: const Color(0xFF7A2C0D),
          secondaryContainer: c.sand,
          onSecondaryContainer: c.ink,
          surface: c.bg,
          onSurface: c.ink,
          onSurfaceVariant: c.soft,
          surfaceTint: Colors.transparent,
          surfaceContainerLowest: c.paper,
          surfaceContainerLow: c.paper,
          surfaceContainer: c.cream,
          surfaceContainerHigh: c.cream,
          surfaceContainerHighest: c.sand,
          outline: c.muted,
          outlineVariant: c.line,
        );

  final card = dark ? const Color(0xFF0B0B0B) : c.paper;
  final field = dark ? const Color(0xFF0D0D0D) : c.paper;
  final line = c.line;
  final corner = BorderRadius.circular(Brand.corner);
  final ink = c.ink;

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: brightness,
    fontFamily: 'Inter',
    extensions: <ThemeExtension<dynamic>>[c],
  );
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
    titleLarge: serif(t.titleLarge, w: FontWeight.w600, spacing: -0.4),
    titleMedium: t.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.1),
    titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    bodyLarge: t.bodyLarge?.copyWith(height: 1.5),
    bodyMedium: t.bodyMedium?.copyWith(height: 1.45),
    labelLarge:
        t.labelLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.1),
  );

  final overlay = dark
      ? const SystemUiOverlayStyleCompat(light: true)
      : const SystemUiOverlayStyleCompat(light: false);

  return base.copyWith(
    textTheme: textTheme,
    scaffoldBackgroundColor: c.bg,
    dividerColor: line,
    dividerTheme: DividerThemeData(color: line, thickness: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      shape: Border(bottom: BorderSide(color: line)),
      systemOverlayStyle: overlay.style,
      titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 22),
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: corner,
        side: BorderSide(color: line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: field,
      hintStyle: TextStyle(color: Brand.muted.withAlpha(200)),
      border:
          OutlineInputBorder(borderRadius: corner, borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: corner,
        borderSide: BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: corner,
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: corner,
        borderSide: BorderSide(color: scheme.error),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: corner),
        textStyle: const TextStyle(
            fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 15),
      ).copyWith(
        shadowColor: WidgetStatePropertyAll(
            dark ? Colors.transparent : const Color(0xFF3B2F1A)),
        // Raised at rest, flat under the finger.
        elevation: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.disabled) || s.contains(WidgetState.pressed)
                ? 0
                : 2),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: ink,
        side:
            BorderSide(color: dark ? const Color(0xFF3A3A3A) : c.ink, width: 1),
        shape: RoundedRectangleBorder(borderRadius: corner),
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
      selectedColor: scheme.primary.withAlpha(dark ? 46 : 36),
      side: BorderSide(color: line),
      labelStyle: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
          color: ink,
          fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: corner),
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
      backgroundColor: dark ? const Color(0xFF0A0A0A) : c.bg,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(6))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF1C1C1C) : Brand.slab,
      contentTextStyle:
          const TextStyle(fontFamily: 'Inter', color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: corner),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? (dark ? Colors.black : Colors.white)
            : (dark ? const Color(0xFF8C8C8C) : null),
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? scheme.primary
            : (dark ? const Color(0xFF1C1C1C) : null),
      ),
    ),
  );
}

/// Status-bar icon colours for a theme, kept in one place.
class SystemUiOverlayStyleCompat {
  const SystemUiOverlayStyleCompat({required this.light});
  final bool light;

  SystemUiOverlayStyle get style => SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: light ? Brightness.light : Brightness.dark,
        statusBarBrightness: light ? Brightness.dark : Brightness.light,
        systemNavigationBarColor:
            light ? Colors.black : const Color(0xFFFAF6EC),
        systemNavigationBarIconBrightness:
            light ? Brightness.light : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      );
}
