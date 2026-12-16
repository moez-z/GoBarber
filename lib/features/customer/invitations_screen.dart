import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/invitation_provider.dart';

/// Invitee: lists pending employee invitations addressed to the signed-in (verified) e-mail and
/// accepts one. Accepting turns the account into an employee of that shop.
class MyInvitationsScreen extends StatefulWidget {
  const MyInvitationsScreen({super.key});
  @override
  State<MyInvitationsScreen> createState() => _MyInvitationsState();
}

class _MyInvitationsState extends State<MyInvitationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final u = context.read<AuthProvider>().user;
      // Rules only let a VERIFIED e-mail read its invitations, so do not even ask otherwise.
      if (mounted && u != null && u.emailVerified)
        context.read<InvitationProvider>().loadIncoming(u.email);
    });
  }

  Future<void> accept(int index) async {
    final auth = context.read<AuthProvider>();
    final p = context.read<InvitationProvider>();
    final user = auth.user;
    if (user == null) return;
    final navigator = Navigator.of(context);
    final ok =
        await p.accept(p.incoming[index], uid: user.id, email: user.email);
    if (ok) {
      await auth
          .refreshUser(); // role is now employee: the app gate switches screens
      if (mounted) navigator.popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = context.watch<AuthProvider>().user;
    final p = context.watch<InvitationProvider>();
    final email = user?.email;
    final verified = user?.emailVerified == true;
    final error = p.error;
    final invitations = p.incoming;
    return Scaffold(
      appBar: AppBar(title: Text(l.myInvitationsTitle)),
      body: !verified
          ? Center(
              child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(l.inviteVerifyFirst,
                      textAlign: TextAlign.center, style: muted)))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (error != null) ...[
                      Text(errorText(l, error),
                          style: const TextStyle(color: C.err)),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: p.loading || email == null
                              ? null
                              : () => context
                                  .read<InvitationProvider>()
                                  .loadIncoming(email),
                          icon: const Icon(Icons.refresh),
                          label: Text(l.retry),
                        ),
                      ),
                    ],
                    Expanded(
                      child: p.loading && invitations.isEmpty
                          ? const Center(child: CircularProgressIndicator())
                          : invitations.isEmpty
                              ? Center(
                                  child:
                                      Text(l.myInvitationsEmpty, style: muted))
                              : SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (var index = 0;
                                          index < invitations.length;
                                          index++)
                                        _invitationCard(
                                            context,
                                            invitations[index],
                                            index,
                                            p.busy,
                                            l),
                                    ],
                                  ),
                                ),
                    ),
                  ]),
            ),
    );
  }

  Widget _invitationCard(
    BuildContext context,
    EmployeeInvitation invitation,
    int index,
    bool busy,
    AppLocalizations l,
  ) =>
      box(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              invitation.shopName.isEmpty ? 'GoBarber' : invitation.shopName,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              invitation.employeeType == null
                  ? l.invitationNeedsReview
                  : invitation.employeeType == EmployeeType.barber
                      ? l.employeeTypeBarber
                      : l.employeeTypeNonBarber,
              style: muted,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: busy || invitation.employeeType == null
                    ? null
                    : () => accept(index),
                child: Text(invitation.employeeType == null
                    ? l.invitationNeedsReview
                    : l.inviteAccept),
              ),
            ),
          ],
        ),
      );
}
