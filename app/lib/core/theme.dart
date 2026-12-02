import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Finsang brand colours: ink black, warm paper, gold.
/// Corner radii used everywhere.
class R {
  static const card = 14.0;
  static const btn = 10.0;
  static const chip = 8.0;
}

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
  static const goldGrad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFE9CF8C), Color(0xFFC9A04A)]);
  static const inkGrad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF26231A), Color(0xFF0C0C0A)]);
}

/// Pages fade in and rise slightly; the page underneath dims a touch.
class FadeRiseTransitions extends PageTransitionsBuilder {
  const FadeRiseTransitions();
  @override
  Widget buildTransitions<T>(
      PageRoute<T> route,
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child) {
    final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
              .animate(curved),
          child: child),
    );
  }
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme:
        ColorScheme.fromSeed(seedColor: C.gold, brightness: Brightness.light)
            .copyWith(
      primary: C.goldDark,
      onPrimary: Colors.white,
      secondary: C.gold,
      surface: Colors.white,
      error: C.red,
    ),
    scaffoldBackgroundColor: const Color(0xFFF6F5F1),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeRiseTransitions(),
      TargetPlatform.iOS: FadeRiseTransitions(),
      TargetPlatform.macOS: FadeRiseTransitions(),
      TargetPlatform.windows: FadeRiseTransitions(),
      TargetPlatform.linux: FadeRiseTransitions(),
    }),
  );
  final text = GoogleFonts.dmSansTextTheme(base.textTheme)
      .apply(bodyColor: C.ink, displayColor: C.ink);
  TextStyle serif(double size, [FontWeight w = FontWeight.w700]) =>
      GoogleFonts.playfairDisplay(fontSize: size, fontWeight: w, color: C.ink);
  return base.copyWith(
    textTheme: text.copyWith(
      headlineLarge: serif(32),
      headlineMedium: serif(26),
      headlineSmall: serif(21),
      titleLarge: serif(19),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: C.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: const IconThemeData(color: C.goldDark),
      actionsIconTheme: const IconThemeData(color: C.ink),
      shape: const Border(bottom: BorderSide(color: C.line)),
      titleTextStyle: GoogleFonts.dmSans(
          fontSize: 17.5, fontWeight: FontWeight.w800, color: C.ink),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(R.card),
          side: const BorderSide(color: C.line)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.gold,
        foregroundColor: C.ink,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.btn)),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        textStyle:
            const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.ink,
        side: const BorderSide(color: C.ink),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.btn)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        textStyle:
            const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(R.btn),
          borderSide: const BorderSide(color: C.line)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(R.btn),
          borderSide: const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(R.btn),
          borderSide: const BorderSide(color: C.goldDark, width: 1.8)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.ink,
      indicatorColor: C.gold.withValues(alpha: 0.25),
      labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: st.contains(WidgetState.selected)
              ? C.goldBright
              : const Color(0xFFA9A79D))),
      iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(
          color: st.contains(WidgetState.selected)
              ? C.goldBright
              : const Color(0xFFA9A79D))),
    ),
    dividerTheme: const DividerThemeData(color: C.line, space: 1, thickness: 1),
    snackBarTheme: const SnackBarThemeData(
        backgroundColor: C.ink,
        contentTextStyle: TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating),
  );
}
