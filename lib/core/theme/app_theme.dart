import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Semantic GoBarber colors used alongside the V3 Material color scheme.
@immutable
class GoBarberColors extends ThemeExtension<GoBarberColors> {
  static const heroInk = Color(0xFF650018);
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
    required this.warmOatCream,
    required this.loginWarmOatCream,
    required this.infoContainer,
    required this.onInfo,
    required this.errorContainer,
    required this.onError,
    required this.inkMuted,
    required this.containerLow,
    required this.containerHigh,
    required this.containerHighest,
  });

  final Color mistStart;
  final Color mistMid;
  final Color mistEnd;
  final Color accent;
  final Color amberInk;
  final Color lime;
  final Color success;
  final Color successContainer;
  final Color onSuccess;
  final Color warning;
  final Color warningContainer;
  final Color onWarning;
  final Color info;
  final Color warmOatCream;
  final Color loginWarmOatCream;
  final Color infoContainer;
  final Color onInfo;
  final Color errorContainer;
  final Color onError;
  final Color inkMuted;
  final Color containerLow;
  final Color containerHigh;
  final Color containerHighest;

  /// V3 is intentionally light-only; these are the page surface tokens.
  static const light = GoBarberColors(
    mistStart: Color(0xFFFAF8F5),
    mistMid: Color(0xFFFAF8F5),
    mistEnd: Color(0xFFFAF8F5),
    accent: Color(0xFF7A4E24),
    amberInk: Color(0xFF4A2810),
    lime: Color(0xFFD1E7CD),
    success: Color(0xFF166534),
    successContainer: Color(0xFFDCFCE7),
    onSuccess: Color(0xFF166534),
    warning: Color(0xFF7A4E24),
    warningContainer: Color(0xFFFFF4E6),
    onWarning: Color(0xFF4A2810),
    info: Color(0xFF1E4D3B),
    warmOatCream: Color(0xFFE8CDB0),
    loginWarmOatCream: Color(0xFFE8CDB0),
    infoContainer: Color(0xFFD1E7CD),
    onInfo: Color(0xFF1E4D3B),
    errorContainer: Color(0xFFFFDAD6),
    onError: Color(0xFF93000A),
    inkMuted: Color(0xFF4A3A3F),
    containerLow: Color(0xFFF2F7F0),
    containerHigh: Color(0xFFDCE9D8),
    containerHighest: Color(0xFFCFE0CA),
  );

  /// Kept for callers that select a dark theme; V3 references are light-only.
  static const dark = light;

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
        warmOatCream: warmOatCream,
        loginWarmOatCream: loginWarmOatCream,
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
      warmOatCream: mix(warmOatCream, other.warmOatCream),
      loginWarmOatCream: mix(loginWarmOatCream, other.loginWarmOatCream),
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

/// Compatibility aliases used by screens that have not yet been migrated.
class C {
  static const bg = Color(0xFFFAF8F5);
  static const card = Color(0xFFFFFFFF);
  static const el = Color(0xFFC5D4C0);
  static const amber = Color(0xFF7A4E24);
  static const amberHi = Color(0xFF4A2810);
  static const text = Color(0xFF1D1014);
  static const muted = Color(0xFF4A3A3F);
  static const ok = Color(0xFF166534);
  static const err = Color(0xFFBA1A1A);
  static const blue = Color(0xFF1E4D3B);
}

const muted = TextStyle(color: C.muted, fontSize: 13);

/// Fixed-width numeric styles for prices, KPIs, appointment times, and counts.
class GoBarberTypography {
  GoBarberTypography._();

  static TextStyle monoMd({bool googleFonts = true}) => TextStyle(
        fontFamily: googleFonts ? GoogleFonts.spaceMono().fontFamily : null,
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle monoSm({bool googleFonts = true}) => TextStyle(
        fontFamily: googleFonts ? GoogleFonts.firaCode().fontFamily : null,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

TextTheme _typography(TextTheme base,
    {required bool googleFonts, required bool arabic}) {
  final bodyFamily = !googleFonts
      ? null
      : arabic
          ? GoogleFonts.tajawal().fontFamily
          : GoogleFonts.splineSans().fontFamily;
  final displayFamily = !googleFonts
      ? null
      : arabic
          ? GoogleFonts.cairo().fontFamily
          : GoogleFonts.sora().fontFamily;
// Covers Arabic text in styles whose main font has no Arabic letters.
  final fallback = [
    if (googleFonts && arabic) GoogleFonts.tajawal().fontFamily!
  ];

  TextStyle body(double size, double lineHeight, FontWeight weight,
          {double spacing = 0}) =>
      TextStyle(
        fontFamily: bodyFamily,
        fontFamilyFallback: fallback,
        fontSize: size,
        height: lineHeight / size,
        fontWeight: weight,
        letterSpacing: spacing,
      );

  TextStyle display(double size, double lineHeight, FontWeight weight,
          {double spacing = 0}) =>
      TextStyle(
        fontFamily: displayFamily,
        fontFamilyFallback: fallback,
        fontSize: size,
        height: lineHeight / size,
        fontWeight: weight,
        letterSpacing: spacing,
      );

  final monoMd = GoBarberTypography.monoMd(googleFonts: googleFonts)
      .copyWith(fontFamilyFallback: fallback);
  final monoSm = GoBarberTypography.monoSm(googleFonts: googleFonts)
      .copyWith(fontFamilyFallback: fallback);

  return base.copyWith(
    displayLarge: display(36, 42, FontWeight.w700, spacing: -0.5),
    displayMedium: display(28, 34, FontWeight.w700, spacing: -0.4),
    headlineLarge: display(24, 30, FontWeight.w700, spacing: -0.3),
    headlineMedium: display(20, 26, FontWeight.w700, spacing: -0.2),
    titleLarge: display(18, 24, FontWeight.w700),
    titleMedium: display(16, 22, FontWeight.w600),
    titleSmall: display(14, 20, FontWeight.w600),
    bodyLarge: body(16, 24, FontWeight.w400),
    bodyMedium: body(14, 21, FontWeight.w400),
    bodySmall: body(12, 18, FontWeight.w400),
    labelLarge: body(14, 20, FontWeight.w700, spacing: 0.1),
    labelMedium: body(12, 16, FontWeight.w700, spacing: 0.2),
    labelSmall: body(12, 16, FontWeight.w700, spacing: 0.2),
  );
}

ThemeData appTheme(String lang,
    {bool googleFonts = true, Brightness brightness = Brightness.light}) {
  const scheme = ColorScheme.light(
    primary: Color(0xFF650018),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF82142D),
    onPrimaryContainer: Color(0xFFFFFFFF),
    secondary: Color(0xFF7A4E24),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFFF4E6),
    onSecondaryContainer: Color(0xFF4A2810),
    tertiary: Color(0xFFE8CDB0),
    onTertiary: Color(0xFF1D1014),
    tertiaryContainer: Color(0xFFD1E7CD),
    onTertiaryContainer: Color(0xFF1E4D3B),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: Color(0xFFFAF8F5),
    onSurface: Color(0xFF1D1014),
    onSurfaceVariant: Color(0xFF4A3A3F),
    surfaceDim: Color(0xFFCEDCC9),
    surfaceBright: Color(0xFFF4F9F2),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF2F7F0),
    surfaceContainer: Color(0xFFFFFFFF),
    surfaceContainerHigh: Color(0xFFDCE9D8),
    surfaceContainerHighest: Color(0xFFCFE0CA),
    outline: Color(0xFF6E5E62),
    outlineVariant: Color(0xFFC5D4C0),
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: Brightness.light,
  );
  final textTheme = _typography(base.textTheme,
          googleFonts: googleFonts, arabic: lang == 'ar')
      .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
  OutlineInputBorder outline(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: color),
      );

  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    extensions: const [GoBarberColors.light],
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: textTheme.headlineMedium,
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      elevation: 1,
      shadowColor: scheme.shadow.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      indicatorColor: scheme.primary,
      labelTextStyle: WidgetStatePropertyAll(
        textTheme.labelSmall?.copyWith(color: scheme.onSurface),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      border: outline(scheme.outlineVariant),
      enabledBorder: outline(scheme.outlineVariant),
      focusedBorder: outline(scheme.primary),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        disabledBackgroundColor: scheme.primary.withValues(alpha: 0.4),
        minimumSize: const Size.fromHeight(48),
        shape: const StadiumBorder(),
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outlineVariant),
        minimumSize: const Size.fromHeight(48),
        shape: const StadiumBorder(),
      ),
    ),
  );
}
