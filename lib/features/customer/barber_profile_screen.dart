import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/config/app_config.dart';
import 'package:gobarber/core/domain/availability.dart' show freeSlots;
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/format/date_format.dart';
import 'package:gobarber/core/format/money.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/features/customer/barber_booking_controller.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/catalog_provider.dart';

void openBarberProfile(BuildContext context, Barber barber,
    [Service? initial]) {
  Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BarberProfileScreen(
            barber: barber,
            canBook: AppConfig.useMockData || barber.userId.isNotEmpty,
            initial: initial),
      ));
}

class BarberProfileScreen extends StatefulWidget {
  const BarberProfileScreen(
      {super.key, required this.barber, required this.canBook, this.initial});
  final Barber barber;
  final bool canBook;
  final Service? initial;

  @override
  State<BarberProfileScreen> createState() => _BarberProfileScreenState();
}

class _BarberProfileScreenState extends State<BarberProfileScreen> {
  late final BarberBookingController booking;
  final scrollController = ScrollController();
  int tab = 0;
  String? successMessage;

  @override
  void initState() {
    super.initState();
    booking = BarberBookingController(
        barber: widget.barber,
        catalog: context.read<CatalogProvider>(),
        appointments: context.read<AppointmentProvider>(),
        auth: context.read<AuthProvider>(),
        initial: widget.initial);
    booking.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) booking.loadAvailability();
    });
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    booking.removeListener(_refresh);
    booking.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final at = booking.slot!;
    final l = context.l10n;
    final result = await booking.confirm();
    if (!mounted) return;
    if (result != null) {
      AppNotifier.error(errorText(l, result));
      return;
    }
    setState(() => successMessage =
        l.bookingRequested(whenLabel(l, at), widget.barber.name));
    if (scrollController.hasClients) {
      scrollController.animateTo(0,
          duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<CatalogProvider>();
    final l = context.l10n;
    final b = widget.barber;
    final bookingEnabled = widget.canBook &&
        (AppConfig.useMockData || AppConfig.firestoreBookingEnabled);
    final dates = List.generate(
        14 - booking.windowStart < 5 ? 14 - booking.windowStart : 5,
        (i) => DateTime(booking.firstDay.year, booking.firstDay.month,
            booking.firstDay.day + booking.windowStart + i));
    final month = fmtDate('MMMM y', dates.first, l.localeName);
    return GbScaffold(
      extendBody: false,
      bottomNavigationBar: tab == 0 && successMessage == null
          ? GbBookingSummaryBar(
              date: booking.slot == null
                  ? null
                  : fmtDate('EEEE d MMMM', booking.day, l.localeName),
              details: booking.slot == null
                  ? ''
                  : '${hm(booking.slot!)} • ${l.minutesShort(booking.minutes)} • ${formatTnd(booking.price, l.localeName)}',
              emptyLabel: l.chooseTimePrompt,
              confirmLabel: l.confirmAction,
              saving: booking.saving,
              onConfirm: !bookingEnabled ||
                      booking.slot == null ||
                      booking.selected.isEmpty ||
                      booking.saving
                  ? null
                  : _confirm)
          : null,
      child: ListView(controller: scrollController, children: [
        // TODO(redesign): the public barber model has no hero photo.
        GbBarberHero(
            name: b.name,
            role: b.specialty,
            rating: b.reviews > 0
                ? '${b.rating.toStringAsFixed(1)} (${b.reviews})'
                : null,
            onBack: () => Navigator.maybePop(context)),
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: GbSegmentedPills(
                labels: [l.bookingTitle, l.portfolioTitle, l.reviewsTitle],
                index: tab,
                onChanged: (i) => setState(() => tab = i))),
        if (tab != 0)
          Padding(
              padding: const EdgeInsets.all(20),
              // TODO(redesign): portfolio photos and review text are not in the public model.
              child: GbCard(
                  child: Text(tab == 1 ? l.noPortfolio : l.noReviews,
                      style: GbCustomerText.muted(context)))),
        if (tab == 0)
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 80),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (successMessage != null) ...[
                      GbSuccessBanner(
                          title: l.bookingDone, message: successMessage!),
                      const SizedBox(height: 20),
                    ],
                    GbBookingSection(
                        label: l.selectService,
                        child: Column(children: [
                          for (final service in booking.services)
                            Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: GbServicePill(
                                    name: service.name,
                                    key: ValueKey('service-${service.id}'),
                                    duration: l.minutesShort(service.minutes),
                                    price: formatTnd(
                                        service.priceMillimes, l.localeName),
                                    selected: booking.selectedServiceIds
                                        .contains(service.id),
                                    onTap: () {
                                      if (!booking.toggleService(service)) {
                                        AppNotifier.warning(
                                            l.serviceSelectionLimit);
                                      } else {
                                        setState(() => successMessage = null);
                                      }
                                    })),
                        ])),
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(
                          child: Text(
                              month.isEmpty
                                  ? month
                                  : '${month[0].toUpperCase()}${month.substring(1)}',
                              style: GbCustomerText.section(context))),
                      SizedBox.square(
                          dimension: 32,
                          child: GbIconButton(
                              size: 32,
                              icon: Directionality.of(context) ==
                                      TextDirection.rtl
                                  ? Icons.chevron_right
                                  : Icons.chevron_left,
                              onPressed: booking.windowStart == 0
                                  ? null
                                  : () => booking.moveWindow(-5))),
                      const SizedBox(width: 8),
                      SizedBox.square(
                          dimension: 32,
                          child: GbIconButton(
                              size: 32,
                              icon: Directionality.of(context) ==
                                      TextDirection.rtl
                                  ? Icons.chevron_left
                                  : Icons.chevron_right,
                              onPressed: booking.windowStart >= 10
                                  ? null
                                  : () => booking.moveWindow(5))),
                    ]),
                    const SizedBox(height: 16),
                    GbBookingSection(
                        label: l.dateTitle,
                        child: GbDateStrip(
                            dates: dates,
                            selected: booking.day,
                            weekday: (d) => fmtDate('EEE', d, l.localeName),
                            onSelected: (d) {
                              successMessage = null;
                              booking.selectDay(d);
                            })),
                    const SizedBox(height: 20),
                    GbBookingSection(
                        label: l.availableTime,
                        child: !bookingEnabled
                            ? Text(l.bookingUnavailable,
                                style: GbCustomerText.muted(context))
                            : booking.error != null
                                ? Text(errorText(l, booking.error!))
                                : booking.loading
                                    ? const Center(
                                        child: CircularProgressIndicator())
                                    : booking.selected.isEmpty
                                        ? Text(l.noOpenings,
                                            style:
                                                GbCustomerText.muted(context))
                                        : Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                                if (booking.free.isEmpty)
                                                  Text(l.noOpenings,
                                                      style:
                                                          GbCustomerText.muted(
                                                              context)),
                                                GbTimeGrid(
                                                    times: freeSlots(
                                                        barber: b,
                                                        day: booking.day,
                                                        minutes:
                                                            booking.minutes,
                                                        existing: const [],
                                                        now: DateTime.now()),
                                                    isAvailable:
                                                        booking.free.contains,
                                                    selected: booking.slot,
                                                    format: hm,
                                                    onSelected: (t) {
                                                      successMessage = null;
                                                      booking.selectTime(t);
                                                    }),
                                              ])),
                  ])),
      ]),
    );
  }
}
