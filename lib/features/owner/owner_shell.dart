import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/format/date_format.dart';
import 'package:gobarber/core/format/money.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/core/ui/ui.dart' as gb;
import 'package:gobarber/features/owner/employee_invitations_screen.dart';
import 'package:gobarber/features/profile/profile_screen.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/catalog_provider.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/invitation_provider.dart';
import 'package:gobarber/providers/shop_provider.dart';

/// Returns the entered values (trimmed) when the user taps "Add", otherwise null.
Future<List<String>?> ask(
  BuildContext c,
  String title,
  List<String> labels, {
  List<String>? initialValues,
}) {
  final ctl = labels.asMap().entries.map((entry) {
    final initial = initialValues != null && entry.key < initialValues.length
        ? initialValues[entry.key]
        : '';
    return TextEditingController(text: initial);
  }).toList();
  final l = c.l10n;
  return showDialog<List<String>>(
    context: c,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.el,
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextField(
                    controller: ctl[i],
                    decoration: InputDecoration(hintText: labels[i]))),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
        TextButton(
            onPressed: () =>
                Navigator.pop(ctx, ctl.map((e) => e.text.trim()).toList()),
            child: Text(initialValues == null ? l.add : l.saveChanges)),
      ],
    ),
  );
}

class _ShopSchedule {
  const _ShopSchedule(
      this.openMinutes, this.closeMinutes, this.dayOff, this.dayOffPolicy);

  final int openMinutes;
  final int closeMinutes;
  final int dayOff;
  final DayOffPolicy dayOffPolicy;
}

/// Shop owner (the former "admin" screens). Single-shop for now; multi-shop arrives in Phase 4.
class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});
  @override
  State<OwnerShell> createState() => _OwnerState();
}

class _OwnerState extends State<OwnerShell> {
  int i = 0;
  int overviewStatusFilter = 0;
  String? agendaBarberFilter;
  DateTime agendaDay = DateTime.now();
  StreamSubscription<List<EmployeeInvitation>>? _acceptedBarbers;
  Future<void> _sync = Future.value();
  Future<Shop?>? _ownerShop;

  @override
  void initState() {
    super.initState();
    final shopId = context.read<AuthProvider>().user?.shopId;
    if (shopId == null) return;
    _ownerShop = context.read<ShopProvider>().ownerShop(shopId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<InvitationProvider>().loadShop(shopId);
    });
    _acceptedBarbers =
        context.read<InvitationProvider>().watchAcceptedBarbers(shopId).listen(
      (accepted) {
        // One sync at a time, in the order the changes arrive.
        _sync = _sync.then((_) async {
          if (!mounted) return;
          await run(() => context.read<CatalogProvider>().syncAcceptedBarbers(
              shopId: shopId,
              accepted: accepted,
              specialty: context.l10n.employeeTypeBarber));
        });
      },
      onError: (Object e) => run(() async => throw e),
    );
  }

  @override
  void dispose() {
    _acceptedBarbers?.cancel();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    final l = context.l10n;
    try {
      await action();
    } on AppException catch (e) {
      AppNotifier.error(errorText(l, e.code));
    } catch (_) {
      AppNotifier.error(errorText(l, ErrorCode.unknown));
    }
  }

  Future<void> addService() async {
    final l = context.l10n;
    final cat = context.read<CatalogProvider>();
    final shopId = context.read<AuthProvider>().user?.shopId;
    final v = await ask(
        context, l.newService, [l.fieldName, l.fieldMinutes, l.fieldPrice]);
    if (v == null) return;
    final minutes = int.tryParse(latinDigits(v[1])),
        price = parseTndToMillimes(v[2]);
    if (minutes == null || price == null) {
      await run(() async => throw const AppException(ErrorCode.invalidInput));
      return;
    }
    await run(() => cat.addService(
        name: v[0], minutes: minutes, priceMillimes: price, shopId: shopId));
  }

  Future<void> editService(Service service) async {
    final l = context.l10n;
    final cat = context.read<CatalogProvider>();
    final whole = service.priceMillimes ~/ 1000;
    final fraction = (service.priceMillimes % 1000).toString().padLeft(3, '0');
    final priceText = fraction == '000' ? whole.toString() : '$whole.$fraction';
    final v = await ask(
      context,
      l.editService,
      [l.fieldName, l.fieldMinutes, l.fieldPrice],
      initialValues: [service.name, service.minutes.toString(), priceText],
    );
    if (v == null) return;
    final minutes = int.tryParse(latinDigits(v[1]));
    final price = parseTndToMillimes(v[2]);
    if (minutes == null || price == null) {
      await run(() async => throw const AppException(ErrorCode.invalidInput));
      return;
    }
    await run(() => cat.updateService(
          service: service,
          name: v[0],
          minutes: minutes,
          priceMillimes: price,
        ));
  }

  Future<void> editBarber(Barber barber) async {
    final l = context.l10n;
    final cat = context.read<CatalogProvider>();
    final v = await ask(
      context,
      l.editEmployee,
      [l.fieldName, l.fieldSpecialty],
      initialValues: [barber.name, barber.specialty],
    );
    if (v == null) return;
    await run(() => cat.updateBarber(
          barber: barber,
          name: v[0],
          specialty: v[1],
        ));
  }

  Future<void> editBarberDayOff(Barber barber) async {
    final l = context.l10n;
    final dayOff = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        var dayOff = barber.dayOff;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(l.editDayOff),
            content: DropdownButtonFormField<int>(
              initialValue: dayOff,
              decoration: InputDecoration(labelText: l.fieldDayOff),
              items: [
                DropdownMenuItem(value: 0, child: Text(l.noDayOff)),
                for (var weekday = 1; weekday <= 7; weekday++)
                  DropdownMenuItem(
                    value: weekday,
                    child: Text(fmtDate(
                        'EEEE', DateTime(2024, 1, weekday), l.localeName)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setDialogState(() => dayOff = value);
              },
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l.cancel)),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, dayOff),
                child: Text(l.saveChanges),
              ),
            ],
          ),
        );
      },
    );
    if (dayOff == null || !mounted) return;
    await run(() => context.read<CatalogProvider>().updateBarberDayOff(
          barber: barber,
          dayOff: dayOff,
        ));
  }

  Future<void> editShopSchedule() async {
    final l = context.l10n;
    final shopId = context.read<AuthProvider>().user?.shopId;
    Shop? shop;
    await run(() async => shop = await _ownerShop);
    final scheduleShop = shop;
    if (shopId == null || scheduleShop == null || !mounted) return;
    final schedule = await showDialog<_ShopSchedule>(
      context: context,
      builder: (dialogContext) {
        var openMinutes = scheduleShop.openMinutes;
        var closeMinutes = scheduleShop.closeMinutes;
        var dayOff = scheduleShop.dayOff;
        var dayOffPolicy = scheduleShop.dayOffPolicy;
        var invalid = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickTime({required bool opening}) async {
              final current = opening ? openMinutes : closeMinutes;
              final picked = await showTimePicker(
                context: dialogContext,
                initialTime: TimeOfDay(
                    hour: current ~/ 60 > 23 ? 23 : current ~/ 60,
                    minute: current == 1440 ? 59 : current % 60),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(alwaysUse24HourFormat: true),
                  child: child!,
                ),
              );
              if (picked == null) return;
              setDialogState(() {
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
                : hm(DateTime(
                    2000,
                    1,
                    1,
                    minutes ~/ 60,
                    minutes % 60,
                  ));

            return AlertDialog(
              title: Text(l.editShopSchedule),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.fieldOpenTime),
                    trailing: TextButton(
                      onPressed: () => pickTime(opening: true),
                      child: Text(timeText(openMinutes)),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.fieldCloseTime),
                    trailing: TextButton(
                      onPressed: () => pickTime(opening: false),
                      child: Text(timeText(closeMinutes)),
                    ),
                  ),
                  DropdownButtonFormField<DayOffPolicy>(
                    initialValue: dayOffPolicy,
                    decoration: InputDecoration(labelText: l.dayOffPolicy),
                    items: [
                      DropdownMenuItem(
                          value: DayOffPolicy.shopWide,
                          child: Text(l.dayOffAllShop)),
                      DropdownMenuItem(
                          value: DayOffPolicy.perBarber,
                          child: Text(l.dayOffPerBarber)),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setDialogState(() {
                        dayOffPolicy = value;
                        if (value == DayOffPolicy.perBarber) dayOff = 0;
                      });
                    },
                  ),
                  if (dayOffPolicy == DayOffPolicy.shopWide)
                    DropdownButtonFormField<int>(
                      initialValue: dayOff,
                      decoration: InputDecoration(labelText: l.fieldDayOff),
                      items: [
                        DropdownMenuItem(value: 0, child: Text(l.noDayOff)),
                        for (var weekday = 1; weekday <= 7; weekday++)
                          DropdownMenuItem(
                            value: weekday,
                            child: Text(fmtDate('EEEE',
                                DateTime(2024, 1, weekday), l.localeName)),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) setDialogState(() => dayOff = value);
                      },
                    ),
                  if (invalid)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l.invalidSchedule,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                ],
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(l.cancel)),
                TextButton(
                  onPressed: () {
                    if (openMinutes >= closeMinutes) {
                      setDialogState(() => invalid = true);
                      return;
                    }
                    Navigator.pop(
                      dialogContext,
                      _ShopSchedule(
                          openMinutes, closeMinutes, dayOff, dayOffPolicy),
                    );
                  },
                  child: Text(l.saveChanges),
                ),
              ],
            );
          },
        );
      },
    );
    if (schedule == null) return;
    var saved = false;
    await run(() async {
      await context.read<ShopProvider>().updateSchedule(
            shopId: shopId,
            openMinutes: schedule.openMinutes,
            closeMinutes: schedule.closeMinutes,
            dayOff: schedule.dayOff,
            dayOffPolicy: schedule.dayOffPolicy,
          );
      saved = true;
    });
    if (!saved) return;
    if (!mounted) return;
    await context.read<CatalogProvider>().load(shopId: shopId);
    if (!mounted) return;
    setState(() {
      _ownerShop = context.read<ShopProvider>().ownerShop(shopId);
    });
  }

  void inviteEmployee() {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const EmployeeInvitationsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cat = context.watch<CatalogProvider>();
    final activeBarbers = cat.barbers.where((barber) => barber.active).toList();
    final ap = context.watch<AppointmentProvider>();
    final auth = context.watch<AuthProvider>();
    final currentUser = auth.user;
    String money(int v) => formatTnd(v, l.localeName);
    final now = DateTime.now();
    final todayAppointments = ap.forShopDay(now).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final pendingToday =
        todayAppointments.where((a) => a.status == Status.pending).toList();
    final completedToday =
        todayAppointments.where((a) => a.status == Status.completed).toList();
    final revenueToday = completedToday.fold<int>(
        0, (sum, appointment) => sum + appointment.priceMillimes);
    final revenueTrend = List<int>.generate(5, (index) {
      final day = DateTime(now.year, now.month, now.day - 4 + index);
      return ap
          .forShopDay(day)
          .where((appointment) => appointment.status == Status.completed)
          .fold<int>(0, (sum, appointment) => sum + appointment.priceMillimes);
    });
    final revenueYesterday = revenueTrend[revenueTrend.length - 2];
    final revenueChange = revenueYesterday == 0
        ? null
        : '${revenueToday >= revenueYesterday ? '+' : ''}${((revenueToday - revenueYesterday) * 100 / revenueYesterday).round()}% ${l.ownerVsYesterday}';
    final occupiedBarbers = activeBarbers.where((barber) =>
        todayAppointments.any((a) =>
            a.barberId == barber.id &&
            now.isAfter(a.start) &&
            now.isBefore(a.end) &&
            !a.status.releasesSlot));
    final agendaByBarber = <String, List<Appointment>>{};
    final requests = ap.all
        .where((a) =>
            a.status == Status.pending &&
            a.employeeId == currentUser?.id &&
            a.start.isAfter(DateTime.now()))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final dayAppointments = ap.forShopDay(agendaDay).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    for (final appointment in dayAppointments) {
      agendaByBarber
          .putIfAbsent(appointment.barberName, () => [])
          .add(appointment);
    }
    final agendaBarbers = agendaByBarber.keys.toList(growable: false);
    final selectedAgendaBarber =
        agendaBarbers.contains(agendaBarberFilter) ? agendaBarberFilter : null;
    final filteredAgendaAppointments = selectedAgendaBarber == null
        ? dayAppointments
        : dayAppointments
            .where(
                (appointment) => appointment.barberName == selectedAgendaBarber)
            .toList();
    void shiftAgendaDay(int offset) {
      setState(() {
        agendaDay =
            DateTime(agendaDay.year, agendaDay.month, agendaDay.day + offset);
        agendaBarberFilter = null;
      });
    }

    String barberInitials(String name) {
      final parts =
          name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
      if (parts.isEmpty) return '?';
      final words = parts.toList(growable: false);
      return words.length == 1
          ? words.first.substring(0, 1).toUpperCase()
          : '${words.first.substring(0, 1)}${words.last.substring(0, 1)}'
              .toUpperCase();
    }

    String barberScheduleSummary(Barber barber) {
      String time(int value) => value == 1440
          ? '24:00'
          : hm(DateTime(2000, 1, 1, value ~/ 60, value % 60));
      final timeRange =
          '${time(barber.shopOpenMinutes)}–${time(barber.shopCloseMinutes)}';
      final selectedDayOff =
          barber.shopWideDayOff ? barber.shopDayOff : barber.dayOff;
      final dayOff = selectedDayOff == 0
          ? l.noDayOff
          : fmtDate('EEEE', DateTime(2024, 1, selectedDayOff), l.localeName);
      return '$timeRange • $dayOff';
    }

    Widget barberAvailabilityBadge(bool busy, DateTime? nextStart) {
      final text = busy
          ? l.ownerBusy
          : nextStart == null
              ? l.ownerAvailable
              : hm(nextStart);
      return gb.GbStatusBadge(
          status: busy ? gb.GbStatus.pending : gb.GbStatus.confirmed,
          label: text);
    }

    Widget agendaEntry(Appointment a) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 56,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(hm(a.start),
                    style: GoBarberTypography.monoMd().copyWith(
                        color: a.status == Status.pending
                            ? Theme.of(context)
                                .extension<GoBarberColors>()!
                                .onWarning
                            : Theme.of(context).colorScheme.tertiary)),
              ),
            ),
            Expanded(
              child: gb.GbCard(
                surfaceColor: Theme.of(context).colorScheme.surfaceContainerLow,
                borderColor: Theme.of(context).colorScheme.outlineVariant,
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.customerName,
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                            '${a.barberName.split(' ').first} • ${a.displayServiceName}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      gb.GbStatusBadge(
                          status: switch (a.status) {
                            Status.pending => gb.GbStatus.pending,
                            Status.checkedIn => gb.GbStatus.inProgress,
                            Status.cancelled ||
                            Status.rejected =>
                              gb.GbStatus.cancelled,
                            _ => gb.GbStatus.confirmed,
                          },
                          label: statusLabel(l, a.status)),
                      PopupMenuButton<Status>(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 40),
                          icon: const Icon(Icons.more_vert, size: 20),
                          onSelected: (status) =>
                              run(() => ap.setStatus(a, status)),
                          itemBuilder: (_) => [
                                if (a.status == Status.pending)
                                  PopupMenuItem(
                                      value: Status.confirmed,
                                      child: Text(l.acceptBooking)),
                                if (a.status == Status.pending)
                                  PopupMenuItem(
                                      value: Status.rejected,
                                      child: Text(l.rejectBooking)),
                                if (a.status == Status.confirmed)
                                  PopupMenuItem(
                                      value: Status.checkedIn,
                                      child: Text(l.checkIn)),
                                if (a.status == Status.checkedIn ||
                                    a.status == Status.confirmed)
                                  PopupMenuItem(
                                      value: Status.completed,
                                      child: Text(l.complete)),
                                if (a.status == Status.confirmed ||
                                    a.status == Status.checkedIn)
                                  PopupMenuItem(
                                      value: Status.cancelled,
                                      child: Text(l.cancel)),
                              ]),
                    ],
                  ),
                ]),
              ),
            ),
          ],
        );
    final pages = [
      RefreshIndicator(
        onRefresh: () async {
          if (currentUser != null) await ap.load(currentUser);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
          children: [
            FutureBuilder<Shop?>(
              future: _ownerShop,
              builder: (context, snapshot) {
                final shop = snapshot.data;
                return Row(children: [
                  const gb.GbBrandTile(size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(shop?.name ?? l.ownerTitle,
                            style: Theme.of(context).textTheme.titleMedium),
                        if (shop?.city.isNotEmpty == true)
                          Text(shop!.city,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .tertiary)),
                      ])),
                  gb.GbIconButton(
                      icon: Icons.person_add_alt_1,
                      tooltip: l.inviteEmployeeTitle,
                      onPressed: currentUser == null || currentUser.isDemo
                          ? null
                          : inviteEmployee),
                  gb.GbIconButton(
                      icon: Icons.access_time,
                      tooltip: l.editShopSchedule,
                      onPressed: shop == null ? null : editShopSchedule),
                  gb.GbIconButton(
                      icon: Icons.person_outline,
                      tooltip: l.profileTitle,
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ProfileScreen()))),
                  gb.GbIconButton(
                      icon: Icons.logout,
                      tooltip: l.signOut,
                      onPressed: () => confirmSignOut(context)),
                ]);
              },
            ),
            const SizedBox(height: 12),
            gb.GbOwnerRevenueCard(
              label: l.ownerRevenueToday,
              amount: money(revenueToday),
              caption: l.ownerCompletedServices(completedToday.length),
              trendValues: revenueTrend,
              change: revenueChange,
              metrics: [
                gb.GbOwnerMetric(
                    label: l.statBookings,
                    value: '${todayAppointments.length}'),
                gb.GbOwnerMetric(
                    label: l.statBarbers,
                    value: '${occupiedBarbers.length}/${activeBarbers.length}'),
                gb.GbOwnerMetric(
                    label: l.statusPending, value: '${pendingToday.length}'),
              ],
            ),
            const SizedBox(height: 12),
            Text(l.ownerLiveSeats,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SizedBox(
              height: 132,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final barber in activeBarbers)
                    Builder(builder: (context) {
                      final upcomingAppointments = todayAppointments.where(
                          (a) =>
                              a.barberId == barber.id &&
                              a.start.isAfter(now) &&
                              !a.status.releasesSlot);
                      final nextAppointment = upcomingAppointments.isEmpty
                          ? null
                          : upcomingAppointments.first;
                      final isBusy = todayAppointments.any((a) =>
                          a.barberId == barber.id &&
                          now.isAfter(a.start) &&
                          now.isBefore(a.end) &&
                          !a.status.releasesSlot);
                      final scheme = Theme.of(context).colorScheme;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: SizedBox(
                          width: 112,
                          child: gb.GbCard(
                            surfaceColor: scheme.surfaceContainerLow,
                            borderColor: scheme.outlineVariant,
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                gb.GbAvatar(
                                    initials: barberInitials(barber.name),
                                    size: 40,
                                    image: barber.photoUrl == null
                                        ? null
                                        : NetworkImage(barber.photoUrl!)),
                                const SizedBox(height: 4),
                                Text(barber.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.titleSmall),
                                Text(
                                    nextAppointment == null
                                        ? l.ownerFree
                                        : hm(nextAppointment.start),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                            color: isBusy
                                                ? scheme.onSurfaceVariant
                                                : scheme.tertiary)),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
            if (requests.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(l.bookingRequests(requests.length),
                  style: Theme.of(context).textTheme.titleMedium),
              for (final a in requests)
                gb.GbCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${a.customerName} → ${a.barberName}',
                            style: Theme.of(context).textTheme.titleSmall),
                        Text(
                            '${a.displayServiceName} • ${fmtDate('d MMM', a.start, l.localeName)}, ${hm(a.start)}',
                            style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                              child: gb.GbSecondaryButton(
                                  label: l.rejectBooking,
                                  onPressed: () => run(
                                      () => ap.setStatus(a, Status.rejected)))),
                          const SizedBox(width: 8),
                          Expanded(
                              child: gb.GbPillButton(
                                  onPressed: () => run(
                                      () => ap.setStatus(a, Status.confirmed)),
                                  label: l.acceptBooking)),
                        ]),
                      ]),
                ),
            ],
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: Text(l.ownerTodayQueue,
                      style: Theme.of(context).textTheme.titleMedium)),
              gb.GbFilterChips(
                items: [
                  gb.GbFilterChipData(l.ownerFilterAll,
                      count: todayAppointments.length),
                  gb.GbFilterChipData(l.statusPending,
                      count: pendingToday.length),
                ],
                selectedIndex: overviewStatusFilter,
                onSelected: (value) =>
                    setState(() => overviewStatusFilter = value),
              ),
            ]),
            const SizedBox(height: 8),
            if (ap.error != null)
              Text(errorText(l, ap.error!))
            else if (!ap.loaded)
              const LinearProgressIndicator()
            else if (todayAppointments
                .where((a) =>
                    overviewStatusFilter == 0 || a.status == Status.pending)
                .isEmpty)
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                      child: Text(l.noAppointmentsDay,
                          style: Theme.of(context).textTheme.bodySmall)))
            else
              for (final appointment in todayAppointments.where((a) =>
                  overviewStatusFilter == 0 || a.status == Status.pending))
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                      width: 54,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(hm(appointment.start),
                            style: GoBarberTypography.monoSm().copyWith(
                                color: Theme.of(context).colorScheme.tertiary)),
                      )),
                  Expanded(
                    child: gb.GbCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(appointment.customerName,
                                  style:
                                      Theme.of(context).textTheme.titleSmall),
                              Text(
                                  '${appointment.barberName} • ${appointment.displayServiceName} • ${money(appointment.priceMillimes)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant)),
                            ])),
                        if (appointment.status == Status.pending)
                          gb.GbActionPill(
                              label: l.acceptBooking,
                              primary: true,
                              compact: true,
                              onPressed: () => run(() =>
                                  ap.setStatus(appointment, Status.confirmed)))
                        else
                          gb.GbStatusBadge(
                              status: switch (appointment.status) {
                                Status.checkedIn => gb.GbStatus.inProgress,
                                Status.cancelled ||
                                Status.rejected =>
                                  gb.GbStatus.cancelled,
                                _ => gb.GbStatus.confirmed,
                              },
                              label: statusLabel(l, appointment.status)),
                      ]),
                    ),
                  ),
                ]),
          ],
        ),
      ),
      RefreshIndicator(
          onRefresh: () async {
            if (currentUser != null) await ap.load(currentUser);
          },
          child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
              children: [
                gb.GbCard(
                    surfaceColor:
                        Theme.of(context).colorScheme.surfaceContainerLow,
                    borderColor: Theme.of(context).colorScheme.outlineVariant,
                    padding: const EdgeInsets.all(4),
                    child: Row(children: [
                      gb.GbIconButton(
                          icon: chevronBack(context),
                          tooltip: MaterialLocalizations.of(context)
                              .previousPageTooltip,
                          onPressed: () => shiftAgendaDay(-1)),
                      Expanded(
                          child: Text(
                              fmtDate('EEE d MMMM', agendaDay, l.localeName),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium)),
                      gb.GbIconButton(
                        icon: chevronForward(context),
                        tooltip:
                            MaterialLocalizations.of(context).nextPageTooltip,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        iconColor: Theme.of(context).colorScheme.onPrimary,
                        onPressed: () => shiftAgendaDay(1),
                      ),
                    ])),
                Row(children: [
                  Expanded(
                      child: Text(l.agendaSlots,
                          style: Theme.of(context).textTheme.titleLarge)),
                  Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                          color:
                              Theme.of(context).colorScheme.tertiaryContainer,
                          borderRadius: BorderRadius.circular(9999)),
                      child: Text(l.agendaCount(dayAppointments.length),
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onTertiaryContainer)))
                ]),
                const SizedBox(height: 4),
                gb.GbFilterChips(
                    items: [
                      gb.GbFilterChipData(l.ownerFilterAll,
                          count: dayAppointments.length),
                      for (final barber in agendaBarbers)
                        gb.GbFilterChipData(barber.split(' ').first)
                    ],
                    selectedIndex: selectedAgendaBarber == null
                        ? 0
                        : agendaBarbers.indexOf(selectedAgendaBarber) + 1,
                    onSelected: (index) => setState(() => agendaBarberFilter =
                        index == 0
                            ? null
                            : agendaBarbers.elementAt(index - 1))),
                const SizedBox(height: 8),
                if (ap.error != null)
                  gb.GbCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(errorText(l, ap.error!)),
                        TextButton(
                            onPressed: currentUser == null
                                ? null
                                : () => run(() => ap.load(currentUser)),
                            child: Text(l.retry)),
                      ]))
                else if (!ap.loaded)
                  const LinearProgressIndicator()
                else if (filteredAgendaAppointments.isEmpty)
                  Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                          child: Text(l.noAppointmentsDay, style: muted)))
                else
                  for (final appointment in filteredAgendaAppointments)
                    agendaEntry(appointment),
              ])),
      ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          Row(children: [
            const gb.GbBrandTile(size: 40),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(l.ownerTeamTitle,
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(l.ownerActiveBarbers(activeBarbers.length),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ])),
            gb.GbActionPill(
                label: l.ownerInviteShort,
                icon: Icons.person_add_alt_1,
                primary: true,
                compact: true,
                onPressed: currentUser == null || currentUser.isDemo
                    ? null
                    : inviteEmployee),
          ]),
          const SizedBox(height: 16),
          if (cat.error != null)
            gb.GbCard(child: Text(errorText(l, cat.error!)))
          else if (!cat.loaded)
            const LinearProgressIndicator()
          else if (activeBarbers.isEmpty)
            gb.GbCard(child: Text(l.noBarber))
          else
            LayoutBuilder(builder: (context, constraints) {
              final halfWidth = (constraints.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var index = 0; index < activeBarbers.length; index++)
                    Builder(builder: (context) {
                      final barber = activeBarbers[index];
                      final appointments = ap
                          .forShopDay(now)
                          .where((appointment) =>
                              appointment.barberId == barber.id)
                          .toList();
                      final busy = appointments.any((appointment) =>
                          now.isAfter(appointment.start) &&
                          now.isBefore(appointment.end) &&
                          !appointment.status.releasesSlot);
                      final nextAppointment = appointments
                          .where((appointment) =>
                              appointment.start.isAfter(now) &&
                              !appointment.status.releasesSlot)
                          .firstOrNull;
                      final isFullWidth = activeBarbers.length.isOdd &&
                          index == activeBarbers.length - 1;
                      final scheme = Theme.of(context).colorScheme;
                      Widget personPhoto(double size) => gb.GbAvatar(
                            initials: barberInitials(barber.name),
                            size: size,
                            image: barber.photoUrl == null
                                ? null
                                : NetworkImage(barber.photoUrl!),
                          );
                      return SizedBox(
                        width: isFullWidth ? constraints.maxWidth : halfWidth,
                        child: gb.GbCard(
                          surfaceColor: scheme.surfaceContainerLow,
                          borderColor: scheme.outlineVariant,
                          padding: const EdgeInsets.all(12),
                          child: isFullWidth
                              ? Row(children: [
                                  personPhoto(44),
                                  const SizedBox(width: 10),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        Text(barber.name,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall),
                                        Text(
                                            '${barber.specialty} • ${l.ownerReservationsCount(appointments.length)}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                    color: scheme
                                                        .onSurfaceVariant)),
                                        Text(barberScheduleSummary(barber),
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                    color: scheme
                                                        .onSurfaceVariant)),
                                      ])),
                                  barberAvailabilityBadge(
                                      busy, nextAppointment?.start),
                                  PopupMenuButton<String>(
                                      icon: const Icon(Icons.more_vert),
                                      onSelected: (action) {
                                        if (action == 'edit') {
                                          editBarber(barber);
                                        }
                                        if (action == 'dayOff') {
                                          editBarberDayOff(barber);
                                        }
                                        if (action == 'delete') {
                                          run(() async {
                                            await cat.removeBarber(barber);
                                            if (currentUser != null) {
                                              await ap.load(currentUser);
                                            }
                                          });
                                        }
                                      },
                                      itemBuilder: (_) => [
                                            PopupMenuItem(
                                                value: 'edit',
                                                child: Text(l.editEmployee)),
                                            if (!barber.shopWideDayOff)
                                              PopupMenuItem(
                                                  value: 'dayOff',
                                                  child: Text(l.editDayOff)),
                                            PopupMenuItem(
                                                value: 'delete',
                                                child: Text(l.cancel))
                                          ]),
                                ])
                              : Column(children: [
                                  personPhoto(48),
                                  const SizedBox(height: 8),
                                  Text(barber.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall),
                                  if (barber.reviews > 0)
                                    Text(
                                        '${barber.specialty} • ${barber.rating.toStringAsFixed(1)} ★',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall),
                                  Text(barberScheduleSummary(barber),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                  Text(l.ownerReservationsCount(
                                      appointments.length)),
                                  barberAvailabilityBadge(
                                      busy, nextAppointment?.start),
                                  PopupMenuButton<String>(
                                      icon: const Icon(Icons.more_vert),
                                      onSelected: (action) {
                                        if (action == 'edit') {
                                          editBarber(barber);
                                        }
                                        if (action == 'dayOff') {
                                          editBarberDayOff(barber);
                                        }
                                        if (action == 'delete') {
                                          run(() async {
                                            await cat.removeBarber(barber);
                                            if (currentUser != null) {
                                              await ap.load(currentUser);
                                            }
                                          });
                                        }
                                      },
                                      itemBuilder: (_) => [
                                            PopupMenuItem(
                                                value: 'edit',
                                                child: Text(l.editEmployee)),
                                            if (!barber.shopWideDayOff)
                                              PopupMenuItem(
                                                  value: 'dayOff',
                                                  child: Text(l.editDayOff)),
                                            PopupMenuItem(
                                                value: 'delete',
                                                child: Text(l.cancel))
                                          ]),
                                ]),
                        ),
                      );
                    }),
                ],
              );
            }),
        ],
      ),
      ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          Row(children: [
            const gb.GbBrandTile(size: 40),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(l.navTariffs,
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(l.ownerServiceCount(cat.services.length),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ])),
            gb.GbActionPill(
                label: l.ownerAddServiceShort,
                icon: Icons.add,
                primary: true,
                compact: true,
                onPressed: addService),
          ]),
          const SizedBox(height: 16),
          if (cat.error != null)
            gb.GbCard(child: Text(errorText(l, cat.error!)))
          else if (!cat.loaded)
            const LinearProgressIndicator()
          else if (cat.services.isEmpty)
            gb.GbCard(child: Text(l.noActiveServices))
          else
            gb.GbCard(
              surfaceColor: Theme.of(context).colorScheme.surfaceContainerLow,
              borderColor: Theme.of(context).colorScheme.outlineVariant,
              padding: EdgeInsets.zero,
              child: Column(children: [
                for (var index = 0; index < cat.services.length; index++) ...[
                  if (index > 0)
                    Divider(
                        height: 1,
                        color: Theme.of(context).colorScheme.outlineVariant),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerLowest,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outlineVariant)),
                          child: Icon(Icons.content_cut,
                              size: 18,
                              color: Theme.of(context).colorScheme.tertiary)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(cat.services[index].name,
                                style: Theme.of(context).textTheme.titleSmall),
                            const SizedBox(height: 2),
                            Text(l.minutesShort(cat.services[index].minutes),
                                style: GoBarberTypography.monoSm().copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant)),
                          ])),
                      Text(money(cat.services[index].priceMillimes),
                          style: GoBarberTypography.monoMd().copyWith(
                              color: Theme.of(context).colorScheme.tertiary)),
                      PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert),
                          onSelected: (action) {
                            if (action == 'edit') {
                              editService(cat.services[index]);
                            }
                            if (action == 'delete') {
                              run(() => cat.removeService(cat.services[index]));
                            }
                          },
                          itemBuilder: (_) => [
                                PopupMenuItem(
                                    value: 'edit', child: Text(l.editService)),
                                PopupMenuItem(
                                    value: 'delete', child: Text(l.cancel))
                              ]),
                    ]),
                  ),
                ],
              ]),
            ),
        ],
      ),
    ];
    return gb.GbScaffold(
      appBar: i == 0 || i >= 2
          ? null
          : gb.GbAppBar(
              title: auth.user?.role != Role.owner
                  ? 'GoBarber'
                  : switch (i) {
                      1 => l.navAgenda,
                      2 => l.navBarbers,
                      3 => l.navTariffs,
                      _ => l.ownerTitle,
                    },
              variant: gb.GbAppBarVariant.owner,
              actions: [
                if (auth.user != null && !auth.user!.isDemo)
                  IconButton(
                      tooltip: l.inviteEmployeeTitle,
                      icon: const Icon(Icons.person_add),
                      onPressed: inviteEmployee),
                IconButton(
                    tooltip: l.profileTitle,
                    icon: const Icon(Icons.person_outline),
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ProfileScreen()))),
                const LanguageMenu(),
                IconButton(
                    tooltip: l.signOut,
                    icon: const Icon(Icons.logout),
                    onPressed: () => confirmSignOut(context)),
              ],
            ),
      floatingActionButton: null,
      bottomNavigationBar: gb.GbFloatingNav(
        owner: true,
        selectedIndex: i,
        items: [
          gb.GbNavItem(
              id: 'overview',
              icon: Icons.grid_view_outlined,
              selectedIcon: Icons.grid_view,
              label: l.navOverview,
              onTap: () => setState(() => i = 0)),
          gb.GbNavItem(
              id: 'agenda',
              icon: Icons.calendar_today_outlined,
              selectedIcon: Icons.calendar_today,
              label: l.navAgenda,
              onTap: () => setState(() => i = 1)),
          gb.GbNavItem(
              id: 'barbers',
              icon: Icons.content_cut,
              label: l.ownerTeamTitle,
              onTap: () => setState(() => i = 2)),
          gb.GbNavItem(
              id: 'services',
              icon: Icons.list_alt,
              selectedIcon: Icons.list_alt,
              label: l.navTariffs,
              onTap: () => setState(() => i = 3)),
        ],
      ),
      child: pages[i],
    );
  }
}
