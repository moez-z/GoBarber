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

/// Shop owner (the former "admin" screens). Single-shop for now; multi-shop arrives in Phase 4.
class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});
  @override
  State<OwnerShell> createState() => _OwnerState();
}

class _OwnerState extends State<OwnerShell> {
  int i = 0;
  DateTime agendaDay = DateTime.now();
  StreamSubscription<List<EmployeeInvitation>>? _acceptedBarbers;
  Future<void> _sync = Future.value();

  @override
  void initState() {
    super.initState();
    final shopId = context.read<AuthProvider>().user?.shopId;
    if (shopId == null) return;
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

  Future<void> add() async {
    final l = context.l10n;
    final cat = context.read<CatalogProvider>();
    final shopId = context.read<AuthProvider>().user?.shopId;
    if (i == 2) {
      final v = await ask(context, l.newBarber,
          [l.fieldName, l.email, l.fieldSpecialty, l.fieldShop]);
      if (v == null) return;
      await run(() => cat.addBarber(
          name: v[0],
          email: v[1],
          specialty: v[2],
          shop: v[3],
          shopId: shopId));
    } else {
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
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cat = context.watch<CatalogProvider>();
    final ap = context.watch<AppointmentProvider>();
    final auth = context.watch<AuthProvider>();
    final currentUser = auth.user;
    String money(int v) => formatTnd(v, l.localeName);
    final live = ap.all.where((a) => !a.status.releasesSlot);
    final agendaByBarber = <String, List<Appointment>>{};
    for (final appointment in ap.forShopDay(agendaDay)) {
      agendaByBarber
          .putIfAbsent(appointment.barberName, () => [])
          .add(appointment);
    }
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
    final recent =
        (ap.all.toList()..sort((a, b) => b.start.compareTo(a.start))).take(20);
    Widget agendaEntry(Appointment a) => box(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              SizedBox(
                  width: 58,
                  child: Text(hm(a.start),
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, color: C.amberHi))),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(a.customerName,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('${a.displayServiceName} • ${money(a.priceMillimes)}',
                        style: muted),
                    Text('${hm(a.start)} — ${hm(a.end)}', style: muted),
                  ])),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              pill(statusLabel(l, a.status), statusColor(a.status)),
              const Spacer(),
              if (a.status == Status.pending &&
                  a.employeeId == currentUser?.id) ...[
                OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: C.err,
                        side: const BorderSide(color: C.err)),
                    onPressed: () =>
                        run(() => ap.setStatus(a, Status.rejected)),
                    child: Text(l.rejectBooking)),
                const SizedBox(width: 8),
                ElevatedButton(
                    onPressed: () =>
                        run(() => ap.setStatus(a, Status.confirmed)),
                    child: Text(l.acceptBooking)),
              ] else if (a.status == Status.confirmed ||
                  a.status == Status.checkedIn)
                PopupMenuButton<Status>(
                  onSelected: (status) => run(() => ap.setStatus(a, status)),
                  itemBuilder: (_) => [
                    if (a.status == Status.confirmed)
                      PopupMenuItem(
                          value: Status.checkedIn, child: Text(l.checkIn)),
                    PopupMenuItem(
                        value: Status.completed, child: Text(l.complete)),
                    PopupMenuItem(
                        value: Status.cancelled, child: Text(l.cancel)),
                  ],
                ),
            ]),
          ]),
          p: const EdgeInsets.all(12),
        );
    final pages = [
      RefreshIndicator(
          onRefresh: () async {
            if (currentUser != null) await ap.load(currentUser);
          },
          child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                box(
                    Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(l.statRevenue, style: muted),
                            const SizedBox(height: 6),
                            Text(money(revenue),
                                style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -.5)),
                            const SizedBox(height: 3),
                            Text(l.latestAppointments, style: muted),
                          ])),
                      Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                              color: Color(0xFFC6F24E), shape: BoxShape.circle),
                          child: const Icon(Icons.trending_up, color: C.text)),
                    ]),
                    p: const EdgeInsets.all(18)),
                Row(children: [
                  stat(l.statBookings, '${live.length}'),
                  const SizedBox(width: 8),
                  stat(l.statBarbers, '${cat.barbers.length}'),
                  const SizedBox(width: 8),
                  stat(l.statCustomers,
                      '${ap.all.map((a) => a.customerId).toSet().length}'),
                ]),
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
                for (final a in recent)
                  box(
                      Row(children: [
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text('${a.customerName} → ${a.barberName}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              Text(
                                  '${a.displayServiceName} • ${fmtDate('d MMM', a.start, l.localeName)}, ${hm(a.start)}',
                                  style: muted),
                            ])),
                        pill(statusLabel(l, a.status), statusColor(a.status)),
                      ]),
                      p: const EdgeInsets.all(12)),
              ])),
      RefreshIndicator(
          onRefresh: () async {
            if (currentUser != null) await ap.load(currentUser);
          },
          child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                box(Row(children: [
                  IconButton(
                      icon: Icon(chevronBack(context)),
                      onPressed: () => setState(() {
                            agendaDay = DateTime(agendaDay.year,
                                agendaDay.month, agendaDay.day - 1);
                          })),
                  Expanded(
                      child: Text(
                          fmtDate('EEEE d MMMM', agendaDay, l.localeName),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700))),
                  IconButton(
                      icon: Icon(chevronForward(context)),
                      onPressed: () => setState(() {
                            agendaDay = DateTime(agendaDay.year,
                                agendaDay.month, agendaDay.day + 1);
                          })),
                ])),
                Text(l.timeline,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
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
                else if (agendaByBarber.isEmpty)
                  Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                          child: Text(l.noAppointmentsDay, style: muted)))
                else
                  for (final group in agendaByBarber.entries) ...[
                    Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(group.key,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700))),
                    for (final appointment in group.value)
                      agendaEntry(appointment),
                  ],
              ])),
      ListView(padding: const EdgeInsets.all(16), children: [
        for (final b in cat.barbers)
          box(Row(children: [
            avatar(b.name),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(b.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${b.specialty} • ${b.shop}', style: muted),
                ])),
            IconButton(
                icon: const Icon(Icons.delete_outline, color: C.err),
                onPressed: () => run(() async {
                      await cat.removeBarber(b);
                      if (currentUser != null) await ap.load(currentUser);
                    })),
          ])),
      ]),
      ListView(padding: const EdgeInsets.all(16), children: [
        for (final v in cat.services)
          box(Row(children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(v.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(l.minutesShort(v.minutes), style: muted),
                ])),
            Text(money(v.priceMillimes),
                style: const TextStyle(
                    color: C.amberHi, fontWeight: FontWeight.w700)),
            IconButton(
                icon: const Icon(Icons.delete_outline, color: C.err),
                onPressed: () => run(() => cat.removeService(v))),
          ])),
      ]),
    ];
    final initials =
        (auth.user?.name.trim().split(RegExp(r'\s+')) ?? const <String>[])
            .where((part) => part.isNotEmpty)
            .take(2)
            .map((part) => part.substring(0, 1).toUpperCase())
            .join();
    return gb.GbScaffold(
      appBar: gb.GbAppBar(
        title: auth.user?.role == Role.owner ? l.ownerTitle : 'GoBarber',
        variant: gb.GbAppBarVariant.owner,
        actions: [
          if (auth.user != null && !auth.user!.isDemo)
            IconButton(
                tooltip: l.inviteEmployeeTitle,
                icon: const Icon(Icons.person_add),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const EmployeeInvitationsScreen()))),
          const LanguageMenu(),
          IconButton(
              tooltip: l.signOut,
              icon: const Icon(Icons.logout),
              onPressed: () => confirmSignOut(context)),
        ],
      ),
      child: pages[i],
      floatingActionButton: i < 2
          ? null
          : FloatingActionButton(
              backgroundColor: C.amber,
              foregroundColor: Colors.white,
              onPressed: add,
              child: const Icon(Icons.add)),
      bottomNavigationBar: gb.GbFloatingNav(
        owner: true,
        selectedIndex: i,
        profileInitials: initials.isEmpty ? '?' : initials,
        onProfileTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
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
              label: l.timeline,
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
              label: l.navServices,
              onTap: () => setState(() => i = 3)),
        ],
      ),
    );
  }
}
