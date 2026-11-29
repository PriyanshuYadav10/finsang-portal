import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Finsang brand colours: ink black, warm paper, gold.
class C {
  static const ink = Color(0xFF11110F);
  static const ink2 = Color(0xFF1B1B18);
  static const paper = Color(0xFFF5F4EF);
  static const gold = Color(0xFFD4B36A);
  static const goldBright = Color(0xFFE6CA83);
  static const goldDark = Color(0xFF9A7A2E);
  static const line = Color(0xFFE3DFD2);
  static const muted = Color(0xFF6F6D66);
  static const green = Color(0xFF1D8A4B);
  static const red = Color(0xFFB3261E);
  static const cream = Color(0xFFFAF6EA);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.gold, brightness: Brightness.light).copyWith(
      primary: C.goldDark,
      onPrimary: Colors.white,
      secondary: C.gold,
      surface: Colors.white,
      error: C.red,
    ),
    scaffoldBackgroundColor: C.paper,
  );
  final text = GoogleFonts.dmSansTextTheme(base.textTheme).apply(bodyColor: C.ink, displayColor: C.ink);
  TextStyle serif(double size, [FontWeight w = FontWeight.w700]) => GoogleFonts.playfairDisplay(fontSize: size, fontWeight: w, color: C.ink);
  return base.copyWith(
    textTheme: text.copyWith(
      headlineLarge: serif(32),
      headlineMedium: serif(26),
      headlineSmall: serif(21),
      titleLarge: serif(19),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: C.ink,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.playfairDisplay(fontSize: 19, fontWeight: FontWeight.w700, color: C.goldBright),
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: BorderSide(color: C.line)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.gold,
        foregroundColor: C.ink,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(3))),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.ink,
        side: const BorderSide(color: C.ink),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(3))),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: C.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: C.goldDark, width: 1.6)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.ink,
      indicatorColor: C.gold.withValues(alpha: 0.25),
      labelTextStyle: WidgetStateProperty.resolveWith((st) =>
          TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: st.contains(WidgetState.selected) ? C.goldBright : const Color(0xFFA9A79D))),
      iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(color: st.contains(WidgetState.selected) ? C.goldBright : const Color(0xFFA9A79D))),
    ),
    dividerTheme: const DividerThemeData(color: C.line, space: 1, thickness: 1),
    snackBarTheme: const SnackBarThemeData(backgroundColor: C.ink, contentTextStyle: TextStyle(color: Colors.white), behavior: SnackBarBehavior.floating),
  );
}
