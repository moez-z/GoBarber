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
import 'package:gobarber/features/owner/shop_location_screen.dart';
import 'package:gobarber/features/profile/profile_screen.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/catalog_provider.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/invitation_provider.dart';

/// Returns the entered values (trimmed) when the user taps "Add", otherwise null.
Future<List<String>?> ask(BuildContext c, String title, List<String> labels) {
  final ctl = labels.map((_) => TextEditingController()).toList();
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
            child: Text(l.add)),
      ],
    ),
  );
}

Widget _ownerCountBadge(BuildContext context, int count) {
  final colors = Theme.of(context).extension<GoBarberColors>()!;
  return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: colors.lime, borderRadius: BorderRadius.circular(9999)),
      child:
          Text('$count actifs', style: Theme.of(context).textTheme.labelSmall));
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

  @override
  void initState() {
    super.initState();
    final shopId = context.read<AuthProvider>().user?.shopId;
    if (shopId == null) return;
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

  void inviteEmployee() {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const EmployeeInvitationsScreen()));
  }

  void editShopLocation() {
    final shopId = context.read<AuthProvider>().user?.shopId;
    if (shopId == null) return;
    Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => ShopLocationScreen(shopId: shopId)));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cat = context.watch<CatalogProvider>();
    final ap = context.watch<AppointmentProvider>();
    final auth = context.watch<AuthProvider>();
    final invitations = context.watch<InvitationProvider>();
    final pendingInvitations = invitations.shopInvitations
        .where((invitation) =>
            invitation.shopId == auth.user?.shopId &&
            invitation.isUsable(DateTime.now()))
        .toList();
    final currentUser = auth.user;
    String money(int v) => formatTnd(v, l.localeName);
    final live = ap.all.where((a) => !a.status.releasesSlot);
    final agendaByBarber = <String, List<Appointment>>{};
    final requests = ap.all
        .where((a) =>
            a.status == Status.pending &&
            a.employeeId == currentUser?.id &&
            a.start.isAfter(DateTime.now()))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final revenue = ap.all
        .where((a) => a.status == Status.completed)
        .fold<int>(0, (a, x) => a + x.priceMillimes);
    final orderedRecent = ap.all.toList()
      ..sort((a, b) => b.start.compareTo(a.start));
    final filteredRecent = orderedRecent
        .where((a) => switch (overviewStatusFilter) {
              1 => a.status == Status.pending,
              2 => a.status == Status.checkedIn,
              3 => a.status == Status.completed,
              _ => true,
            })
        .take(20);
    final dayAppointments = ap.forShopDay(agendaDay);
    for (final appointment in dayAppointments) {
      agendaByBarber
          .putIfAbsent(appointment.barberName, () => [])
          .add(appointment);
    }
    final agendaGroups = agendaBarberFilter == null
        ? agendaByBarber.entries.toList()
        : agendaByBarber.entries
            .where((e) => e.key == agendaBarberFilter)
            .toList();
    Widget agendaEntry(Appointment a) => gb.GbCard(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                width: 54,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(hm(a.start),
                          style: GoBarberTypography.monoMd().copyWith(
                              color: Theme.of(context).colorScheme.onSurface)),
                      Text(l.minutesShort(a.minutes),
                          style: GoBarberTypography.monoSm().copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant)),
                    ])),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Row(children: [
                    Expanded(
                        child: Text(a.customerName,
                            style: Theme.of(context).textTheme.titleSmall)),
                    PopupMenuButton<Status>(
                        icon: const Icon(Icons.more_vert),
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
                                    child: Text(l.cancel))
                            ])
                  ]),
                  Text('${a.displayServiceName} • ${money(a.priceMillimes)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  Row(children: [
                    gb.GbStatusBadge(
                        status: switch (a.status) {
                          Status.pending => gb.GbStatus.pending,
                          Status.checkedIn => gb.GbStatus.inProgress,
                          Status.cancelled ||
                          Status.rejected =>
                            gb.GbStatus.cancelled,
                          _ => gb.GbStatus.confirmed
                        },
                        label: statusLabel(l, a.status)),
                    const Spacer(),
                    Text('${hm(a.start)} – ${hm(a.end)}',
                        style: GoBarberTypography.monoSm())
                  ]),
                ])),
          ]),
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
                gb.GbHeroRevenueCard(
                  label: l.statRevenue,
                  amount: money(revenue),
                  caption:
                      '${ap.all.where((a) => a.status == Status.completed).length} prestations encaissées',
                  change:
                      '', // TODO(redesign): no comparable period exists in current data.
                ),
                Row(children: [
                  Expanded(
                      child: gb.GbKpiCard(
                          label: l.statBookings, value: '${live.length}')),
                  const SizedBox(width: 8),
                  Expanded(
                      child: gb.GbKpiCard(
                          label: l.statBarbers,
                          value: '${cat.barbers.length}')),
                  const SizedBox(width: 8),
                  Expanded(
                      child: gb.GbKpiCard(
                          label: l.statCustomers,
                          value:
                              '${ap.all.map((a) => a.customerId).toSet().length}')),
                ]),
                gb.GbCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Icon(Icons.location_on_outlined,
                        color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(l.shopLocationTitle,
                              style: Theme.of(context).textTheme.titleSmall),
                          Text(l.shopLocationPrompt,
                              style: Theme.of(context).textTheme.bodySmall),
                        ])),
                    TextButton(
                        onPressed: currentUser == null || currentUser.isDemo
                            ? null
                            : editShopLocation,
                        child: Text(l.editShopLocation)),
                  ]),
                ),
                if (requests.isNotEmpty) ...[
                  Text(l.bookingRequests(requests.length),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  for (final a in requests)
                    box(
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${a.customerName} → ${a.barberName}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              Text(
                                  '${a.displayServiceName} • ${fmtDate('d MMM', a.start, l.localeName)}, ${hm(a.start)}',
                                  style: muted),
                              const SizedBox(height: 10),
                              Row(children: [
                                Expanded(
                                    child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                            foregroundColor: C.err,
                                            side:
                                                const BorderSide(color: C.err)),
                                        onPressed: () => run(() =>
                                            ap.setStatus(a, Status.rejected)),
                                        child: Text(l.rejectBooking))),
                                const SizedBox(width: 8),
                                Expanded(
                                    child: ElevatedButton(
                                        onPressed: () => run(() =>
                                            ap.setStatus(a, Status.confirmed)),
                                        child: Text(l.acceptBooking))),
                              ]),
                            ]),
                        p: const EdgeInsets.all(12),
                        border: C.amber),
                  const SizedBox(height: 8),
                ],
                Row(children: [
                  Expanded(
                      child: Text(l.latestAppointments,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w700))),
                  TextButton(
                      onPressed: () => setState(() => i = 1),
                      child: Text(l.timeline))
                ]),
                const SizedBox(height: 8),
                gb.GbFilterChips(
                    items: [
                      gb.GbFilterChipData('Tous', count: orderedRecent.length),
                      gb.GbFilterChipData(l.statusPending),
                      gb.GbFilterChipData(l.statusCheckedIn),
                      gb.GbFilterChipData(l.statusCompleted),
                    ],
                    selectedIndex: overviewStatusFilter,
                    onSelected: (v) =>
                        setState(() => overviewStatusFilter = v)),
                const SizedBox(height: 8),
                for (final a in filteredRecent)
                  gb.GbCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text('${a.customerName} → ${a.barberName}',
                                  style:
                                      Theme.of(context).textTheme.titleSmall),
                              Text(
                                  '${a.displayServiceName} • ${fmtDate('d MMM', a.start, l.localeName)}, ${hm(a.start)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant)),
                              if (a.status == Status.pending) ...[
                                const SizedBox(height: 4),
                                Text(money(a.priceMillimes),
                                    style: GoBarberTypography.monoSm()),
                              ]
                            ])),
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
                                    _ => gb.GbStatus.confirmed
                                  },
                                  label: statusLabel(l, a.status)),
                              if (a.status == Status.pending)
                                gb.GbPillButton(
                                    label: l.acceptBooking,
                                    onPressed: () => run(() =>
                                        ap.setStatus(a, Status.confirmed))),
                            ])
                      ])),
              ])),
      RefreshIndicator(
          onRefresh: () async {
            if (currentUser != null) await ap.load(currentUser);
          },
          child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
              children: [
                gb.GbCard(
                    child: Row(children: [
                  gb.GbIconButton(
                      icon: chevronBack(context),
                      tooltip: l.timeline,
                      onPressed: () => setState(() => agendaDay = DateTime(
                          agendaDay.year, agendaDay.month, agendaDay.day - 1))),
                  Expanded(
                      child: Text(
                          fmtDate('EEEE d MMMM', agendaDay, l.localeName),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium)),
                  gb.GbIconButton(
                    icon: chevronForward(context),
                    tooltip: l.timeline,
                    onPressed: () => setState(() => agendaDay = DateTime(
                        agendaDay.year, agendaDay.month, agendaDay.day + 1)),
                  ),
                ])),
                Row(children: [
                  Expanded(
                      child: Text(l.timeline,
                          style: Theme.of(context).textTheme.titleLarge)),
                  Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                          color: Theme.of(context)
                              .extension<GoBarberColors>()!
                              .lime,
                          borderRadius: BorderRadius.circular(9999)),
                      child: Text('${dayAppointments.length} RDV',
                          style: Theme.of(context).textTheme.labelSmall))
                ]),
                const SizedBox(height: 8),
                gb.GbFilterChips(
                    items: [
                      gb.GbFilterChipData('Tous',
                          count: dayAppointments.length),
                      for (final barber in agendaByBarber.keys)
                        gb.GbFilterChipData(barber.split(' ').first)
                    ],
                    selectedIndex: agendaBarberFilter == null
                        ? 0
                        : agendaByBarber.keys
                                .toList()
                                .indexOf(agendaBarberFilter!) +
                            1,
                    onSelected: (index) => setState(() => agendaBarberFilter =
                        index == 0
                            ? null
                            : agendaByBarber.keys.elementAt(index - 1))),
                const SizedBox(height: 8),
                if (ap.error != null)
                  box(Column(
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
                else if (agendaGroups.isEmpty)
                  Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                          child: Text(l.noAppointmentsDay, style: muted)))
                else
                  for (final group in agendaGroups) ...[
                    Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          Expanded(
                              child: Text(group.key,
                                  style:
                                      Theme.of(context).textTheme.titleMedium)),
                          Text('${group.value.length} rendez-vous',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant))
                        ])),
                    for (final appointment in group.value)
                      agendaEntry(appointment),
                  ],
              ])),
      ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 112), children: [
        Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(l.navBarbers,
                    style: Theme.of(context).textTheme.titleLarge),
                Text('${cat.barbers.length} ${l.statBarbers.toLowerCase()}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant))
              ])),
          _ownerCountBadge(context, cat.barbers.length)
        ]),
        const SizedBox(height: 12),
        gb.GbSectionLabel(l.pendingInvitationsTitle, uppercase: false),
        const SizedBox(height: 8),
        if (invitations.loading)
          const LinearProgressIndicator()
        else if (invitations.error != null)
          Text(errorText(l, invitations.error!))
        else if (pendingInvitations.isEmpty)
          Text(l.myInvitationsEmpty,
              style: Theme.of(context).textTheme.bodySmall),
        for (final invitation in pendingInvitations)
          gb.GbCard(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(invitation.email,
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(
                      fmtDate('d MMM yyyy', invitation.createdAt, l.localeName),
                      style: Theme.of(context).textTheme.bodySmall),
                  Text(l.invStatusPending,
                      style: Theme.of(context).textTheme.labelSmall),
                ],
              )),
              TextButton(
                onPressed: invitations.busy
                    ? null
                    : () async {
                        final ok = await invitations.revoke(
                            shopId: invitation.shopId,
                            invitationId: invitation.id);
                        if (!ok && mounted && invitations.error != null) {
                          AppNotifier.error(errorText(l, invitations.error!));
                        }
                      },
                child: Text(l.cancel),
              ),
            ]),
          ),
        const SizedBox(height: 16),
        for (final b in cat.barbers)
          Builder(builder: (context) {
            final today = ap
                .forShopDay(DateTime.now())
                .where((a) => a.barberId == b.id)
                .toList();
            final now = DateTime.now();
            final busy = today.any((a) =>
                now.isAfter(a.start) &&
                now.isBefore(a.end) &&
                !a.status.releasesSlot);
            final scheme = Theme.of(context).colorScheme;
            return gb.GbCard(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Stack(clipBehavior: Clip.none, children: [
                    avatar(b.name),
                    if (today.any(
                        (a) => now.isAfter(a.start) && now.isBefore(a.end)))
                      Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                  color: busy
                                      ? Theme.of(context)
                                          .extension<GoBarberColors>()!
                                          .warning
                                      : Theme.of(context)
                                          .extension<GoBarberColors>()!
                                          .success,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: scheme.surfaceContainerLowest,
                                      width: 1))))
                  ]),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(b.name,
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(
                            '${l.roleEmployee} • ${today.length} ${l.statBookings.toLowerCase()}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant)),
                        if (b.userId.isEmpty)
                          Text(l.unlinkedAccountLabel,
                              style: Theme.of(context).textTheme.bodySmall)
                      ])),
                  PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (action) {
                        if (action == 'delete')
                          run(() async {
                            await cat.removeBarber(b);
                            if (currentUser != null) await ap.load(currentUser);
                          });
                      },
                      itemBuilder: (_) => [
                            PopupMenuItem(
                                value: 'delete', child: Text(l.cancel))
                          ]),
                ]));
          }),
      ]),
      ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 112), children: [
        Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(l.navServices,
                    style: Theme.of(context).textTheme.titleLarge),
                Text('${cat.services.length} ${l.navServices.toLowerCase()}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant))
              ])),
          _ownerCountBadge(context, cat.services.length)
        ]),
        const SizedBox(height: 12),
        for (final v in cat.services)
          gb.GbCard(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(v.name,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Row(children: [
                        Icon(Icons.schedule,
                            size: 15,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(l.minutesShort(v.minutes),
                            style: GoBarberTypography.monoSm().copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant))
                      ])
                    ])),
                Text(money(v.priceMillimes),
                    style: GoBarberTypography.monoMd().copyWith(
                        color: Theme.of(context).colorScheme.onSurface)),
                PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (action) {
                      if (action == 'delete') run(() => cat.removeService(v));
                    },
                    itemBuilder: (_) => [
                          PopupMenuItem(value: 'delete', child: Text(l.cancel))
                        ]),
              ])),
      ]),
    ];
    return gb.GbScaffold(
      appBar: gb.GbAppBar(
        title: auth.user?.role == Role.owner ? l.ownerTitle : 'GoBarber',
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
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()))),
          const LanguageMenu(),
          IconButton(
              tooltip: l.signOut,
              icon: const Icon(Icons.logout),
              onPressed: () => confirmSignOut(context)),
        ],
      ),
      floatingActionButton: i < 2
          ? null
          : FloatingActionButton.extended(
              onPressed: i == 2
                  ? (auth.user == null || auth.user!.isDemo
                      ? null
                      : inviteEmployee)
                  : addService,
              icon: const Icon(Icons.add),
              label: Text(i == 2 ? l.inviteEmployeeTitle : l.newService),
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              shape: const StadiumBorder(),
            ),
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
              label: l.navBarbers,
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
