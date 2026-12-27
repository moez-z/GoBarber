import 'package:flutter/material.dart';

/// Warm palette of the sign-up screens, kept local so the rest of the app is unchanged.
const authCanvas = Color(0xFFF9F7F3);
const authInk = Color(0xFF3A0A14);
const authAccent = Color(0xFFB86F45);

ThemeData authTheme(ThemeData base) => base.copyWith(
        colorScheme: base.colorScheme.copyWith(
      onSurface: authInk,
      surfaceContainerLowest: const Color(0xFFFFFCF8),
      surfaceContainerLow: const Color(0xFFF7F3EC),
      outlineVariant: const Color(0xFFDDD2C7),
    ));
