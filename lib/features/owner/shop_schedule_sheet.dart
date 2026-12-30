import 'package:flutter/material.dart';
import 'package:gobarber/core/format/date_format.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/models/shop.dart';

/// Values chosen in the shop hours sheet.
class ShopSchedule {
  const ShopSchedule(
      this.openMinutes, this.closeMinutes, this.dayOff, this.dayOffPolicy);

  final int openMinutes;
  final int closeMinutes;
  final int dayOff;
  final DayOffPolicy dayOffPolicy;
}

/// Returns the new schedule on save, null when the sheet is dismissed.
Future<ShopSchedule?> showShopScheduleSheet(BuildContext context, Shop shop) =>
    showModalBottomSheet<ShopSchedule>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _ShopScheduleSheet(shop: shop),
    );

class _ShopScheduleSheet extends StatefulWidget {
  const _ShopScheduleSheet({required this.shop});
  final Shop shop;

  @override
  State<_ShopScheduleSheet> createState() => _ShopScheduleSheetState();
}

class _ShopScheduleSheetState extends State<_ShopScheduleSheet> {
  late int openMinutes = widget.shop.openMinutes;
  late int closeMinutes = widget.shop.closeMinutes;
  late int dayOff = widget.shop.dayOff;
  late DayOffPolicy policy = widget.shop.dayOffPolicy;
  bool invalid = false;

  Future<void> pickTime({required bool opening}) async {
    final current = opening ? openMinutes : closeMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: current ~/ 60 > 23 ? 23 : current ~/ 60,
          minute: current == 1440 ? 59 : current % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final value = picked.hour * 60 + picked.minute;
      if (opening) {
        openMinutes = value;
      } else {
        closeMinutes = value;
      }
      invalid = false;
    });
  }

  String timeText(int minutes) => minutes == 1440
      ? '24:00'
      : hm(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));

  String dayLabel(int weekday) {
    final text = fmtDate(
            'EEE', DateTime(2024, 1, weekday), context.l10n.localeName)
        .replaceAll('.', '');
    return text[0].toUpperCase() + text.substring(1);
  }

  void save() {
    if (openMinutes >= closeMinutes) {
      setState(() => invalid = true);
      return;
    }
    Navigator.pop(
        context, ShopSchedule(openMinutes, closeMinutes, dayOff, policy));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final label =
        theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.shop.name} • ${l.scheduleSettings}'.toUpperCase(),
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: s.onSurfaceVariant, letterSpacing: 1),
                  ),
                  const SizedBox(height: 4),
                  Text(l.editShopSchedule,
                      style: theme.textTheme.headlineSmall),
                ],
              ),
            ),
            IconButton.outlined(
              tooltip: l.close,
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: _TimeCard(
                icon: Icons.wb_sunny_outlined,
                label: l.scheduleOpening,
                value: timeText(openMinutes),
                onTap: () => pickTime(opening: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _TimeCard(
                icon: Icons.dark_mode_outlined,
                label: l.scheduleClosing,
                value: timeText(closeMinutes),
                onTap: () => pickTime(opening: false),
              ),
            ),
          ]),
          const SizedBox(height: 18),
          Text(l.dayOffPolicy, style: label),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _PolicyCard(
                    icon: Icons.storefront_outlined,
                    title: l.scheduleWholeShop,
                    subtitle: l.scheduleWholeShopHint,
                    selected: policy == DayOffPolicy.shopWide,
                    onTap: () =>
                        setState(() => policy = DayOffPolicy.shopWide),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PolicyCard(
                    icon: Icons.content_cut,
                    title: l.scheduleByBarber,
                    subtitle: l.scheduleByBarberHint,
                    selected: policy == DayOffPolicy.perBarber,
                    onTap: () => setState(() {
                      policy = DayOffPolicy.perBarber;
                      dayOff = 0;
                    }),
                  ),
                ),
              ],
            ),
          ),
          if (policy == DayOffPolicy.shopWide) ...[
            const SizedBox(height: 18),
            Text(l.fieldDayOff, style: label),
            const SizedBox(height: 8),
            // 0 = no day off, 1..7 = Monday..Sunday, four per row.
            for (var start = 0; start < 8; start += 4)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  for (var day = start; day < start + 4; day++) ...[
                    if (day > start) const SizedBox(width: 8),
                    Expanded(
                      child: _DayButton(
                        label: day == 0 ? l.scheduleNoDay : dayLabel(day),
                        selected: dayOff == day,
                        onTap: () => setState(() => dayOff = day),
                      ),
                    ),
                  ],
                ]),
              ),
          ],
          if (invalid)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l.invalidSchedule, style: TextStyle(color: s.error)),
            ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.cancel),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: save,
                child: Text(l.scheduleSave),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _TimeCard extends StatelessWidget {
  const _TimeCard(
      {required this.icon,
      required this.label,
      required this.value,
      required this.onTap});
  final IconData icon;
  final String label, value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Material(
      color: s.surfaceContainerLow,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: s.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon, size: 14, color: s.primary),
                const SizedBox(width: 4),
                Flexible(child: Text(label, style: theme.textTheme.labelSmall)),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(value,
                        style: theme.textTheme.titleLarge?.copyWith(
                            color: s.primary, fontWeight: FontWeight.w700)),
                  ),
                ),
                Icon(Icons.keyboard_arrow_down, color: s.onSurfaceVariant),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.selected,
      required this.onTap});
  final IconData icon;
  final String title, subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? s.tertiaryContainer : s.surfaceContainerLow,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
                color: selected ? s.onTertiaryContainer : s.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(icon, size: 18, color: s.onTertiaryContainer),
                    Icon(
                        selected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 18,
                        color:
                            selected ? s.onTertiaryContainer : s.outlineVariant),
                  ],
                ),
                const SizedBox(height: 6),
                Text(title,
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Text(subtitle,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: s.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? s.primary : s.surfaceContainerLow,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: selected ? s.primary : s.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: theme.textTheme.labelMedium?.copyWith(
                          color: selected ? s.onPrimary : s.onSurface,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
