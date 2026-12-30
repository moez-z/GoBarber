import 'package:flutter/material.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/gb_components.dart';
import 'package:gobarber/core/format/money.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/models/service.dart';

/// Text styles used by the customer screens.
class GbCustomerText {
  GbCustomerText._();
  static TextStyle page(BuildContext context) =>
      Theme.of(context).textTheme.displayMedium!;
  static TextStyle name(BuildContext context) =>
      Theme.of(context).textTheme.headlineLarge!;
  static TextStyle title(BuildContext context) =>
      Theme.of(context).textTheme.titleMedium!;
  static TextStyle section(BuildContext context) =>
      Theme.of(context).textTheme.titleSmall!;
  static TextStyle muted(BuildContext context, {bool body = false}) => (body
          ? Theme.of(context).textTheme.bodyMedium
          : Theme.of(context).textTheme.bodySmall)!
      .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
  static TextStyle label(BuildContext context) =>
      Theme.of(context).textTheme.labelSmall!.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          letterSpacing: 1);
}

class GbBookingSection extends StatelessWidget {
  const GbBookingSection({super.key, required this.label, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(label.toUpperCase(), style: GbCustomerText.label(context)),
        const SizedBox(height: 10),
        child,
      ]);
}

class GbSelectionTile extends StatelessWidget {
  const GbSelectionTile(
      {super.key,
      required this.selected,
      required this.onTap,
      required this.child,
      this.pill = false,
      this.padding = const EdgeInsets.all(16)});
  final bool selected, pill;
  final VoidCallback? onTap;
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(pill ? 9999 : 14);
    return Semantics(
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: selected
              ? s.primary
              : s.surfaceContainerLow.withValues(alpha: onTap == null ? .4 : 1),
          borderRadius: radius,
          border: selected ? null : Border.all(color: s.outlineVariant),
          boxShadow: [
            BoxShadow(
                color: s.shadow.withValues(alpha: .06),
                blurRadius: 4,
                offset: const Offset(0, 2))
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                  padding: padding,
                  child: DefaultTextStyle(
                      style: GbCustomerText.section(context).copyWith(
                          color: selected
                              ? s.onPrimary
                              : onTap == null
                                  ? s.onSurface.withValues(alpha: .4)
                                  : s.onSurface),
                      child: child))),
        ),
      ),
    );
  }
}

class GbServicePill extends StatelessWidget {
  const GbServicePill(
      {super.key,
      required this.name,
      required this.duration,
      required this.price,
      required this.selected,
      required this.onTap});
  final String name, duration, price;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return GbSelectionTile(
        selected: selected,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(name,
                    style: GbCustomerText.section(context)
                        .copyWith(color: selected ? s.onPrimary : s.onSurface)),
                Text(duration,
                    style: GoBarberTypography.monoSm().copyWith(
                        color: selected
                            ? s.onPrimary.withValues(alpha: .8)
                            : s.onSurfaceVariant)),
              ])),
          Text(price,
              style: GoBarberTypography.monoMd().copyWith(
                  color: selected ? s.onPrimary : s.onSurface,
                  fontWeight: FontWeight.w700)),
        ]));
  }
}

class GbDateStrip extends StatelessWidget {
  const GbDateStrip(
      {super.key,
      required this.dates,
      required this.selected,
      required this.weekday,
      required this.onSelected});
  final List<DateTime> dates;
  final DateTime selected;
  final String Function(DateTime) weekday;
  final ValueChanged<DateTime> onSelected;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return SizedBox(
        height: 66,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: dates.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final d = dates[i], active = dates[i] == selected;
            return SizedBox(
                width: 58,
                child: GbSelectionTile(
                    key: ValueKey('date-${d.year}-${d.month}-${d.day}'),
                    selected: active,
                    onTap: () => onSelected(d),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    pill: true,
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(weekday(d).toUpperCase(),
                              style: GbCustomerText.label(context).copyWith(
                                  fontSize: 11,
                                  letterSpacing: 0,
                                  color: active
                                      ? s.onPrimary
                                      : s.onSurfaceVariant)),
                          Text('${d.day}',
                              style: GoBarberTypography.monoMd().copyWith(
                                  color: active ? s.onPrimary : s.onSurface,
                                  fontWeight: FontWeight.w700)),
                        ])));
          },
        ));
  }
}

class GbServiceGrid extends StatelessWidget {
  const GbServiceGrid({
    super.key,
    required this.services,
    required this.selectedIds,
    required this.onToggle,
  });

  final List<Service> services;
  final Set<String> selectedIds;
  final ValueChanged<Service> onToggle;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var index = 0; index < services.length; index += 2) {
      final first = services[index];
      if (index + 1 < services.length) {
        rows.add(Row(children: [
          Expanded(
              child: _ServiceCard(
                  service: first,
                  selected: selectedIds.contains(first.id),
                  onTap: () => onToggle(first))),
          const SizedBox(width: 8),
          Expanded(
              child: _ServiceCard(
                  service: services[index + 1],
                  selected: selectedIds.contains(services[index + 1].id),
                  onTap: () => onToggle(services[index + 1]))),
        ]));
      } else {
        rows.add(_ServiceCard(
            service: first,
            selected: selectedIds.contains(first.id),
            onTap: () => onToggle(first),
            horizontal: true));
      }
    }
    return Column(children: [
      for (var i = 0; i < rows.length; i++) ...[
        if (i > 0) const SizedBox(height: 8),
        rows[i],
      ],
    ]);
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard(
      {required this.service,
      required this.selected,
      required this.onTap,
      this.horizontal = false});
  final Service service;
  final bool selected;
  final VoidCallback onTap;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l = context.l10n;
    final foreground = selected ? s.onPrimary : s.onSurface;
    final duration = l.minutesShort(service.minutes);
    final price = formatTnd(service.priceMillimes, l.localeName);
    final radius = BorderRadius.circular(12);
    final decoration = BoxDecoration(
      color: selected ? s.primary : s.surfaceContainerLow,
      borderRadius: radius,
      border: selected ? null : Border.all(color: s.outlineVariant),
    );
    final namePrice =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(service.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(color: foreground)),
      Text(price,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoBarberTypography.monoSm()
              .copyWith(color: foreground, fontWeight: FontWeight.w600)),
    ]);
    return Semantics(
      button: true,
      selected: selected,
      label: '${service.name}, $duration, $price',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('service-${service.id}'),
          borderRadius: radius,
          onTap: onTap,
          child: DecoratedBox(
            decoration: decoration,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: horizontal
                  ? Row(children: [
                      Icon(Icons.content_cut, size: 18, color: foreground),
                      const SizedBox(width: 10),
                      Expanded(child: namePrice),
                      Text(duration,
                          style: GoBarberTypography.monoSm()
                              .copyWith(color: foreground)),
                      const SizedBox(width: 12),
                      Text(price,
                          style: GoBarberTypography.monoSm().copyWith(
                              color: foreground, fontWeight: FontWeight.w600)),
                    ])
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Row(children: [
                            Icon(Icons.content_cut,
                                size: 18, color: foreground),
                            const Spacer(),
                            Text(duration,
                                style: GoBarberTypography.monoSm()
                                    .copyWith(color: foreground)),
                          ]),
                          const SizedBox(height: 8),
                          namePrice,
                        ]),
            ),
          ),
        ),
      ),
    );
  }
}

class GbTimeGrid extends StatelessWidget {
  const GbTimeGrid(
      {super.key,
      required this.times,
      required this.selected,
      required this.format,
      required this.onSelected,
      this.isAvailable});
  final List<DateTime> times;
  final DateTime? selected;
  final String Function(DateTime) format;
  final ValueChanged<DateTime> onSelected;
  final bool Function(DateTime)? isAvailable;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, constraints) {
      const columns = 4;
      const spacing = 8.0;
      final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (var i = 0; i < times.length; i++)
            SizedBox(
              width: width,
              height: 34,
              child: Builder(builder: (context) {
                final active = times[i] == selected;
                final available = isAvailable == null || isAvailable!(times[i]);
                final radius = BorderRadius.circular(6);
                return Semantics(
                  button: true,
                  enabled: available,
                  selected: active,
                  label: format(times[i]),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: ValueKey('time-${times[i].toIso8601String()}'),
                      borderRadius: radius,
                      onTap: available ? () => onSelected(times[i]) : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        decoration: BoxDecoration(
                          color: active ? s.primary : s.surface,
                          borderRadius: radius,
                          border: active
                              ? null
                              : Border.all(color: s.outlineVariant),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          format(times[i]),
                          style: GoBarberTypography.monoSm().copyWith(
                            fontSize: 12,
                            color: active
                                ? s.onPrimary
                                : available
                                    ? s.onSurface
                                    : s.onSurface.withValues(alpha: .4),
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
        ],
      );
    });
  }
}

class GbSegmentedPills extends StatelessWidget {
  const GbSegmentedPills(
      {super.key,
      required this.labels,
      required this.index,
      required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  TextSpan _label(String label, Color color) {
    final spans = <InlineSpan>[];
    var start = 0;
    for (final match in RegExp(r'[0-9٠-٩]+').allMatches(label)) {
      if (match.start > start)
        spans.add(TextSpan(text: label.substring(start, match.start)));
      spans.add(TextSpan(
          text: match.group(0),
          style: GoBarberTypography.monoSm().copyWith(color: color)));
      start = match.end;
    }
    if (start < label.length) spans.add(TextSpan(text: label.substring(start)));
    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
              child: GbSelectionTile(
                  selected: index == i,
                  pill: true,
                  onTap: () => onChanged(i),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  child: Center(
                      child: Text.rich(
                          _label(
                              labels[i],
                              index == i
                                  ? Theme.of(context).colorScheme.onPrimary
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant),
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: index == i
                                      ? Theme.of(context).colorScheme.onPrimary
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant))))),
        ],
      ]);
}

class GbBookingSummaryBar extends StatelessWidget {
  const GbBookingSummaryBar(
      {super.key,
      required this.date,
      required this.details,
      required this.emptyLabel,
      required this.confirmLabel,
      required this.onConfirm,
      this.saving = false});
  final String? date;
  final String details;
  final String emptyLabel, confirmLabel;
  final VoidCallback? onConfirm;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Material(
      key: const ValueKey('booking-confirm-bar'),
      color: Colors.transparent,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: s.tertiaryContainer,
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(color: s.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: date == null
                        ? Text(emptyLabel, style: GbCustomerText.muted(context))
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                date!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GbCustomerText.muted(context).copyWith(
                                  color: s.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                details,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoBarberTypography.monoSm().copyWith(
                                  color: s.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: onConfirm,
                    style: ElevatedButton.styleFrom(
                      disabledBackgroundColor: s.primary.withValues(alpha: .4),
                      disabledForegroundColor: s.onPrimary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      minimumSize: const Size(0, 42),
                      shape: const StadiumBorder(),
                    ),
                    child: saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            confirmLabel,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: s.onPrimary,
                                ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GbSuccessBanner extends StatelessWidget {
  const GbSuccessBanner(
      {super.key, required this.title, required this.message});
  final String title, message;
  @override
  Widget build(BuildContext context) {
    final c =
        Theme.of(context).extension<GoBarberColors>() ?? GoBarberColors.light;
    final s = Theme.of(context).colorScheme;
    return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: c.warmOatCream, borderRadius: BorderRadius.circular(16)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.check_circle, color: s.onSurface),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: GbCustomerText.section(context).copyWith(
                        color: s.onSurface, fontWeight: FontWeight.w700)),
                Text(message,
                    style: GbCustomerText.muted(context)
                        .copyWith(color: s.onSurface)),
              ])),
        ]));
  }
}

class GbBarberHero extends StatelessWidget {
  const GbBarberHero(
      {super.key,
      required this.name,
      required this.role,
      required this.onBack,
      this.rating,
      this.shopName = '',
      this.image});
  final String name, role;
  final String? rating;
  final String shopName;
  final VoidCallback onBack;
  final ImageProvider? image;
  @override
  Widget build(BuildContext context) {
    final c =
        Theme.of(context).extension<GoBarberColors>() ?? GoBarberColors.light;
    final s = Theme.of(context).colorScheme;
    return SizedBox(
        height: 240,
        child: Stack(fit: StackFit.expand, children: [
          if (image != null)
            Image(
                image: image!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => DecoratedBox(
                    decoration: BoxDecoration(color: c.containerLow),
                    child: Center(
                        child: Icon(Icons.content_cut,
                            size: 72,
                            color: s.onSurfaceVariant.withValues(alpha: .20)))))
          else ...[
            DecoratedBox(decoration: BoxDecoration(color: c.containerLow)),
            Center(
                child: Icon(Icons.content_cut,
                    size: 72,
                    color: s.onSurfaceVariant.withValues(alpha: .20))),
          ],
          const DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [.5, 1],
                      colors: [Colors.transparent, Color(0x99000000)]))),
          PositionedDirectional(
              top: 16,
              start: 20,
              child: GbIconButton(
                  size: 40,
                  icon: Directionality.of(context) == TextDirection.rtl
                      ? Icons.arrow_forward
                      : Icons.arrow_back,
                  onPressed: onBack)),
          PositionedDirectional(
              start: 20,
              end: 20,
              bottom: 16,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (shopName.isNotEmpty)
                      Text(shopName,
                          style: GoBarberTypography.monoSm()
                              .copyWith(color: c.warmOatCream)),
                    Text(name,
                        style: GbCustomerText.name(context)
                            .copyWith(color: c.warmOatCream)),
                    const SizedBox(height: 4),
                    Text(role,
                        style: GbCustomerText.muted(context)
                            .copyWith(color: c.warmOatCream)),
                    if (rating != null) const SizedBox(height: 4),
                    if (rating != null)
                      Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (rating != null) ...[
                              Icon(Icons.star, size: 14, color: c.accent),
                              Text(rating!,
                                  style: GoBarberTypography.monoSm()
                                      .copyWith(color: s.onSurface)),
                              const SizedBox(width: 8),
                            ],
                            Text(role.toUpperCase(),
                                style: GbCustomerText.label(context)
                                    .copyWith(color: c.accent)),
                          ]),
                  ])),
        ]));
  }
}

enum GbClientStatus { pending, confirmed, inProgress, completed, cancelled }

class GbClientStatusBadge extends StatelessWidget {
  const GbClientStatusBadge(
      {super.key, required this.status, required this.label});
  final GbClientStatus status;
  final String label;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final c =
        Theme.of(context).extension<GoBarberColors>() ?? GoBarberColors.light;
    final (background, foreground) = switch (status) {
      GbClientStatus.pending => (s.surfaceContainerLow, s.onSurfaceVariant),
      GbClientStatus.confirmed || GbClientStatus.inProgress => (
          c.infoContainer,
          c.onInfo
        ),
      GbClientStatus.completed => (c.lime, GoBarberColors.heroInk),
      GbClientStatus.cancelled => (c.errorContainer, c.onError),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(9999)),
      child: Text(label.toUpperCase(),
          style: GbCustomerText.label(context)
              .copyWith(fontSize: 11, letterSpacing: 0, color: foreground)),
    );
  }
}

class GbDatePriceStrip extends StatelessWidget {
  const GbDatePriceStrip(
      {super.key,
      required this.date,
      required this.price,
      this.highlightPrice = true});
  final String date, price;
  final bool highlightPrice;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final c =
        Theme.of(context).extension<GoBarberColors>() ?? GoBarberColors.light;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
          color: s.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Expanded(
            child: Text(date,
                style:
                    GoBarberTypography.monoSm().copyWith(color: s.onSurface))),
        const SizedBox(width: 8),
        Text(price,
            style: GoBarberTypography.monoMd().copyWith(
                color: highlightPrice ? c.amberInk : s.onSurface,
                fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class GbCardAction extends StatelessWidget {
  const GbCardAction(
      {super.key,
      required this.label,
      required this.onPressed,
      this.primary = false});
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
              backgroundColor: primary ? s.primary : s.surfaceContainerLow,
              foregroundColor: primary ? s.onPrimary : s.onSurface,
              shape: const StadiumBorder(),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          child: Text(label,
              style: GbCustomerText.muted(context).copyWith(
                  color: primary ? s.onPrimary : s.onSurface,
                  fontWeight: FontWeight.w600)),
        ));
  }
}

class GbAppointmentCard extends StatelessWidget {
  const GbAppointmentCard(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.status,
      required this.statusLabel,
      required this.date,
      required this.price,
      this.note,
      this.tracking,
      this.action,
      this.avatarImage,
      this.past = false});
  final String title, subtitle, statusLabel, date, price;
  final String? note;
  final GbClientStatus status;
  final Widget? tracking, action;
  final ImageProvider? avatarImage;
  final bool past;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GbCard(
      salon: true,
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Row(children: [
            GbAvatar(
                initials: title.isEmpty ? '?' : title[0],
                image: avatarImage,
                size: 40),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(subtitle.split(' • ').first,
                      style: GbCustomerText.title(context)),
                  Text(title, style: GbCustomerText.muted(context)),
                ])),
            GbClientStatusBadge(status: status, label: statusLabel),
          ]),
        ),
        Divider(height: 1, color: scheme.outlineVariant),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Expanded(child: _appointmentDatum(context, 'Date', date)),
            Expanded(
                child: _appointmentDatum(
                    context, 'Heure', date.split('•').last.trim())),
            Expanded(
                child:
                    _appointmentDatum(context, 'Total', price, alignEnd: true)),
          ]),
        ),
        if (note != null)
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(note!, style: GbCustomerText.muted(context))),
        if (tracking != null)
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: tracking!),
        if (action != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 12, 8),
                child: action!),
          ),
      ]),
    );
  }

  Widget _appointmentDatum(BuildContext context, String label, String value,
      {bool alignEnd = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: scheme.onSurfaceVariant)),
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                GoBarberTypography.monoSm().copyWith(color: scheme.onSurface)),
      ],
    );
  }
}
