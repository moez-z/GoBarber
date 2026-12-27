import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/gb_logo.dart';

GoBarberColors _tokens(BuildContext context) =>
    Theme.of(context).extension<GoBarberColors>() ??
    (Theme.of(context).brightness == Brightness.dark
        ? GoBarberColors.dark
        : GoBarberColors.light);

class GbScaffold extends StatelessWidget {
  const GbScaffold(
      {super.key,
      required this.child,
      this.appBar,
      this.bottomNavigationBar,
      this.floatingActionButton,
      this.extendBody = true});
  final Widget child;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool extendBody;
  @override
  Widget build(BuildContext context) {
    final c = _tokens(context);
    return DecoratedBox(
        decoration: BoxDecoration(color: c.mistStart),
        child: Scaffold(
            extendBody: extendBody,
            backgroundColor: Colors.transparent,
            appBar: appBar,
            floatingActionButton: floatingActionButton,
            body: SafeArea(
                bottom: false,
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 448),
                        child: child))),
            bottomNavigationBar: bottomNavigationBar == null
                ? null
                : ColoredBox(
                    color: Colors.transparent, child: bottomNavigationBar)));
  }
}

class GbNavItem {
  const GbNavItem(
      {required this.id,
      required this.icon,
      required this.label,
      required this.onTap,
      this.selectedIcon});
  final String id;
  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final VoidCallback onTap;
}

class GbFloatingNav extends StatelessWidget {
  const GbFloatingNav(
      {super.key,
      required this.items,
      required this.selectedIndex,
      this.owner = false,
      this.showAllLabels = true});
  final List<GbNavItem> items;
  final int selectedIndex;
  final bool owner;
  final bool showAllLabels;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
        top: false,
        child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 408),
                    child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(9999),
                            border: Border.all(color: scheme.outlineVariant),
                            boxShadow: [
                              BoxShadow(
                                  color: scheme.shadow.withValues(alpha: .08),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6))
                            ]),
                        child: Row(children: [
                          for (var i = 0; i < items.length; i++)
                            Expanded(
                                child: _NavButton(
                                    item: items[i],
                                    selected: i == selectedIndex,
                                    owner: owner,
                                    showAllLabels: showAllLabels)),
                        ]))))));
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton(
      {required this.item,
      required this.selected,
      required this.owner,
      required this.showAllLabels});
  final GbNavItem item;
  final bool selected, owner, showAllLabels;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final icon = selected ? (item.selectedIcon ?? item.icon) : item.icon;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: AnimatedContainer(
          key: ValueKey<String>(item.id),
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          height: owner ? 60 : 44,
          decoration: BoxDecoration(
            color: selected ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9999),
          ),
          child: InkWell(
            onTap: item.onTap,
            borderRadius: BorderRadius.circular(9999),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: owner ? 4 : 8),
              child: owner
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon,
                            size: 20,
                            color: selected
                                ? scheme.onPrimary
                                : scheme.onSurfaceVariant),
                        const SizedBox(height: 2),
                        Text(item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                    color: selected
                                        ? scheme.onPrimary
                                        : scheme.onSurfaceVariant)),
                      ],
                    )
              : Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                          Icon(
                            icon,
                            size: 20,
                            color: selected
                                ? scheme.onPrimary
                                : scheme.onSurfaceVariant,
                          ),
                          if (selected || showAllLabels) ...[
                            const SizedBox(width: 5),
                            Flexible(
                                child: Text(item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                            color: selected
                                                ? scheme.onPrimary
                                                : scheme.onSurfaceVariant))),
                          ],
                        ]),
            ),
          ),
        ),
      ),
    );
  }
}

class GbAvatar extends StatelessWidget {
  const GbAvatar(
      {super.key,
      required this.initials,
      this.image,
      this.soft = false,
      this.onTap,
      this.size = 40});
  final String initials;
  final ImageProvider? image;
  final bool soft;
  final VoidCallback? onTap;
  final double size;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
        color:
            soft ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest,
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: scheme.shadow.withValues(alpha: .12),
        child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                    color: soft
                        ? scheme.surfaceContainerLow
                        : scheme.surfaceContainerLowest,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: scheme.surfaceContainerLowest, width: 2)),
                alignment: Alignment.center,
                clipBehavior: Clip.antiAlias,
                child: image == null
                    ? Text(initials,
                        style: Theme.of(context).textTheme.labelLarge)
                    : Image(
                        image: image!,
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Center(
                            child: Text(initials,
                                style:
                                    Theme.of(context).textTheme.labelLarge))))));
  }
}

enum GbAppBarVariant { client, owner }

class GbAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GbAppBar(
      {super.key,
      required this.title,
      required this.variant,
      this.avatarInitials = '',
      this.actions = const [],
      this.onAvatarTap});
  final String title, avatarInitials;
  final GbAppBarVariant variant;
  final List<Widget> actions;
  final VoidCallback? onAvatarTap;
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = _tokens(context);
    if (variant == GbAppBarVariant.client) {
      return AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: Theme.of(context).brightness == Brightness.light
              ? SystemUiOverlayStyle.dark
              : SystemUiOverlayStyle.light,
          elevation: 0,
          scrolledUnderElevation: 0,
          leadingWidth: 56,
          leading: Center(
              child: GbAvatar(
                  initials: avatarInitials, onTap: onAvatarTap, size: 36)),
          centerTitle: true,
          title: Text('GOBARBER',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.8)),
          actions: [
            for (final action in actions)
              Padding(padding: const EdgeInsets.only(right: 8), child: action)
          ]);
    }
    return AppBar(
        titleSpacing: 16,
        backgroundColor: c.mistStart.withValues(alpha: .95),
        shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        title: Row(children: [
          Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                  color: GoBarberColors.onHeroInk, shape: BoxShape.circle),
              child: const GbLogo(size: 36)),
          const SizedBox(width: 10),
          Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge))
        ]),
        actions: [
          for (final action in actions)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Material(
                color: scheme.surfaceContainerLowest,
                shape: const CircleBorder(),
                child: SizedBox(
                    width: 36, height: 36, child: Center(child: action)),
              ),
            ),
        ]);
  }
}

class GbCard extends StatelessWidget {
  const GbCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.surfaceColor,
      this.borderColor,
      this.salon = false,
      this.compact = false,
      this.onTap});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? surfaceColor;
  final Color? borderColor;
  final bool salon;
  final bool compact;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(salon ? 24 : 20);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: surfaceColor ?? scheme.surfaceContainerLowest,
        elevation: 1,
        shadowColor: scheme.shadow.withValues(alpha: .06),
        shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: borderColor == null
                ? BorderSide.none
                : BorderSide(color: borderColor!)),
        child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class GbKpiCard extends StatelessWidget {
  const GbKpiCard({super.key, required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => GbCard(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        Text(value,
            style: GoBarberTypography.monoMd()
                .copyWith(color: Theme.of(context).colorScheme.onSurface))
      ]));
}

class GbHeroRevenueCard extends StatelessWidget {
  const GbHeroRevenueCard(
      {super.key,
      required this.label,
      required this.amount,
      required this.caption,
      required this.change});
  final String label, amount, caption, change;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final c = _tokens(context);
    return GbCard(
        child: Row(children: [
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: s.onSurfaceVariant)),
        const SizedBox(height: 8),
        Text(amount,
            style: GoBarberTypography.monoMd()
                .copyWith(fontSize: 28, color: s.onSurface)),
        const SizedBox(height: 4),
        Text(caption,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: s.onSurfaceVariant))
      ])),
      change.isNotEmpty
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                  color: c.lime, borderRadius: BorderRadius.circular(9999)),
              child: Text(change,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: s.onSurface, fontWeight: FontWeight.w700)))
          : Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: c.lime, shape: BoxShape.circle),
              child: Icon(Icons.trending_up, color: s.onSurface, size: 18))
    ]));
  }
}

class GbPillButton extends StatelessWidget {
  const GbPillButton(
      {super.key, required this.label, required this.onPressed, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => SizedBox(
          width: constraints.hasBoundedWidth ? double.infinity : null,
          child: ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(vertical: 14),
              minimumSize: const Size(0, 48),
              textStyle: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            child: icon == null
                ? Text(label)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [icon!, const SizedBox(width: 8), Text(label)],
                  ),
          ),
        ),
      );
}

class GbSecondaryButton extends StatelessWidget {
  const GbSecondaryButton(
      {super.key, required this.label, required this.onPressed, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
      onPressed: onPressed,
      icon: icon ?? const SizedBox.shrink(),
      label: Text(label),
      style: OutlinedButton.styleFrom(shape: const StadiumBorder()));
}

class GbIconButton extends StatelessWidget {
  const GbIconButton(
      {super.key,
      required this.icon,
      required this.onPressed,
      this.tooltip,
      this.size = 48,
      this.backgroundColor,
      this.iconColor});
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final Color? backgroundColor;
  final Color? iconColor;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final visualSize = size < 48 ? size : 36.0;
    return SizedBox.square(
      dimension: size < 48 ? 48 : size,
      child: Center(
        child: Material(
          color: backgroundColor ?? s.surfaceContainerLowest,
          shape: const CircleBorder(),
          elevation: 1,
          shadowColor: s.shadow.withValues(alpha: .08),
          child: SizedBox.square(
            dimension: visualSize,
            child: Opacity(
              opacity: onPressed == null ? .4 : 1,
              child: IconButton(
                onPressed: onPressed,
                tooltip: tooltip,
                icon: Icon(icon, color: iconColor ?? s.onSurfaceVariant),
                iconSize: 20,
                constraints: BoxConstraints.tightFor(
                    width: visualSize, height: visualSize),
                padding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GbFilterChipData {
  const GbFilterChipData(this.label, {this.count});
  final String label;
  final int? count;
}

class GbFilterChips extends StatelessWidget {
  const GbFilterChips(
      {super.key,
      required this.items,
      required this.selectedIndex,
      required this.onSelected});
  final List<GbFilterChipData> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color:
                      i == selectedIndex ? s.primary : s.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(9999),
                  border: i == selectedIndex
                      ? null
                      : Border.all(color: s.outlineVariant),
                ),
                child: InkWell(
                  key: ValueKey('gb-filter-chip-$i'),
                  onTap: () => onSelected(i),
                  borderRadius: BorderRadius.circular(9999),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Text(
                      '${items[i].label}${items[i].count == null ? '' : '  ${items[i].count}'}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: i == selectedIndex
                              ? s.onPrimary
                              : s.onSurfaceVariant),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum GbStatus { confirmed, pending, inProgress, cancelled }

class GbStatusBadge extends StatelessWidget {
  const GbStatusBadge({super.key, required this.status, required this.label});
  final GbStatus status;
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = _tokens(context);
    final colors = switch (status) {
      GbStatus.confirmed => (c.successContainer, c.onSuccess),
      GbStatus.pending => (c.warningContainer, c.onWarning),
      GbStatus.inProgress => (c.infoContainer, c.onInfo),
      GbStatus.cancelled => (c.errorContainer, c.onError)
    };
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: colors.$1, borderRadius: BorderRadius.circular(9999)),
        child: Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: colors.$2)));
  }
}

class GbSearchField extends StatelessWidget {
  const GbSearchField(
      {super.key, this.controller, this.hintText, this.onChanged});
  final TextEditingController? controller;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final outline = OutlineInputBorder(
        borderRadius: BorderRadius.circular(9999),
        borderSide: BorderSide(color: s.primary, width: 2));
    return TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: Icon(Icons.search, color: s.onSurfaceVariant),
            filled: true,
            fillColor: s.surfaceContainerLow,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9999),
                borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9999),
                borderSide: BorderSide.none),
            focusedBorder: outline));
  }
}

class GbRatingChip extends StatelessWidget {
  const GbRatingChip({super.key, required this.rating});
  final String rating;
  @override
  Widget build(BuildContext context) {
    final c = _tokens(context);
    final s = Theme.of(context).colorScheme;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
            color: s.surfaceContainerLowest.withValues(alpha: .95),
            borderRadius: BorderRadius.circular(9999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.star, size: 14, color: c.accent),
          const SizedBox(width: 4),
          Text(rating,
              style: GoBarberTypography.monoSm().copyWith(color: s.onSurface))
        ]));
  }
}
