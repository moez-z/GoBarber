import 'package:flutter/material.dart';
import 'package:gobarber/core/ui/gb_components.dart';

class GbBottomActionBar extends StatelessWidget {
  const GbBottomActionBar(
      {super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return DecoratedBox(
        decoration: BoxDecoration(
          color: s.surface.withValues(alpha: .95),
          border: Border(top: BorderSide(color: s.outlineVariant)),
        ),
        child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: GbPillButton(label: label, onPressed: onPressed),
            )));
  }
}
