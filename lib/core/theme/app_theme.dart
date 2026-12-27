import 'package:material_ui/material_ui.dart';

/// "Outback and coast" identity: sand paper, eucalyptus teal, wattle gold and
/// red ochre. Every text/background pair meets WCAG AA in both themes
/// (checked by test/contrast_audit_test.dart).
class AppColors {
  static const Color teal = Color(0xFF0B5563);
  static const Color tealDeep = Color(0xFF073A44);
  static const Color gold = Color(0xFFF2B01E);
  static const Color goldDeep = Color(0xFF7A5200);
  static const Color ochre = Color(0xFF9E3D17);
  static const Color sand = Color(0xFFFBF6EA);
  static const Color sandDeep = Color(0xFFF1E8D3);
  static const Color night = Color(0xFF0E1A1C);
  static const Color nightCard = Color(0xFF172629);

  static const Color goodLight = Color(0xFF14663A);
  static const Color goodDark = Color(0xFF5FD38C);
  static const Color badLight = Color(0xFFA32A1B);
  static const Color badDark = Color(0xFFFF9A86);
  static const Color tealDark = Color(0xFF7CD0D8);
  static const Color goldText = Color(0xFFF4C14F);

  static bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color good(BuildContext c) => isDark(c) ? goodDark : goodLight;
  static Color bad(BuildContext c) => isDark(c) ? badDark : badLight;
  static Color brand(BuildContext c) => isDark(c) ? tealDark : teal;
  static Color accentText(BuildContext c) => isDark(c) ? goldText : goldDeep;
}

class AppTheme {
  static const String display = 'Fraunces';

  /// Extra families tried for glyphs the main font lacks.
  ///
  /// The app used to leave this empty and lean on the platform: Android's and
  /// iOS's own fallbacks carried Chinese, Hindi and the Vietnamese vowels, so
  /// nothing looked wrong on a phone. Two things were wrong with that. The app
  /// did not ship what it drew, so a device with a trimmed system font showed
  /// boxes; and the gate that checks every shipped character against the fonts
  /// in the repository had nothing to read. These are subsets of the faces the
  /// tree already carried, cut to the characters the content uses - 503 CJK and
  /// 57 Devanagari, 184 KB together.
  @visibleForTesting
  static List<String> fontFallback = const ['Fraunces', 'NotoSC', 'NotoSansDevanagari'];

  static ThemeData build(Brightness brightness, {required String lang}) {
    final dark = brightness == Brightness.dark;
    final base = ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      brightness: brightness,
    );
    final scheme = base.copyWith(
      primary: dark ? AppColors.tealDark : AppColors.teal,
      onPrimary: dark ? AppColors.night : Colors.white,
      primaryContainer: dark ? const Color(0xFF123D45) : const Color(0xFFD4ECEF),
      onPrimaryContainer: dark ? const Color(0xFFD4F1F4) : AppColors.tealDeep,
      secondary: dark ? AppColors.goldText : AppColors.goldDeep,
      onSecondary: dark ? AppColors.night : Colors.white,
      secondaryContainer: AppColors.gold,
      onSecondaryContainer: const Color(0xFF2A1C00),
      tertiary: dark ? AppColors.badDark : AppColors.ochre,
      surface: dark ? AppColors.night : AppColors.sand,
      onSurface: dark ? const Color(0xFFEAF2F2) : const Color(0xFF1B2426),
      onSurfaceVariant: dark ? const Color(0xFFB4C6C8) : const Color(0xFF4A5A5C),
      surfaceContainerLowest: dark ? AppColors.night : const Color(0xFFFFFDF8),
      surfaceContainerLow: dark ? AppColors.nightCard : const Color(0xFFFFFDF8),
      surfaceContainer: dark ? AppColors.nightCard : AppColors.sandDeep,
      surfaceContainerHigh: dark ? const Color(0xFF1D3236) : AppColors.sandDeep,
      outline: dark ? const Color(0xFF5E7679) : const Color(0xFF7A8A8C),
      outlineVariant: dark ? const Color(0xFF2E4448) : const Color(0xFFD9CFB8),
      error: dark ? AppColors.badDark : AppColors.badLight,
    );
    final family = lang == 'ar' ? 'Almarai' : null;
    final text = ThemeData(brightness: brightness).textTheme.apply(
      fontFamily: family,
      fontFamilyFallback: fontFallback,
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    // Fraunces has no Chinese or Devanagari glyphs: those headings use the system font.
    final head = switch (lang) { 'ar' => 'Almarai', 'zh' || 'hi' => null, _ => display };
    TextStyle h(TextStyle? s, double size, FontWeight w) => (s ?? const TextStyle())
        .copyWith(fontFamily: head, fontSize: size, fontWeight: w, height: 1.15);
    TextStyle body(TextStyle? s, double size, FontWeight w) =>
        (s ?? const TextStyle()).copyWith(fontSize: size, fontWeight: w, height: 1.4);
    final label = body(text.labelLarge, 17, FontWeight.w700);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: family,
      fontFamilyFallback: fontFallback,
      textTheme: text.copyWith(
        headlineLarge: h(text.headlineLarge, 34, FontWeight.w700),
        headlineMedium: h(text.headlineMedium, 28, FontWeight.w700),
        headlineSmall: h(text.headlineSmall, 24, FontWeight.w700),
        titleLarge: h(text.titleLarge, 22, FontWeight.w700),
        titleMedium: body(text.titleMedium, 19, FontWeight.w700),
        titleSmall: body(text.titleSmall, 17, FontWeight.w700),
        bodyLarge: body(text.bodyLarge, 19, FontWeight.w400),
        bodyMedium: body(text.bodyMedium, 17, FontWeight.w400),
        bodySmall: body(text.bodySmall, 15, FontWeight.w400),
        labelLarge: label,
        labelMedium: body(text.labelMedium, 15, FontWeight.w600),
        labelSmall: body(text.labelSmall, 13, FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: h(text.titleLarge, 22, FontWeight.w700)
            .copyWith(color: scheme.onSurface),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: family,
            fontFamilyFallback: fontFallback,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: label,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: scheme.outline),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: label,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    );
  }
}
