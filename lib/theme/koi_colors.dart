import 'package:material_ui/material_ui.dart';

/// Warm, high-contrast colors meant to stay readable across the room.
class KoiColors {
  const KoiColors._();

  static const cream = Color(0xFFF6EFE6);
  static const paper = Color(0xFFFFFBF7);
  static const ink = Color(0xFF3A2A22);
  static const muted = Color(0xFF7A655A);
  static const koi = Color(0xFFB34E1C);
  static const koiDeep = Color(0xFF8C3A16);
  static const sage = Color(0xFF3F6B4E);
  static const line = Color(0xFFE4D5C6);
  static const danger = Color(0xFF9C3B2E);
  static const night = Color(0xFF1C1410);
  static const nightSoft = Color(0xFF2A211C);
}

ThemeData buildKoiTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: KoiColors.koi,
        brightness: Brightness.light,
        surface: KoiColors.paper,
      ).copyWith(
        primary: KoiColors.koi,
        onPrimary: Colors.white,
        secondary: KoiColors.sage,
        onSecondary: Colors.white,
        error: KoiColors.danger,
        onError: Colors.white,
        surface: KoiColors.paper,
        onSurface: KoiColors.ink,
      );

  final text = TextTheme(
    headlineLarge: const TextStyle(
      fontSize: 36,
      fontWeight: FontWeight.w700,
      height: 1.15,
      color: KoiColors.ink,
    ),
    headlineMedium: const TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      height: 1.2,
      color: KoiColors.ink,
    ),
    titleLarge: const TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: KoiColors.ink,
    ),
    titleMedium: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: KoiColors.ink,
    ),
    bodyLarge: const TextStyle(fontSize: 18, height: 1.4, color: KoiColors.ink),
    bodyMedium: const TextStyle(
      fontSize: 16,
      height: 1.4,
      color: KoiColors.ink,
    ),
    labelLarge: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: KoiColors.ink,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: KoiColors.cream,
    textTheme: text,
    appBarTheme: const AppBarTheme(
      backgroundColor: KoiColors.cream,
      foregroundColor: KoiColors.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: KoiColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: KoiColors.paper,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: KoiColors.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: KoiColors.paper,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      hintStyle: const TextStyle(color: KoiColors.muted, fontSize: 18),
      labelStyle: const TextStyle(color: KoiColors.ink, fontSize: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: KoiColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: KoiColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: KoiColors.koi, width: 2),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: KoiColors.ink,
      contentTextStyle: TextStyle(color: Colors.white, fontSize: 16),
    ),
    dividerColor: KoiColors.line,
  );
}
