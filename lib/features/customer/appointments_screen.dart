import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/format/date_format.dart';
import 'package:gobarber/core/format/money.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/core/widgets/ui.dart' show statusLabel;
import 'package:gobarber/features/customer/barber_profile_screen.dart';
import 'package:gobarber/features/customer/appointment_tracking_panel.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/catalog_provider.dart';
import 'package:gobarber/providers/shop_provider.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});
  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  int tab = 0;
  Status? statusFilter;
  bool rebooking = false;
  final _promptedRatingIds = <String>{};
  Map<String, Status>? _knownAppointmentStatuses;

  Future<void> _rebook(Appointment appointment) async {
    if (rebooking) return;
    final catalog = context.read<CatalogProvider>();
    final l = context.l10n;
    setState(() => rebooking = true);
    if (catalog.barberById(appointment.barberId) == null) {
      await catalog.load(
          shopId: appointment.shopId.isEmpty ? null : appointment.shopId);
    }
    if (!mounted) return;
    setState(() => rebooking = false);
    final barber = catalog.barberById(appointment.barberId);
    if (barber == null) {
      AppNotifier.error(
          catalog.error == null ? l.noBarber : errorText(l, catalog.error!));
      return;
    }
    final service = catalog.services
        .where((s) => s.id == appointment.serviceId)
        .firstOrNull;
    openBarberProfile(context, barber, service);
  }

  GbClientStatus _status(Status status) => switch (status) {
        Status.pending => GbClientStatus.pending,
        Status.confirmed => GbClientStatus.confirmed,
        Status.checkedIn => GbClientStatus.inProgress,
        Status.completed => GbClientStatus.completed,
        Status.cancelled || Status.rejected => GbClientStatus.cancelled,
      };

  Future<void> _cancel(Appointment a, AppointmentProvider ap) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: Text(l.cancelAppointment),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: Text(l.cancel)),
                TextButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    style: TextButton.styleFrom(
                        foregroundColor: Theme.of(dialog).colorScheme.error),
                    child: Text(l.confirmAction)),
              ],
            ));
    if (ok == true) await ap.setStatus(a, Status.cancelled);
  }

  Future<void> _rateShop(
      Appointment appointment, AppointmentProvider ap) async {
    final l = context.l10n;
    final rating = await showDialog<int>(
      context: context,
      builder: (dialog) {
        var selected = 0;
        return StatefulBuilder(
          builder: (dialog, setDialogState) => AlertDialog(
            title: Text(l.rateShop),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.rateShopPrompt),
                const SizedBox(height: 8),
                Text(
                  '${appointment.barberName} • ${appointment.displayServiceName}',
                  textAlign: TextAlign.center,
                  style: Theme.of(dialog).textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var value = 1; value <= 5; value++)
                      IconButton(
                        key: ValueKey('shop-rating-star-$value'),
                        tooltip: '$value',
                        onPressed: () => setDialogState(() => selected = value),
                        icon: Icon(value <= selected
                            ? Icons.star
                            : Icons.star_outline),
                        color: Theme.of(dialog).colorScheme.tertiary,
                      ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: Text(l.cancel)),
              TextButton(
                  onPressed: selected == 0
                      ? null
                      : () => Navigator.pop(dialog, selected),
                  child: Text(l.submitRating)),
            ],
          ),
        );
      },
    );
    if (!mounted || rating == null) return;
    try {
      await ap.rateShop(appointment, rating);
      if (!mounted) return;
      await context.read<ShopProvider>().load();
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          icon: Icon(Icons.check_circle_outline,
              color: Theme.of(dialog).colorScheme.primary),
          title: Text(l.shopRatingSaved),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialog), child: Text(l.close)),
          ],
        ),
      );
    } on AppException catch (error) {
      if (mounted) AppNotifier.error(errorText(l, error.code));
    } catch (_) {
      if (mounted) AppNotifier.error(errorText(l, ErrorCode.unknown));
    }
  }

  void _promptForShopRating(
      List<Appointment> appointments, AppointmentProvider provider) {
    if (!provider.loaded) return;
    final previousStatuses = _knownAppointmentStatuses;
    _knownAppointmentStatuses = {
      for (final appointment in appointments)
        appointment.id: appointment.status,
    };

    final appointment = appointments
        .where((a) =>
            a.status == Status.completed &&
            (previousStatuses == null ||
                (previousStatuses[a.id] != null &&
                    previousStatuses[a.id] != Status.completed)) &&
            a.shopRating == null &&
            a.shopId.isNotEmpty &&
            !_promptedRatingIds.contains(a.id))
        .toList()
      ..sort((a, b) => b.start.compareTo(a.start));
    if (appointment.isEmpty) return;
    final target = appointment.first;
    _promptedRatingIds.add(target.id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (tab != 1 || statusFilter != null) {
        setState(() {
          tab = 1;
          statusFilter = null;
        });
      }
      _rateShop(target, provider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ap = context.watch<AppointmentProvider>();
    final cat = context.watch<CatalogProvider>();
    final shops = context.watch<ShopProvider?>();
    final me = context.watch<AuthProvider>().user!;
    final now = DateTime.now();
    final all = ap.forCustomer(me.id);
    if (ap.loaded) _promptForShopRating(all, ap);
    final up = all
        .where((a) =>
            !a.status.releasesSlot &&
            a.status != Status.completed &&
            a.end.isAfter(now))
        .toList();
    final past = all.where((a) => !up.contains(a)).toList().reversed.toList();
    final baseItems = tab == 0 ? up : past;
    final filters = <Status?>[
      null,
      Status.confirmed,
      Status.pending,
      Status.cancelled,
      Status.rejected,
    ];
    final items = statusFilter == null
        ? baseItems
        : baseItems.where((a) => a.status == statusFilter).toList();

    String salonName(Appointment a) {
      final shop = shops?.shops.where((s) => s.id == a.shopId).firstOrNull;
      if (shop != null) return shop.name;
      final barber = cat.barberById(a.barberId);
      if (barber != null && barber.shop.isNotEmpty) return barber.shop;
      // TODO(redesign): legacy appointments may lack a public salon name.
      return a.barberName;
    }

    String dateRange(Appointment a) {
      final today = DateTime(now.year, now.month, now.day);
      final date = DateTime(a.start.year, a.start.month, a.start.day);
      final label = date == today
          ? l.todayLabel
          : date == DateTime(today.year, today.month, today.day + 1)
              ? l.tomorrowLabel
              : fmtDate('d MMM', a.start, l.localeName);
      return '$label • ${hm(a.start)} – ${hm(a.end)}';
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.titleAppointments, style: GbCustomerText.page(context)),
            const SizedBox(height: 4),
            Text(l.appointmentsSubtitle, style: GbCustomerText.muted(context)),
            const SizedBox(height: 16),
            GbSegmentedPills(
                labels: [l.tabUpcoming(up.length), l.tabPast(past.length)],
                index: tab,
                onChanged: (i) => setState(() => tab = i)),
            const SizedBox(height: 12),
            GbFilterChips(
              items: [
                GbFilterChipData(l.ownerFilterAll, count: baseItems.length),
                GbFilterChipData(l.statusConfirmed,
                    count: baseItems
                        .where((a) => a.status == Status.confirmed)
                        .length),
                GbFilterChipData(l.statusPending,
                    count: baseItems
                        .where((a) => a.status == Status.pending)
                        .length),
                GbFilterChipData(l.statusCancelled,
                    count: baseItems
                        .where((a) => a.status == Status.cancelled)
                        .length),
                GbFilterChipData(l.statusRejected,
                    count: baseItems
                        .where((a) => a.status == Status.rejected)
                        .length),
              ],
              selectedIndex: filters.indexOf(statusFilter),
              onSelected: (index) =>
                  setState(() => statusFilter = filters[index]),
            ),
          ])),
      if (ap.error != null)
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Expanded(
                  child: Text(errorText(l, ap.error!),
                      style: GbCustomerText.muted(context))),
              TextButton(onPressed: () => ap.load(me), child: Text(l.retry)),
            ])),
      Expanded(
          child: RefreshIndicator(
              onRefresh: () => ap.load(me),
              child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 112),
                  children: [
                    if (items.isEmpty)
                      Text(
                          baseItems.isEmpty
                              ? (tab == 0 ? l.noUpcoming : l.noHistory)
                              : l.noAppointmentsForFilter,
                          style: GbCustomerText.muted(context)),
                    for (final a in items)
                      GbAppointmentCard(
                        title: salonName(a),
                        subtitle: '${a.barberName} • ${a.displayServiceName}',
                        avatarImage:
                            cat.barberById(a.barberId)?.photoUrl == null
                                ? null
                                : NetworkImage(
                                    cat.barberById(a.barberId)!.photoUrl!),
                        status: _status(a.status),
                        statusLabel: statusLabel(l, a.status),
                        date: dateRange(a),
                        price: formatTnd(a.priceMillimes, l.localeName),
                        past: tab == 1,
                        note: tab == 0
                            ? l.payOnSite
                            : a.shopRating == null
                                ? null
                                : l.yourShopRating(a.shopRating!),
                        tracking: tab == 0
                            ? AppointmentTrackingPanel(
                                appointment: a, provider: ap)
                            : null,
                        action: tab == 0 && a.status.customerCanCancel
                            ? GbCardAction(
                                label: l.cancelAppointment,
                                onPressed: () => _cancel(a, ap))
                            : tab == 1 &&
                                    a.status == Status.completed &&
                                    a.shopRating == null &&
                                    a.shopId.isNotEmpty
                                ? GbCardAction(
                                    key: ValueKey('rate-shop-${a.id}'),
                                    label: l.rateShop,
                                    primary: true,
                                    onPressed: () => _rateShop(a, ap))
                                : tab == 1 && a.barberId.isNotEmpty
                                    ? GbCardAction(
                                        label: l.rebook,
                                        primary: true,
                                        onPressed: () => _rebook(a))
                                    : null,
                      ),
                  ]))),
    ]);
  }
}
