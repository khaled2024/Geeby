import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum GeebyFont {
  system('خط الآيفون SF'),
  readexPro('Readex Pro'),
  ibmPlex('IBM Plex'),
  cairo('Cairo');

  const GeebyFont(this.label);
  final String label;
}

/// Geeby "Cairo Paper" Editorial Design System (Light + Dark).
/// Anchored on Warm Ivory Paper (#F7F3EC / #141210), Espresso Ink (#1C1917 / #F5EFE6),
/// Cairo Terracotta (#A6411E / #E06D44), Sage Green (#2F7A5B / #43A87E),
/// Cobalt (#2B59C3 / #5C8AF0), and Warm Amber (#B7791F / #E2A53B).
class GeebyColors {
  GeebyColors._();

  // Brand anchors (Cairo Paper)
  static const emeraldDeep = Color(0xFF1C1917); // Espresso Ink (Light Primary CTA & Ink)
  static const paperInkDark = Color(0xFFF5EFE6); // Warm Parchment Ink (Dark Primary CTA & Ink)
  static const emeraldPrimary = Color(0xFF2F7A5B); // Cairo Sage (Light)
  static const mintGlow = Color(0xFF43A87E); // Cairo Sage (Dark)
  static const sandGold = Color(0xFFB7791F); // Warm Amber (Light)

  // Signature Cairo Paper Terracotta
  static const terraLight = Color(0xFFA6411E);
  static const terraDark = Color(0xFFE06D44);
  static const terraTintLight = Color(0xFFFBECE6);
  static const terraTintDark = Color(0xFF331D15);

  // Tints & surfaces
  static const emeraldTint = Color(0xFFE7F3ED);
  static const sageTintDark = Color(0xFF172B22);
  static const onEmeraldTint = Color(0xFF1E523C);
  static const goldTint = Color(0xFFFDF3E1);
  static const amberTintDark = Color(0xFF302412);
  static const onGoldTint = Color(0xFF7A4F10);
  static const obsidianSurface = Color(0xFF27231F); // Dark Elevated Paper

  // Light Mode: Warm Ivory Paper + Crisp Cream Cards
  static const lightBg = Color(0xFFF7F3EC);
  static const lightCard = Color(0xFFFFFDF9);
  static const lightBorder = Color(0xFFE4DDD1);
  static const mutedLight = Color(0xFF6B655E);

  // Dark Mode: Warm Deep Espresso Charcoal
  static const darkBg = Color(0xFF141210);
  static const darkCard = Color(0xFF1E1B18);
  static const darkElevated = Color(0xFF27231F);
  static const darkBorder = Color(0xFF332E28);
  static const mutedDark = Color(0xFFA89F94);

  // Semantic colors (Cairo Paper financial palette)
  static const expenseLight = terraLight;
  static const expenseDark = terraDark;
  static const expenseTint = terraTintLight;

  static const incomeLight = emeraldPrimary;
  static const incomeDark = mintGlow;
  static const incomeTint = emeraldTint;

  static const selfTransferLight = Color(0xFF2B59C3);
  static const selfTransferDark = Color(0xFF5C8AF0);
  static const selfTransferTint = Color(0xFFE9EFFB);
  static const cobaltTintDark = Color(0xFF19243D);

  static const reviewLight = Color(0xFFB7791F);
  static const reviewDark = Color(0xFFE2A53B);

  // Adaptive helpers
  static Color terra(bool isDark) => isDark ? terraDark : terraLight;
  static Color terraTint(bool isDark) =>
      isDark ? terraTintDark : terraTintLight;
  static Color sage(bool isDark) => isDark ? mintGlow : emeraldPrimary;
  static Color sageTint(bool isDark) => isDark ? sageTintDark : emeraldTint;
  static Color cobalt(bool isDark) =>
      isDark ? selfTransferDark : selfTransferLight;
  static Color cobaltTint(bool isDark) =>
      isDark ? cobaltTintDark : selfTransferTint;
  static Color amber(bool isDark) => isDark ? reviewDark : reviewLight;
  static Color amberTint(bool isDark) => isDark ? amberTintDark : goldTint;
  static Color ink(bool isDark) => isDark ? paperInkDark : emeraldDeep;
  static Color muted(bool isDark) => isDark ? mutedDark : mutedLight;
  static Color border(bool isDark) => isDark ? darkBorder : lightBorder;
  static Color card(bool isDark) => isDark ? darkCard : lightCard;
  static Color bg(bool isDark) => isDark ? darkBg : lightBg;
  static Color elevated(bool isDark) => isDark ? darkElevated : lightBg;

  /// Ordered Cairo Paper 4-color editorial palette for charts & categories.
  static List<Color> chartPalette(bool isDark) => [
        terra(isDark),
        sage(isDark),
        cobalt(isDark),
        amber(isDark),
      ];

  static List<Color> chartTintPalette(bool isDark) => [
        terraTint(isDark),
        sageTint(isDark),
        cobaltTint(isDark),
        amberTint(isDark),
      ];
}

/// Cairo Paper Editorial Typography helpers (Fraunces Serif + DM Sans + IBM Plex Mono).
class GeebyTypography {
  GeebyTypography._();

  static TextStyle serif({
    double size = 26,
    FontWeight weight = FontWeight.w700,
    Color? color,
    double? height,
    double? letterSpacing,
  }) =>
      GoogleFonts.fraunces(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing ?? -0.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle mono({
    double size = 13.5,
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? letterSpacing,
  }) =>
      GoogleFonts.ibmPlexMono(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle sectionLabel(bool isDark, {bool isEnglish = true}) =>
      TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: isEnglish ? 0.8 : 0,
        color: GeebyColors.muted(isDark),
      );
}

class GeebyTheme {
  GeebyTheme._();

  static const _iosPageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    },
  );

  static ThemeData _build(Brightness b, GeebyFont font) {
    final dark = b == Brightness.dark;
    final tint = GeebyColors.terra(dark);
    final bg = GeebyColors.bg(dark);
    final card = GeebyColors.card(dark);
    final label = GeebyColors.ink(dark);

    final scheme = ColorScheme.fromSeed(
      seedColor: GeebyColors.terraLight,
      brightness: b,
      primary: tint,
      secondary: GeebyColors.sage(dark),
      surface: card,
    );

    final rawBase = (dark ? ThemeData.dark() : ThemeData.light()).textTheme;
    final themed = switch (font) {
      GeebyFont.readexPro => GoogleFonts.readexProTextTheme(rawBase),
      GeebyFont.ibmPlex => GoogleFonts.ibmPlexSansArabicTextTheme(rawBase),
      GeebyFont.cairo => GoogleFonts.cairoTextTheme(rawBase),
      GeebyFont.system => GoogleFonts.dmSansTextTheme(rawBase),
    };
    final base = themed.apply(
      bodyColor: label,
      displayColor: label,
    );
    final text = base.copyWith(
      displaySmall: GeebyTypography.serif(
        size: 30,
        weight: FontWeight.w700,
        color: label,
        letterSpacing: -0.6,
      ),
      headlineSmall: GeebyTypography.serif(
        size: 25,
        weight: FontWeight.w700,
        color: label,
        letterSpacing: -0.4,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 18.5,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: base.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 15,
        height: 1.45,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 14,
        height: 1.45,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 12.5,
        height: 1.4,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      platform: TargetPlatform.iOS,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      pageTransitionsTheme: _iosPageTransitions,
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: b,
        primaryColor: tint,
      ),
      textTheme: text,
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? GeebyColors.darkBg : GeebyColors.lightBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: GeebyColors.border(dark)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: GeebyColors.border(dark)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: tint, width: 1.3),
        ),
      ),
    );
  }

  static ThemeData light({GeebyFont font = GeebyFont.system}) =>
      _build(Brightness.light, font);
  static ThemeData dark({GeebyFont font = GeebyFont.system}) =>
      _build(Brightness.dark, font);
}
