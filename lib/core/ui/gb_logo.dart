import 'package:flutter/material.dart';

/// The GoBarber location-pin mark, on a transparent canvas.
class GbLogo extends StatelessWidget {
  const GbLogo({super.key, required this.size, this.semanticLabel});

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/gobarber_logo.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: semanticLabel == null,
        semanticLabel: semanticLabel,
      );
}
