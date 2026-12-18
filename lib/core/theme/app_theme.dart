import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class C {
  static const bg = Color(0xFFF1ECEF),
      card = Color(0xFFFFFFFF),
      el = Color(0xFFE2DDE0);
  static const amber = Color(0xFFE59A1A),
      amberHi = Color(0xFF92400E),
      text = Color(0xFF171717);
  static const muted = Color(0xFF706B68),
      ok = Color(0xFF16803C),
      err = Color(0xFFB42318);
  static const blue = Color(0xFF2563EB);
}

const muted = TextStyle(color: C.muted, fontSize: 13);

/// [lang] is 'fr' or 'ar'. Arabic uses Cairo (Inter has no Arabic glyphs).
/// Pass `googleFonts: false` in tests to avoid network font downloads.
ThemeData appTheme(String lang, {bool googleFonts = true}) {
  final base = ThemeData.light(useMaterial3: true);
  final textTheme = !googleFonts
      ? base.textTheme
      : lang == 'ar'
          ? GoogleFonts.cairoTextTheme(base.textTheme)
          : GoogleFonts.interTextTheme(base.textTheme);
  OutlineInputBorder ob(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: c));
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: const ColorScheme.light(
        primary: C.amber, onPrimary: Colors.white, surface: C.card, error: C.err),
    textTheme: textTheme.apply(bodyColor: C.text, displayColor: C.text),
    appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF9F6F5), foregroundColor: C.text,
        elevation: 0, scrolledUnderElevation: 0),
    navigationBarTheme: NavigationBarThemeData(
        backgroundColor: C.card, indicatorColor: Color(0xFFC6F24E),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(color: C.text))),
    inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: C.card,
        border: ob(C.el),
        enabledBorder: ob(C.el),
        focusedBorder: ob(C.amber)),
    elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
            backgroundColor: C.amber,
            foregroundColor: Colors.white,
            disabledBackgroundColor: C.el,
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
            textStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            foregroundColor: C.text,
            side: const BorderSide(color: Color(0xFF334155)),
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder())),
  );
}
