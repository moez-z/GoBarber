import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/gb_booking_components.dart';
import 'package:gobarber/core/ui/gb_components.dart';
import 'package:gobarber/core/ui/gb_logo.dart';

class GbPoweredByMark extends StatelessWidget {
  const GbPoweredByMark({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: GoBarberColors.onHeroInk,
            borderRadius: BorderRadius.circular(6)),
        child: const GbLogo(size: 20));
  }
}

class GbBrandTile extends StatelessWidget {
  const GbBrandTile({super.key, this.size = 112});
  final double size;
  @override
  Widget build(BuildContext context) {
    return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(size * .18)),
        child: GbLogo(size: size * .64, semanticLabel: 'GoBarber'));
  }
}

class GbLanguageChip extends StatelessWidget {
  const GbLanguageChip(
      {super.key,
      required this.code,
      required this.onSelected,
      required this.languages});
  final String code;
  final Map<String, String> languages;
  final ValueChanged<String> onSelected;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return PopupMenuButton<String>(
        onSelected: onSelected,
        itemBuilder: (_) => [
              for (final entry in languages.entries)
                PopupMenuItem(value: entry.key, child: Text(entry.value))
            ],
        child: Material(
            color: s.surfaceContainerLowest,
            shape: const StadiumBorder(),
            elevation: 1,
            child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.language, size: 16, color: s.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(code.toUpperCase(),
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: s.onSurfaceVariant))
                ]))));
  }
}

class GbLabeledField extends StatelessWidget {
  const GbLabeledField(
      {super.key,
      required this.label,
      required this.controller,
      this.error,
      this.obscure = false,
      this.hintText,
      this.prefixIcon,
      this.suffix,
      this.keyboardType,
      this.textCapitalization = TextCapitalization.none,
      this.textDirection,
      this.trailingLabel});
  final String label;
  final TextEditingController controller;
  final String? error;
  final String? hintText;
  final bool obscure;
  final IconData? prefixIcon;
  final Widget? suffix, trailingLabel;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextDirection? textDirection;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text(label,
                style: t.textTheme.labelSmall
                    ?.copyWith(color: s.onSurfaceVariant))),
        if (trailingLabel != null) trailingLabel!
      ]),
      const SizedBox(height: 6),
      TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          textDirection: textDirection,
          autocorrect: false,
          decoration: InputDecoration(
              filled: true,
              fillColor: s.surfaceContainerLow,
              hintText: hintText,
              errorText: error,
              prefixIcon: prefixIcon == null
                  ? null
                  : Icon(prefixIcon, color: s.onSurfaceVariant),
              suffixIcon: suffix,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: s.outlineVariant)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: s.outlineVariant)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: s.primary, width: 2)))),
    ]);
  }
}

class GbActionPill extends StatelessWidget {
  const GbActionPill(
      {super.key,
      required this.label,
      required this.onPressed,
      this.primary = false,
      this.compact = false,
      this.icon});
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool compact;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: primary ? s.primary : s.surfaceContainerLow,
          foregroundColor: primary ? s.onPrimary : s.onSurface,
          shape: const StadiumBorder(),
          minimumSize: compact ? Size.zero : null,
          tapTargetSize: compact ? MaterialTapTargetSize.shrinkWrap : null,
          padding:
              EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 6 : 8),
        ),
        child: icon == null
            ? Text(label,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: primary ? s.onPrimary : s.onSurface))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 16),
                const SizedBox(width: 4),
                Text(label,
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: primary ? s.onPrimary : s.onSurface)),
              ]));
  }
}

class GbSalonCard extends StatelessWidget {
  const GbSalonCard(
      {super.key,
      required this.name,
      required this.subtitle,
      required this.action,
      required this.onTap,
      this.image,
      this.rating,
      this.primary = false});
  final String name, subtitle, action;
  final VoidCallback onTap;
  final ImageProvider? image;
  final String? rating;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GbCard(
        salon: true,
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(children: [
              if (image != null)
                GbSalonCover(image: image, rating: rating)
              else
                SizedBox(
                    height: 160,
                    width: double.infinity,
                    child: ColoredBox(
                        color: scheme.surfaceContainerLow,
                        child: Icon(Icons.storefront_outlined,
                            size: 44, color: scheme.onSurfaceVariant))),
              Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(name, style: GbCustomerText.title(context)),
                          Text(subtitle, style: GbCustomerText.muted(context)),
                        ])),
                    GbActionPill(
                        label: action, primary: primary, onPressed: onTap),
                  ])),
            ])));
  }
}

class GbSalonCover extends StatelessWidget {
  const GbSalonCover({super.key, this.image, this.rating, this.detail = false});
  final ImageProvider? image;
  final String? rating;
  final bool detail;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final cover = SizedBox(
        height: detail ? 192 : 160,
        width: double.infinity,
        child: Stack(fit: StackFit.expand, children: [
          if (image != null)
            Image(
                image: image!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => ColoredBox(
                    color: s.surfaceContainerLow,
                    child: Icon(Icons.storefront,
                        size: 48, color: s.onSurfaceVariant)))
          else
            ColoredBox(
                color: s.surfaceContainerLow,
                child: Icon(Icons.storefront,
                    size: 48, color: s.onSurfaceVariant)),
          if (rating != null)
            PositionedDirectional(
                top: 12, end: 12, child: GbRatingChip(rating: rating!)),
        ]));
    return detail
        ? Material(
            color: s.surfaceContainerLowest,
            elevation: 1,
            shadowColor: s.shadow.withValues(alpha: .06),
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: cover)
        : cover;
  }
}

class GbSubAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GbSubAppBar(
      {super.key,
      required this.title,
      this.actions = const [],
      this.uppercaseTitle = true});
  final String title;
  final List<Widget> actions;
  final bool uppercaseTitle;
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: Theme.of(context).brightness == Brightness.light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leading: Center(
            child: GbIconButton(
                size: 40,
                icon: rtl ? Icons.arrow_forward : Icons.arrow_back,
                onPressed: () => Navigator.maybePop(context))),
        title: Text(uppercaseTitle ? title.toUpperCase() : title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: s.onSurface,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2)),
        actions: actions);
  }
}
