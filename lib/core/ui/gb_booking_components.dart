import 'package:flutter/material.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/gb_components.dart';

/// Text styles used by the customer screens.
class GbCustomerText {
  GbCustomerText._();
  static TextStyle _base(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium!;
  static TextStyle page(BuildContext c) => _base(c).copyWith(
      fontSize: 30,
      height: 1.15,
      fontWeight: FontWeight.w600,
      letterSpacing: -.6);
  static TextStyle name(BuildContext c) => _base(c).copyWith(
      fontSize: 24,
      height: 1.25,
      letterSpacing: 0,
      fontWeight: FontWeight.w700);
  static TextStyle title(BuildContext c) => _base(c).copyWith(
      fontSize: 16,
      height: 1.35,
      letterSpacing: 0,
      fontWeight: FontWeight.w600);
  static TextStyle section(BuildContext c) => _base(c).copyWith(
      fontSize: 14, height: 1.4, letterSpacing: 0, fontWeight: FontWeight.w600);
  static TextStyle muted(BuildContext c, {bool body = false}) =>
      _base(c).copyWith(
          fontSize: body ? 14 : 12,
          height: body ? 1.45 : 1.35,
          letterSpacing: .1,
          color: Theme.of(c).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w400);
  static TextStyle label(BuildContext c) =>
      muted(c).copyWith(fontWeight: FontWeight.w600, letterSpacing: 1);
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
    final radius = BorderRadius.circular(pill ? 9999 : 16);
    return Semantics(
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: selected
              ? s.primary
              : s.surfaceContainerLowest
                  .withValues(alpha: onTap == null ? .4 : 1),
          borderRadius: radius,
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
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('${d.day}',
                              style: GoBarberTypography.monoMd().copyWith(
                                  color: active ? s.onPrimary : s.onSurface,
                                  fontWeight: FontWeight.w700)),
                          Text(weekday(d).toUpperCase(),
                              style: GbCustomerText.label(context).copyWith(
                                  fontSize: 11,
                                  letterSpacing: 0,
                                  color: active
                                      ? s.onPrimary
                                      : s.onSurfaceVariant)),
                        ])));
          },
        ));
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
    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          mainAxisExtent: 40),
      itemCount: times.length,
      itemBuilder: (_, i) {
        final active = times[i] == selected;
        final available = isAvailable == null || isAvailable!(times[i]);
        return GbSelectionTile(
            key: ValueKey('time-${times[i].toIso8601String()}'),
            selected: active,
            pill: true,
            onTap: available ? () => onSelected(times[i]) : null,
            padding: EdgeInsets.zero,
            child: Center(
                child: Text(format(times[i]),
                    style: GoBarberTypography.monoSm().copyWith(
                        color: active
                            ? s.onPrimary
                            : available
                                ? s.onSurface
                                : s.onSurface.withValues(alpha: .4),
                        fontWeight:
                            active ? FontWeight.w700 : FontWeight.w600))));
      },
    );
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
    final c =
        Theme.of(context).extension<GoBarberColors>() ?? GoBarberColors.light;
    return Material(
        key: const ValueKey('booking-confirm-bar'),
        color: s.surface.withValues(alpha: .95),
        child: DecoratedBox(
            decoration: BoxDecoration(
                border: Border(top: BorderSide(color: s.outlineVariant))),
            child: SafeArea(
                top: false,
                child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                              child: date == null
                                  ? Text(emptyLabel,
                                      style: GbCustomerText.muted(context))
                                  : Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                          Row(children: [
                                            Icon(Icons.calendar_today,
                                                size: 14, color: c.amberInk),
                                            const SizedBox(width: 6),
                                            Expanded(
                                                child: Text(date!,
                                                    style: GbCustomerText.muted(
                                                            context)
                                                        .copyWith(
                                                            color: s.onSurface,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w600))),
                                          ]),
                                          Text(details,
                                              style: GoBarberTypography.monoSm()
                                                  .copyWith(
                                                      color:
                                                          s.onSurfaceVariant)),
                                        ])),
                          const SizedBox(width: 12),
                          ElevatedButton(
                              onPressed: onConfirm,
                              style: ElevatedButton.styleFrom(
                                  disabledBackgroundColor:
                                      s.primary.withValues(alpha: .4),
                                  disabledForegroundColor: s.onPrimary,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 12),
                                  minimumSize: const Size(0, 42),
                                  shape: const StadiumBorder()),
                              child: saving
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2))
                                  : Text(confirmLabel,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: s.onPrimary))),
                        ])))));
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
            color: c.lime, borderRadius: BorderRadius.circular(16)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.check_circle, color: s.onPrimary),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: GbCustomerText.section(context).copyWith(
                        color: s.onPrimary, fontWeight: FontWeight.w700)),
                Text(message,
                    style: GbCustomerText.muted(context)
                        .copyWith(color: s.onPrimary)),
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
      this.rating});
  final String name, role;
  final String? rating;
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) {
    final c =
        Theme.of(context).extension<GoBarberColors>() ?? GoBarberColors.light;
    final ink = GoBarberColors.heroInk;
    final white = GoBarberColors.onHeroInk;
    return SizedBox(
        height: 288,
        child: Stack(fit: StackFit.expand, children: [
          DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [c.containerHigh, c.containerHighest]))),
          Center(
              child: Icon(Icons.content_cut,
                  size: 72, color: ink.withValues(alpha: .25))),
          DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                ink.withValues(alpha: .2),
                ink.withValues(alpha: .3),
                ink.withValues(alpha: .85)
              ]))),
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
                    Text(name,
                        style: GbCustomerText.name(context)
                            .copyWith(color: white)),
                    const SizedBox(height: 4),
                    Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (rating != null) ...[
                            Icon(Icons.star, size: 14, color: c.accent),
                            Text(rating!,
                                style: GoBarberTypography.monoSm()
                                    .copyWith(color: white)),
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
      this.past = false});
  final String title, subtitle, statusLabel, date, price;
  final String? note;
  final GbClientStatus status;
  final Widget? tracking, action;
  final bool past;
  @override
  Widget build(BuildContext context) => GbCard(
      salon: true,
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title, style: GbCustomerText.title(context)),
                const SizedBox(height: 2),
                Text(subtitle, style: GbCustomerText.muted(context)),
              ])),
          const SizedBox(width: 8),
          GbClientStatusBadge(status: status, label: statusLabel),
        ]),
        const SizedBox(height: 14),
        GbDatePriceStrip(date: date, price: price, highlightPrice: !past),
        if (note != null) ...[
          const SizedBox(height: 4),
          Text(note!, style: GbCustomerText.muted(context)),
        ],
        if (tracking != null) ...[const SizedBox(height: 12), tracking!],
        if (action != null) ...[const SizedBox(height: 12), action!],
      ]));
}
