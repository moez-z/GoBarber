import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Semantic GoBarber colors that are not represented by Material's scheme.
@immutable
class GoBarberColors extends ThemeExtension<GoBarberColors> {
  static const heroInk = Color(0xFF111111);
  static const onHeroInk = Color(0xFFFFFFFF);
  const GoBarberColors({
    required this.mistStart,
    required this.mistMid,
    required this.mistEnd,
    required this.accent,
    required this.amberInk,
    required this.lime,
    required this.success,
    required this.successContainer,
    required this.onSuccess,
    required this.warning,
    required this.warningContainer,
    required this.onWarning,
    required this.info,
    required this.infoContainer,
    required this.onInfo,
    required this.errorContainer,
    required this.onError,
    required this.inkMuted,
    required this.containerLow,
    required this.containerHigh,
    required this.containerHighest,
  });

  final Color mistStart, mistMid, mistEnd, accent, amberInk, lime;
  final Color success, successContainer, onSuccess;
  final Color warning, warningContainer, onWarning;
  final Color info, infoContainer, onInfo;
  final Color errorContainer, onError, inkMuted;
  final Color containerLow, containerHigh, containerHighest;

  static const light = GoBarberColors(
    mistStart: Color(0xFFF9F6F5),
    mistMid: Color(0xFFEFE4EF),
    mistEnd: Color(0xFFDAD8E7),
    accent: Color(0xFFE59A1A),
    amberInk: Color(0xFF92400E),
    lime: Color(0xFFC6F24E),
    success: Color(0xFF16A34A),
    successContainer: Color(0xFFDCFCE7),
    onSuccess: Color(0xFF166534),
    warning: Color(0xFFD97706),
    warningContainer: Color(0xFFFEF3C7),
    onWarning: Color(0xFF92400E),
    info: Color(0xFF2563EB),
    infoContainer: Color(0xFFDBEAFE),
    onInfo: Color(0xFF1E40AF),
    errorContainer: Color(0xFFFEE2E2),
    onError: Color(0xFF991B1B),
    inkMuted: Color(0xFF4B4843),
    containerLow: Color(0xFFF2F0EB),
    containerHigh: Color(0xFFE6E4DF),
    containerHighest: Color(0xFFD5D2CA),
  );

  static const dark = GoBarberColors(
    mistStart: Color(0xFF111215),
    mistMid: Color(0xFF111215),
    mistEnd: Color(0xFF111215),
    accent: Color(0xFFF59E0B),
    amberInk: Color(0xFFFBBF24),
    lime: Color(0xFFC6F24E),
    success: Color(0xFF16A34A),
    successContainer: Color(0xFF14532D),
    onSuccess: Color(0xFFDCFCE7),
    warning: Color(0xFFD97706),
    warningContainer: Color(0xFF713F12),
    onWarning: Color(0xFFFEF3C7),
    info: Color(0xFF2563EB),
    infoContainer: Color(0xFF1E3A8A),
    onInfo: Color(0xFFDBEAFE),
    errorContainer: Color(0xFF7F1D1D),
    onError: Color(0xFFFEE2E2),
    inkMuted: Color(0xFFA1A1AA),
    containerLow: Color(0xFF16171B),
    containerHigh: Color(0xFF23252B),
    containerHighest: Color(0xFF2E3038),
  );

  @override
  GoBarberColors copyWith({Color? accent, Color? inkMuted}) => GoBarberColors(
        mistStart: mistStart,
        mistMid: mistMid,
        mistEnd: mistEnd,
        accent: accent ?? this.accent,
        amberInk: amberInk,
        lime: lime,
        success: success,
        successContainer: successContainer,
        onSuccess: onSuccess,
        warning: warning,
        warningContainer: warningContainer,
        onWarning: onWarning,
        info: info,
        infoContainer: infoContainer,
        onInfo: onInfo,
        errorContainer: errorContainer,
        onError: onError,
        inkMuted: inkMuted ?? this.inkMuted,
        containerLow: containerLow,
        containerHigh: containerHigh,
        containerHighest: containerHighest,
      );

  @override
  GoBarberColors lerp(ThemeExtension<GoBarberColors>? other, double t) {
    if (other is! GoBarberColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return GoBarberColors(
      mistStart: mix(mistStart, other.mistStart),
      mistMid: mix(mistMid, other.mistMid),
      mistEnd: mix(mistEnd, other.mistEnd),
      accent: mix(accent, other.accent),
      amberInk: mix(amberInk, other.amberInk),
      lime: mix(lime, other.lime),
      success: mix(success, other.success),
      successContainer: mix(successContainer, other.successContainer),
      onSuccess: mix(onSuccess, other.onSuccess),
      warning: mix(warning, other.warning),
      warningContainer: mix(warningContainer, other.warningContainer),
      onWarning: mix(onWarning, other.onWarning),
      info: mix(info, other.info),
      infoContainer: mix(infoContainer, other.infoContainer),
      onInfo: mix(onInfo, other.onInfo),
      errorContainer: mix(errorContainer, other.errorContainer),
      onError: mix(onError, other.onError),
      inkMuted: mix(inkMuted, other.inkMuted),
      containerLow: mix(containerLow, other.containerLow),
      containerHigh: mix(containerHigh, other.containerHigh),
      containerHighest: mix(containerHighest, other.containerHighest),
    );
  }
}

/// Compatibility aliases for existing screens during the visual migration.
class C {
  static const bg = Color(0xFFE6E4DF),
      card = Color(0xFFFFFFFF),
      el = Color(0xFFD5D2CA);
  static const amber = Color(0xFFE59A1A),
      amberHi = Color(0xFF92400E),
      text = Color(0xFF111111);
  static const muted = Color(0xFF4B4843),
      ok = Color(0xFF16A34A),
      err = Color(0xFFDC2626);
  static const blue = Color(0xFF2563EB);
}

const muted = TextStyle(color: C.muted, fontSize: 13);

/// Fixed-width numeric styles for prices, KPIs, appointment times, and counts.
class GoBarberTypography {
  GoBarberTypography._();

  static TextStyle monoMd({bool googleFonts = true}) => TextStyle(
        fontFamily:
            googleFonts ? GoogleFonts.splineSansMono().fontFamily : null,
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle monoSm({bool googleFonts = true}) => TextStyle(
        fontFamily:
            googleFonts ? GoogleFonts.splineSansMono().fontFamily : null,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

TextTheme _typography(TextTheme base,
    {required bool googleFonts, required bool arabic}) {
  if (!googleFonts) return base;
  final display = GoogleFonts.plusJakartaSansTextTheme(base);
  final arabicFallback =
      arabic ? GoogleFonts.notoSansArabic().fontFamily : null;
  return display
      .apply(fontFamilyFallback: [if (arabicFallback != null) arabicFallback]);
}

ThemeData appTheme(String lang,
    {bool googleFonts = true, Brightness brightness = Brightness.light}) {
  final dark = brightness == Brightness.dark;
  const lightScheme = ColorScheme.light(
    primary: Color(0xFF111111),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF27272A),
    secondary: Color(0xFF4B4843),
    secondaryContainer: Color(0xFFF2F0EB),
    surface: Color(0xFFE6E4DF),
    onSurface: Color(0xFF111111),
    onSurfaceVariant: Color(0xFF4B4843),
    surfaceDim: Color(0xFFD5D2CA),
    surfaceBright: Color(0xFFF2F0EB),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF2F0EB),
    surfaceContainer: Color(0xFFFFFFFF),
    surfaceContainerHigh: Color(0xFFE6E4DF),
    surfaceContainerHighest: Color(0xFFD5D2CA),
    outline: Color(0xFF6B6862),
    outlineVariant: Color(0xFFD5D2CA),
    error: Color(0xFFDC2626),
  );
  const darkScheme = ColorScheme.dark(
    primary: Color(0xFFFFFFFF),
    onPrimary: Color(0xFF111215),
    primaryContainer: Color(0xFFF59E0B),
    onPrimaryContainer: Color(0xFF111215),
    secondary: Color(0xFFA1A1AA),
    secondaryContainer: Color(0xFF23252B),
    surface: Color(0xFF111215),
    onSurface: Color(0xFFF4F4F5),
    onSurfaceVariant: Color(0xFFA1A1AA),
    surfaceDim: Color(0xFF0C0D10),
    surfaceBright: Color(0xFF2E3038),
    surfaceContainerLowest: Color(0xFF0C0D10),
    surfaceContainerLow: Color(0xFF16171B),
    surfaceContainer: Color(0xFF1B1C20),
    surfaceContainerHigh: Color(0xFF23252B),
    surfaceContainerHighest: Color(0xFF2E3038),
    outline: Color(0xFF71717A),
    outlineVariant: Color(0xFF2E3038),
    tertiary: Color(0xFF89CEFF),
    error: Color(0xFFFFB4AB),
  );
  final scheme = dark ? darkScheme : lightScheme;
  final base = ThemeData(
      useMaterial3: true, colorScheme: scheme, brightness: brightness);
  final textTheme = _typography(base.textTheme,
          googleFonts: googleFonts, arabic: lang == 'ar')
      .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
  OutlineInputBorder ob(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c));
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    extensions: [dark ? GoBarberColors.dark : GoBarberColors.light],
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0),
    cardTheme: CardThemeData(
        color: dark ? const Color(0xFF1B1C20) : Colors.white,
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: .06),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.surfaceContainerHigh,
        labelTextStyle:
            WidgetStatePropertyAll(TextStyle(color: scheme.onSurface))),
    inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        border: ob(scheme.outlineVariant),
        enabledBorder: ob(scheme.outlineVariant),
        focusedBorder: ob(scheme.primary.withValues(alpha: .5))),
    elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            disabledBackgroundColor: scheme.surfaceContainerHigh,
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
            textStyle: textTheme.labelLarge
                ?.copyWith(fontWeight: FontWeight.w600, fontSize: 14))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            foregroundColor: scheme.onSurface,
            side: BorderSide(color: scheme.outlineVariant),
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder())),
  );
}
