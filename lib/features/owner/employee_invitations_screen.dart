import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/format/date_format.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/invitation_provider.dart';

/// Owner: invite employees by e-mail, see the invitations of the shop, revoke pending ones.
class EmployeeInvitationsScreen extends StatefulWidget {
  const EmployeeInvitationsScreen({super.key});
  @override
  State<EmployeeInvitationsScreen> createState() => _EmployeeInvitationsState();
}

class _EmployeeInvitationsState extends State<EmployeeInvitationsScreen> {
  final email = TextEditingController();
  EmployeeType employeeType = EmployeeType.barber;

  String? get shopId => context.read<AuthProvider>().user?.shopId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final id = shopId;
      if (mounted && id != null) {
        context.read<InvitationProvider>().loadShop(id);
      }
    });
  }

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final user = context.read<AuthProvider>().user;
    final id = user?.shopId;
    if (user == null || id == null) return;
    final l = context.l10n;
    final p = context.read<InvitationProvider>();
    final ok = await p.invite(
        shopId: id,
        email: email.text,
        ownerUid: user.id,
        ownerEmail: user.email,
        employeeType: employeeType);
    if (!mounted) return;
    if (ok) {
      email.clear();
      AppNotifier.success(l.inviteSent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = context.watch<InvitationProvider>();
    final id = context.watch<AuthProvider>().user?.shopId;
    final now = DateTime.now();

    String label(EmployeeInvitation i) => switch (i.status) {
          InvitationStatus.accepted => l.invStatusAccepted,
          InvitationStatus.revoked => l.invStatusRevoked,
          InvitationStatus.pending =>
            i.isExpired(now) ? l.invStatusExpired : l.invStatusPending,
        };
    return GbScaffold(
      appBar: GbSubAppBar(title: l.inviteEmployeeTitle),
      child: id == null
          ? Center(
              child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(l.inviteNoShop)))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                  GbProfileLabeledField(
                      label: l.inviteEmailHint,
                      child: TextField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          textDirection: TextDirection.ltr,
                          decoration:
                              GbProfileLabeledField.decoration(context))),
                  const SizedBox(height: 12),
                  GbProfileLabeledField(
                      label: l.inviteEmployeeType,
                      child: DropdownButtonFormField<EmployeeType>(
                        initialValue: employeeType,
                        decoration: GbProfileLabeledField.decoration(context),
                        items: [
                          DropdownMenuItem(
                              value: EmployeeType.barber,
                              child: Text(l.employeeTypeBarber)),
                          DropdownMenuItem(
                              value: EmployeeType.nonBarber,
                              child: Text(l.employeeTypeNonBarber)),
                        ],
                        onChanged: p.busy
                            ? null
                            : (value) {
                                if (value != null)
                                  setState(() => employeeType = value);
                              },
                      )),
                  if (p.error != null)
                    Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: GbProfileFeedback(
                            message: errorText(l, p.error!), error: true)),
                  const SizedBox(height: 12),
                  GbPillButton(
                      label: l.inviteSend, onPressed: p.busy ? null : send),
                  const SizedBox(height: 20),
                  if (p.loading && p.shopInvitations.isEmpty)
                    const Center(child: CircularProgressIndicator())
                  else if (p.shopInvitations.isEmpty)
                    Text(l.invitesEmpty,
                        style: Theme.of(context).textTheme.bodySmall),
                  for (final i in p.shopInvitations)
                    GbCard(
                        child: Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(i.email,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            Text(
                                fmtDate(
                                    'd MMM yyyy', i.createdAt, l.localeName),
                                style: Theme.of(context).textTheme.bodySmall),
                          ])),
                      GbClientStatusBadge(
                          status: i.status == InvitationStatus.accepted
                              ? GbClientStatus.completed
                              : i.status == InvitationStatus.revoked ||
                                      i.isExpired(now)
                                  ? GbClientStatus.cancelled
                                  : GbClientStatus.pending,
                          label: label(i)),
                      if (i.isUsable(now))
                        TextButton(
                            onPressed: p.busy
                                ? null
                                : () =>
                                    p.revoke(shopId: id, invitationId: i.id),
                            child: Text(l.inviteRevoke)),
                    ])),
                ]),
    );
  }
}
