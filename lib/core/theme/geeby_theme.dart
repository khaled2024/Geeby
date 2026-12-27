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

/// Radical new Geeby visual identity: "Midnight Obsidian & Indigo / Champagne"
/// Inspired by Copilot Money, Revolut Ultra, and Apple Wallet.
class GeebyColors {
  GeebyColors._();

  // Brand accents (vibrant & luminous)
  static const emeraldDeep = Color(0xFF0B0D14);
  static const emeraldPrimary = Color(0xFF4F5BFF); // Luminous Electric Indigo
  static const mintGlow = Color(0xFF7B88FF); // Bright Periwinkle-Indigo
  static const sandGold = Color(0xFFF5B74F); // Radiant Warm Gold

  // Light Mode: Bright Luminous Apple White
  static const lightBg = Color(0xFFF8F9FD);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFEAECEF);

  // Dark Mode: Velvety Midnight Obsidian
  static const darkBg = Color(0xFF0B0D14);
  static const darkCard = Color(0xFF141824);
  static const darkBorder = Color(0xFF23283B);

  // Semantic colors (calm & unmistakable)
  static const expenseLight = Color(0xFFE5485A);
  static const expenseDark = Color(0xFFFF6B7A);

  static const incomeLight = Color(0xFF18A979);
  static const incomeDark = Color(0xFF3CE0B0);

  static const selfTransferLight = Color(0xFF3B82F6);
  static const selfTransferDark = Color(0xFF60B5FF);

  static const reviewLight = Color(0xFFE5921A);
  static const reviewDark = Color(0xFFFFB547);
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
    final tint = dark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    final bg = dark ? GeebyColors.darkBg : GeebyColors.lightBg;
    final card = dark ? GeebyColors.darkCard : GeebyColors.lightCard;
    final label = dark ? const Color(0xFFF4F6FB) : const Color(0xFF11131C);

    final scheme = ColorScheme.fromSeed(
      seedColor: GeebyColors.emeraldPrimary,
      brightness: b,
      primary: tint,
      secondary: GeebyColors.sandGold,
      surface: card,
    );

    final rawBase = (dark ? ThemeData.dark() : ThemeData.light()).textTheme;
    final themed = switch (font) {
      GeebyFont.readexPro => GoogleFonts.readexProTextTheme(rawBase),
      GeebyFont.ibmPlex => GoogleFonts.ibmPlexSansArabicTextTheme(rawBase),
      GeebyFont.cairo => GoogleFonts.cairoTextTheme(rawBase),
      GeebyFont.system => rawBase,
    };
    final base = themed.apply(
      bodyColor: label,
      displayColor: label,
    );
    final text = base.copyWith(
      displaySmall: base.displaySmall?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontSize: 25,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        fontFeatures: const [FontFeature.tabularFigures()],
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.black.withValues(alpha: 0.045),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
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
