import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/auth_provider.dart';

/// Shown to a signed-in customer whose shop-owner application is pending or rejected.
/// "Refresh" re-reads the profile: once approved, the role becomes owner and the app switches.
class OwnerStatusScreen extends StatefulWidget {
  const OwnerStatusScreen({super.key});
  @override
  State<OwnerStatusScreen> createState() => _OwnerStatusState();
}

class _OwnerStatusState extends State<OwnerStatusScreen> {
  bool checking = false, stillPending = false;

  Future<void> refresh() async {
    final auth = context.read<AuthProvider>();
    setState(() {
      checking = true;
      stillPending = false;
    });
    await auth.refreshUser();
    if (mounted) {
      setState(() {
        checking = false;
        stillPending = auth.user?.ownerApplication == ApplicationStatus.pending;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final rejected = context.watch<AuthProvider>().user?.ownerApplication ==
        ApplicationStatus.rejected;
    return Scaffold(
      appBar: bar(context, l.ownerRegisterTitle),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(rejected ? Icons.block : Icons.hourglass_top,
                size: 56, color: rejected ? C.err : C.amber),
            const SizedBox(height: 16),
            Text(rejected ? l.ownerRejectedTitle : l.ownerPendingTitle,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(rejected ? l.ownerRejectedBody : l.ownerPendingBody,
                textAlign: TextAlign.center, style: muted),
            const SizedBox(height: 20),
            ElevatedButton(
                onPressed: checking ? null : refresh,
                child: Text(l.ownerCheckStatus)),
            if (stillPending)
              Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(l.ownerStillPending, style: muted)),
          ]),
        ),
      ),
    );
  }
}
