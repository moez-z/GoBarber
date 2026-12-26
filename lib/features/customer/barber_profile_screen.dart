import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/config/app_config.dart';
import 'package:gobarber/core/domain/availability.dart' show freeSlots;
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/format/date_format.dart';
import 'package:gobarber/core/format/money.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/features/customer/barber_booking_controller.dart';
import 'package:gobarber/features/portfolio/portfolio_view.dart';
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
        14 - booking.windowStart,
        (i) => DateTime(booking.firstDay.year, booking.firstDay.month,
            booking.firstDay.day + booking.windowStart + i));
    final month = fmtDate('MMMM y', dates.first, l.localeName);
    final summaryDay = booking.slot == null
        ? null
        : fmtDate('EEE d', booking.day, l.localeName)
            .replaceAll('.', '')
            .replaceFirstMapped(
                RegExp(r'^.'), (match) => match.group(0)!.toUpperCase());
    return GbScaffold(
      extendBody: true,
      bottomNavigationBar: tab == 0 && successMessage == null
          ? GbBookingSummaryBar(
              date: summaryDay == null
                  ? null
                  : '$summaryDay • ${hm(booking.slot!)}',
              details: booking.slot == null
                  ? ''
                  : '${l.minutesShort(booking.minutes)} • ${formatTnd(booking.price, l.localeName)}',
              emptyLabel: l.chooseTimePrompt,
              confirmLabel: l.reserve,
              saving: booking.saving,
              onConfirm: !bookingEnabled ||
                      booking.slot == null ||
                      booking.selected.isEmpty ||
                      booking.saving
                  ? null
                  : _confirm)
          : null,
      child: ListView(controller: scrollController, children: [
        GbBarberHero(
            name: b.name,
            role: b.specialty,
            shopName: b.shop,
            image: b.photoUrl == null ? null : NetworkImage(b.photoUrl!),
            onBack: () => Navigator.maybePop(context)),
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: _UnderlinedTabs(
                labels: [l.barberReserveTab, l.barberCutsTab, l.reviewsTitle],
                index: tab,
                onChanged: (i) => setState(() => tab = i))),
        if (tab == 1)
          Padding(
              padding: const EdgeInsets.all(20),
              child: b.shopId.isEmpty
                  ? GbCard(
                      child: Text(l.noPortfolio,
                          style: GbCustomerText.muted(context)))
                  : PortfolioView(shopId: b.shopId, barberId: b.id)),
        if (tab == 2)
          Padding(
              padding: const EdgeInsets.all(20),
              child: GbCard(
                  child: Text(l.noReviews,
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
                    Row(children: [
                      Expanded(
                          child: Text(l.barberServicesTitle,
                              style: GbCustomerText.label(context))),
                      Text(l.serviceSelectionHint,
                          style: GbCustomerText.muted(context)),
                    ]),
                    const SizedBox(height: 8),
                    GbServiceGrid(
                      services: booking.services,
                      selectedIds: booking.selectedServiceIds,
                      onToggle: (service) {
                        if (!booking.toggleService(service)) {
                          AppNotifier.warning(l.serviceSelectionLimit);
                        } else {
                          setState(() => successMessage = null);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                          child: Text(l.barberDayTitle,
                              style: GbCustomerText.label(context))),
                      Text(
                          month.isEmpty
                              ? month
                              : '${month[0].toUpperCase()}${month.substring(1)}',
                          style: GoBarberTypography.monoSm().copyWith(
                              color: Theme.of(context).colorScheme.tertiary)),
                    ]),
                    const SizedBox(height: 10),
                    GbDateStrip(
                        dates: dates,
                        selected: booking.day,
                        weekday: (d) => fmtDate('EEE', d, l.localeName),
                        onSelected: (d) {
                          successMessage = null;
                          booking.selectDay(d);
                        }),
                    const SizedBox(height: 14),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l.barberScheduleTitle,
                              style: GbCustomerText.label(context)),
                          const SizedBox(height: 8),
                          !bookingEnabled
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
                                                        style: GbCustomerText
                                                            .muted(context)),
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
                                                ]),
                        ]),
                  ])),
      ]),
    );
  }
}

class _UnderlinedTabs extends StatelessWidget {
  const _UnderlinedTabs({
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < labels.length; i++)
        Expanded(
          child: InkWell(
            onTap: () => onChanged(i),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: index == i ? s.primary : s.outlineVariant,
                    width: index == i ? 2 : 1,
                  ),
                ),
              ),
              child: Text(
                labels[i],
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: index == i ? s.primary : s.onSurfaceVariant,
                    ),
              ),
            ),
          ),
        ),
    ]);
  }
}
