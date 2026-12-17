import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/owner_application_provider.dart';
import 'package:gobarber/features/profile/profile_screen.dart';
import 'package:gobarber/features/platform_admin/users_management_screen.dart';

/// Platform administration. Phase 2.4: review shop-owner applications (approve / reject).
/// Moderation and analytics come in later phases. Real authorization is in firestore.rules:
/// a non-admin who reached this screen would still be refused by the database.
class PlatformAdminShell extends StatefulWidget {
  const PlatformAdminShell({super.key});
  @override
  State<PlatformAdminShell> createState() => _PlatformAdminShellState();
}

class _PlatformAdminShellState extends State<PlatformAdminShell> {
  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    // Demo admins have no Firebase identity, so there is nothing real to load for them.
    if (user != null && !user.isDemo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<OwnerApplicationProvider>().load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final auth = context.watch<AuthProvider>();
    final p = context.watch<OwnerApplicationProvider>();
    final reviewer = auth.user;
    Widget center(Widget w) =>
        Center(child: Padding(padding: const EdgeInsets.all(32), child: w));

    Widget body;
    if (reviewer == null || reviewer.isDemo) {
      body = center(
          Text(l.platformDemoNote, textAlign: TextAlign.center, style: muted));
    } else if (p.loading && !p.loaded) {
      body = const Center(child: CircularProgressIndicator());
    } else if (p.error != null && !p.loaded) {
      body = center(Column(mainAxisSize: MainAxisSize.min, children: [
        Text(errorText(l, p.error!), textAlign: TextAlign.center),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: p.load, child: Text(l.retry)),
      ]));
    } else {
      body = RefreshIndicator(
        onRefresh: p.load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(l.applicationsTitle,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (p.error != null)
            Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(errorText(l, p.error!),
                    style: const TextStyle(color: C.err))),
          if (p.pending.isEmpty) Text(l.applicationsEmpty, style: muted),
          for (final a in p.pending)
            box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.shopName,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16)),
              Text('${a.city} · ${a.phone}', style: muted),
              const SizedBox(height: 4),
              Text('${a.ownerName} · ${a.email}', style: muted),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: p.isReviewing(a.uid)
                            ? null
                            : () => p.review(a.uid,
                                approve: false, reviewerUid: reviewer.id),
                        child: Text(l.reject))),
                const SizedBox(width: 8),
                Expanded(
                    child: ElevatedButton(
                        onPressed: p.isReviewing(a.uid)
                            ? null
                            : () => p.review(a.uid,
                                approve: true, reviewerUid: reviewer.id),
                        child: Text(l.approve))),
              ]),
            ])),
        ]),
      );
    }
    return Scaffold(
        appBar: bar(context, l.platformTitle, actions: [
          IconButton(
              tooltip: l.profileTitle,
              icon: const Icon(Icons.person_outline),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()))),
          if (reviewer != null && !reviewer.isDemo)
            IconButton(
                tooltip: l.usersTitle,
                icon: const Icon(Icons.people_outline),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const UsersManagementScreen()))),
        ]),
        body: body);
  }
}
