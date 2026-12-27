import 'package:flutter/material.dart';

/// The GoBarber location-pin mark, on a transparent canvas.
class GbLogo extends StatelessWidget {
  const GbLogo({super.key, required this.size, this.semanticLabel});

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.35),
        child: Image.asset(
          'assets/images/gobarber_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          excludeFromSemantics: semanticLabel == null,
          semanticLabel: semanticLabel,
        ),
      );
}
