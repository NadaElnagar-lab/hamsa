import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const lavender = Color(0xFFB9A9F0);
  static const lavenderDark = Color(0xFF8472D6);
  static const lavenderSoft = Color(0xFFE6DFFC);
  static const mint = Color(0xFFBFEBDC);
  static const peach = Color(0xFFFFD9C7);
  static const pink = Color(0xFFFFC8DD);
  static const sky = Color(0xFFBDE0FE);
  static const bg = Color(0xFFFAF7FF);
  static const text = Color(0xFF3F3A58);
  static const textSoft = Color(0xFF8A85A3);
  static const readBlue = Color(0xFF5AA9E6);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.lavender,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.lavenderDark,
    onPrimary: Colors.white,
    secondary: AppColors.mint,
    tertiary: AppColors.peach,
    surface: Colors.white,
    onSurface: AppColors.text,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
  );
  OutlineInputBorder border([Color c = Colors.transparent, double w = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: c, width: w),
      );
  return base.copyWith(
    textTheme: GoogleFonts.nunitoTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      foregroundColor: AppColors.text,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(),
      enabledBorder: border(AppColors.lavenderSoft),
      focusedBorder: border(AppColors.lavender, 1.6),
      errorBorder: border(const Color(0xFFE79A9A)),
      focusedErrorBorder: border(const Color(0xFFE79A9A), 1.6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 46),
        side: const BorderSide(color: AppColors.lavender),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.lavender.withAlpha(90),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.lavender),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}
