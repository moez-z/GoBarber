import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/format/date_format.dart';
import 'package:gobarber/core/format/money.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/core/widgets/ui.dart'
    show LanguageMenu, chevronBack, chevronForward, confirmSignOut;
import 'package:gobarber/features/employee/accepted_invitation_card.dart';
import 'package:gobarber/features/portfolio/portfolio_view.dart';
import 'package:gobarber/features/profile/profile_screen.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/invitation_provider.dart';

/// Employee / barber: their own schedule and profile.
class EmployeeShell extends StatefulWidget {
  const EmployeeShell({super.key});

  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  DateTime day = DateTime.now();
  int _tab = 0;

  Future<void> run(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    try {
      await action();
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(l, e.code))));
    } catch (_) {
      messenger.showSnackBar(
          SnackBar(content: Text(errorText(l, ErrorCode.unknown))));
    }
  }

  Future<bool> confirmDecline() async {
    final l = context.l10n;
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l.declineAppointmentConfirmation),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(l.cancel)),
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(l.rejectBooking)),
            ],
          ),
        ) ??
        false;
  }

  Future<void> decline(Appointment item) async {
    if (!await confirmDecline() || !mounted) return;
    await run(() =>
        context.read<AppointmentProvider>().setStatus(item, Status.rejected));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (mounted && user != null && user.shopId != null) {
        context.read<InvitationProvider>().loadAcceptedForEmployee(
              uid: user.id,
              shopId: user.shopId!,
            );
      }
    });
  }

  void shift(int amount) =>
      setState(() => day = DateTime(day.year, day.month, day.day + amount));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final me = context.watch<AuthProvider>().user!;
    final invitations = context.watch<InvitationProvider>();
    final isBarber = me.employeeType == 'barber';
    return GbScaffold(
      bottomNavigationBar: GbFloatingNav(
        selectedIndex: _tab,
        showAllLabels: true,
        items: [
          GbNavItem(
              id: 'planning',
              icon: Icons.calendar_today_outlined,
              selectedIcon: Icons.calendar_today,
              label: l.navPlanning,
              onTap: () => setState(() => _tab = 0)),
          if (isBarber)
            GbNavItem(
                id: 'photos',
                icon: Icons.photo_library_outlined,
                selectedIcon: Icons.photo_library,
                label: l.navPhotos,
                onTap: () => setState(() => _tab = 1)),
          GbNavItem(
              id: 'profile',
              icon: Icons.person_outline,
              selectedIcon: Icons.person,
              label: l.navProfile,
              onTap: () => setState(() => _tab = isBarber ? 2 : 1)),
        ],
      ),
      child: _tab == 0
          ? _planning(context, me, invitations)
          : _tab == 1 && isBarber
              ? ListView(
                  padding: EdgeInsets.fromLTRB(
                      20, 16, 20, 112 + MediaQuery.paddingOf(context).bottom),
                  children: [
                      Text(l.portfolioMine,
                          style: Theme.of(context).textTheme.titleLarge),
                      Text(me.name),
                      const SizedBox(height: 16),
                      PortfolioView(
                          shopId: me.shopId!,
                          ownerUid: me.id,
                          editable: true),
                    ])
              : ProfileScreen(
                  employeePresentation: true,
                  showBottomClearance: true,
                  onBack: () => setState(() => _tab = 0)),
    );
  }

  Widget _planning(BuildContext context, me, InvitationProvider invitations) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final c = theme.extension<GoBarberColors>() ?? GoBarberColors.light;
    final ap = context.watch<AppointmentProvider>();
    final list = ap.forEmployeeDay(me.id, day);
    final total = list.fold<int>(0, (sum, item) => sum + item.priceMillimes);
    final next = ap.loaded && ap.error == null
        ? list
            .where((item) =>
                item.status == Status.confirmed ||
                item.status == Status.checkedIn)
            .firstOrNull
        : null;
    final invitation = invitations.acceptedEmploymentInvitation;
    final shopName = invitation?.shopName ?? l.profileShop;
    final date = fmtDate('EEEE d MMMM', day, l.localeName);
    final displayDate =
        date.isEmpty ? date : '${date[0].toUpperCase()}${date.substring(1)}';
    String money(int value) => formatTnd(value, l.localeName);
    final isBarber =
        context.read<AuthProvider>().user?.employeeType == 'barber';
    return ListView(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 112 + MediaQuery.paddingOf(context).bottom),
      children: [
        Row(children: [
          const GbLogo(size: 36),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(l.mySchedule, style: theme.textTheme.titleMedium),
                Text(l.employeeRoleShop(shopName),
                    style: GoBarberTypography.monoSm()
                        .copyWith(color: s.tertiary)),
              ])),
          GbIconButton(
              icon: Icons.person_outline,
              tooltip: l.profileTitle,
              size: 36,
              onPressed: () => setState(() => _tab = isBarber ? 2 : 1)),
          const SizedBox(width: 4),
          const LanguageMenu(),
          GbIconButton(
              icon: Icons.logout,
              tooltip: l.signOut,
              size: 36,
              onPressed: () => confirmSignOut(context)),
        ]),
        const SizedBox(height: 12),
        if (invitation != null) ...[
          AcceptedInvitationCard(invitation: invitation),
          const SizedBox(height: 8),
        ],
        if (invitations.loading && invitation == null)
          const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: LinearProgressIndicator()),
        if (!invitations.loading && invitations.error != null)
          GbCard(
              borderColor: s.error,
              child: Text(errorText(l, invitations.error!),
                  style: theme.textTheme.bodyMedium?.copyWith(color: s.error))),
        GbCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          borderColor: s.outlineVariant,
          child: Row(children: [
            GbIconButton(
                icon: chevronBack(context),
                tooltip: l.previousDay,
                size: 36,
                onPressed: () => shift(-1)),
            Expanded(
                child: Text(displayDate,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium)),
            GbIconButton(
                icon: chevronForward(context),
                tooltip: l.nextDay,
                size: 36,
                onPressed: () => shift(1)),
          ]),
        ),
        const SizedBox(height: 8),
        GbCard(
          padding: EdgeInsets.zero,
          borderColor: s.outlineVariant,
          child: Row(children: [
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child:
                        _stat(context, l.statBooked, l.nClients(list.length)))),
            SizedBox(
                height: 56, child: VerticalDivider(color: s.outlineVariant)),
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _stat(context, l.statEstDaily, money(total)))),
          ]),
        ),
        if (ap.error == null && ap.loaded && next != null) ...[
          const SizedBox(height: 8),
          _nextAppointment(context, next, money),
        ],
        Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Row(children: [
              Expanded(
                  child: Text(l.timeline, style: theme.textTheme.titleMedium)),
              Text(l.agendaCount(list.length),
                  style: GoBarberTypography.monoSm()
                      .copyWith(color: s.onSurfaceVariant)),
            ])),
        if (ap.error != null)
          GbCard(
              child: Text(errorText(l, ap.error!),
                  style: theme.textTheme.bodyMedium?.copyWith(color: s.error)))
        else if (!ap.loaded)
          const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()))
        else if (list.isEmpty)
          Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                  child: Text(l.noAppointmentsDay,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: s.onSurfaceVariant))))
        else
          for (final item in list) _appointmentRow(context, item, money),
      ],
    );
  }

  Widget _stat(BuildContext context, String label, String value) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        Text(value,
            style: GoBarberTypography.monoMd()
                .copyWith(color: Theme.of(context).colorScheme.onSurface)),
      ]);

  Widget _nextAppointment(
      BuildContext context, Appointment item, String Function(int) money) {
    final l = context.l10n;
    final s = Theme.of(context).colorScheme;
    final c =
        Theme.of(context).extension<GoBarberColors>() ?? GoBarberColors.light;
    return GbCard(
      borderColor: s.outlineVariant,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(
                  item.status == Status.checkedIn
                      ? l.inTheChair
                      : l.nextInChair,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: c.onSuccess))),
          Text('${hm(item.start)} — ${hm(item.end)}',
              style: GoBarberTypography.monoSm().copyWith(color: s.tertiary)),
        ]),
        const SizedBox(height: 8),
        Text(item.customerName,
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 2),
        Text(
            '${item.displayServiceName} • ${money(item.priceMillimes)} • ${l.minutesShort(item.minutes)}',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: s.onSurfaceVariant)),
        const SizedBox(height: 12),
        Row(children: [
          if (item.status == Status.confirmed) ...[
            Expanded(
                child: GbSecondaryButton(
                    label: l.checkIn,
                    onPressed: () => run(() => context
                        .read<AppointmentProvider>()
                        .setStatus(item, Status.checkedIn)))),
            const SizedBox(width: 8),
          ],
          Expanded(
              child: GbPillButton(
                  label: l.complete,
                  onPressed: () => run(() => context
                      .read<AppointmentProvider>()
                      .setStatus(item, Status.completed)))),
        ]),
      ]),
    );
  }

  Widget _appointmentRow(
      BuildContext context, Appointment item, String Function(int) money) {
    final l = context.l10n;
    final s = Theme.of(context).colorScheme;
    final status = switch (item.status) {
      Status.pending => GbStatus.pending,
      Status.checkedIn => GbStatus.inProgress,
      Status.cancelled || Status.rejected => GbStatus.cancelled,
      Status.confirmed || Status.completed => GbStatus.confirmed,
    };
    final label = switch (item.status) {
      Status.pending => l.statusPending,
      Status.confirmed => l.statusConfirmed,
      Status.checkedIn => l.statusCheckedIn,
      Status.completed => l.statusCompleted,
      Status.cancelled => l.statusCancelled,
      Status.rejected => l.statusRejected,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 60,
            child: Padding(
                padding: const EdgeInsetsDirectional.only(top: 15),
                child: Text(hm(item.start),
                    style: GoBarberTypography.monoSm()
                        .copyWith(color: s.tertiary)))),
        Expanded(
            child: GbCard(
          padding: const EdgeInsets.all(12),
          borderColor: s.outlineVariant,
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(item.customerName,
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                        '${item.displayServiceName} • ${money(item.priceMillimes)}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: s.onSurfaceVariant)),
                  ])),
              GbStatusBadge(status: status, label: label),
              if (item.status == Status.pending ||
                  item.status == Status.confirmed ||
                  item.status == Status.checkedIn)
                PopupMenuButton<Status>(
                  tooltip: l.appointmentActions,
                  icon: const Icon(Icons.more_vert),
                  onSelected: (value) {
                    if (value == Status.rejected) {
                      decline(item);
                    } else {
                      run(() => context
                          .read<AppointmentProvider>()
                          .setStatus(item, value));
                    }
                  },
                  itemBuilder: (_) => [
                    if (item.status == Status.pending) ...[
                      PopupMenuItem(
                          value: Status.confirmed,
                          child: Text(l.acceptBooking)),
                      PopupMenuItem(
                          value: Status.rejected, child: Text(l.rejectBooking)),
                    ] else ...[
                      PopupMenuItem(
                          value: Status.checkedIn, child: Text(l.checkIn)),
                      PopupMenuItem(
                          value: Status.completed, child: Text(l.complete)),
                      PopupMenuItem(
                          value: Status.cancelled, child: Text(l.cancel)),
                    ],
                  ],
                ),
            ]),
            if (item.status == Status.pending) ...[
              const Divider(height: 16),
              Row(children: [
                Expanded(
                    child: GbSecondaryButton(
                        label: l.rejectBooking,
                        onPressed: () => decline(item))),
                const SizedBox(width: 8),
                Expanded(
                    child: GbPillButton(
                        label: l.acceptBooking,
                        onPressed: () => run(() => context
                            .read<AppointmentProvider>()
                            .setStatus(item, Status.confirmed)))),
              ]),
            ],
          ]),
        )),
      ]),
    );
  }
}
