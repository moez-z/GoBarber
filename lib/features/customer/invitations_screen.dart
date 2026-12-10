import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/widgets/ui.dart';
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
      if (mounted && u != null && u.emailVerified) context.read<InvitationProvider>().loadIncoming(u.email);
    });
  }

  Future<void> accept(int index) async {
    final auth = context.read<AuthProvider>();
    final p = context.read<InvitationProvider>();
    final user = auth.user;
    if (user == null) return;
    final navigator = Navigator.of(context);
    final ok = await p.accept(p.incoming[index], uid: user.id, email: user.email);
    if (ok) {
      await auth.refreshUser(); // role is now employee: the app gate switches screens
      if (mounted) navigator.popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = context.watch<AuthProvider>().user;
    final p = context.watch<InvitationProvider>();
    final verified = user != null && user.emailVerified;
    return Scaffold(
      appBar: AppBar(title: Text(l.myInvitationsTitle)),
      body: !verified
          ? Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(l.inviteVerifyFirst, textAlign: TextAlign.center, style: muted)))
          : ListView(padding: const EdgeInsets.all(16), children: [
              if (p.error != null)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(errorText(l, p.error!), style: const TextStyle(color: C.err))),
              if (p.loading && p.incoming.isEmpty)
                const Center(child: CircularProgressIndicator())
              else if (p.incoming.isEmpty)
                Text(l.myInvitationsEmpty, style: muted),
              for (var i = 0; i < p.incoming.length; i++)
                box(Row(children: [
                  Expanded(
                      child: Text(p.incoming[i].shopName.isEmpty ? 'GoBarber' : p.incoming[i].shopName,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                  ElevatedButton(onPressed: p.busy ? null : () => accept(i), child: Text(l.inviteAccept)),
                ])),
            ]),
    );
  }
}
