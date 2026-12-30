import 'package:flutter/material.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/gb_client_components.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/locale_provider.dart';

Widget box(Widget child,
        {EdgeInsets p = const EdgeInsets.all(16),
        Color? border,
        VoidCallback? onTap}) =>
    Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border ?? C.el)),
      child: Material(
          color: Colors.transparent,
          child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(padding: p, child: child))),
    );

Widget pill(String t, Color c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: c.withValues(alpha: .15),
          borderRadius: BorderRadius.circular(99)),
      child: Text(t.toUpperCase(),
          style: TextStyle(
              color: c,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: .5)),
    );

Widget avatar(String name, {double r = 24}) => CircleAvatar(
    radius: r,
    backgroundColor: const Color(0xFFF2F0EB),
    child: Text(name.isEmpty ? '?' : name[0],
        style: const TextStyle(color: C.text, fontWeight: FontWeight.w700)));

Widget stat(String l, String v) => Expanded(
    child: box(
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l, style: muted),
          const SizedBox(height: 4),
          Text(v,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        ]),
        p: const EdgeInsets.all(12)));

Color statusColor(Status s) => switch (s) {
      Status.pending => C.muted,
      Status.confirmed => C.amber,
      Status.checkedIn => C.blue,
      Status.completed => C.ok,
      Status.cancelled => C.err,
      Status.rejected => C.err,
    };

String statusLabel(AppLocalizations l, Status s) => switch (s) {
      Status.pending => l.statusPending,
      Status.confirmed => l.statusConfirmed,
      Status.checkedIn => l.statusCheckedIn,
      Status.completed => l.statusCompleted,
      Status.cancelled => l.statusCancelled,
      Status.rejected => l.statusRejected,
    };

String roleLabel(AppLocalizations l, Role r) => switch (r) {
      Role.customer => l.roleCustomer,
      Role.employee => l.roleEmployee,
      Role.owner => l.roleOwner,
      Role.platformAdmin => l.rolePlatformAdmin,
    };

/// Chevron icons that point the right way in both LTR and RTL layouts.
IconData chevronBack(BuildContext c) =>
    Directionality.of(c) == TextDirection.rtl
        ? Icons.chevron_right
        : Icons.chevron_left;
IconData chevronForward(BuildContext c) =>
    Directionality.of(c) == TextDirection.rtl
        ? Icons.chevron_left
        : Icons.chevron_right;

class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key, this.chip = false});
  final bool chip;
  @override
  Widget build(BuildContext context) {
    if (chip) {
      final l = context.l10n;
      return GbLanguageChip(
          code: l.localeName.split('_').first,
          languages: {'fr': l.languageFr, 'ar': l.languageAr},
          onSelected: (v) => context.read<LocaleProvider>().set(Locale(v)));
    }
    return PopupMenuButton<String>(
      tooltip: context.l10n.language,
      icon: const Icon(Icons.language),
      onSelected: (v) => context.read<LocaleProvider>().set(Locale(v)),
      itemBuilder: (_) => [
        PopupMenuItem(value: 'fr', child: Text(context.l10n.languageFr)),
        PopupMenuItem(value: 'ar', child: Text(context.l10n.languageAr)),
      ],
    );
  }
}

/// Asks before signing out. Dismissing the dialog keeps the session.
Future<void> confirmSignOut(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final l = context.l10n;
  final navigator = Navigator.of(context); // get it before any await
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(d.l10n.signOut),
      content: Text(d.l10n.signOutConfirm),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text(d.l10n.cancel)),
        TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(d.l10n.signOut)),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final appointments = context.read<AppointmentProvider>();
  final user = auth.user;
  appointments.clear(); // stop listening while still signed in
  if (await auth.signOut()) {
    navigator.popUntil((route) => route.isFirst);
  } else {
    if (user != null) appointments.load(user); // logout failed, listen again
    AppNotifier.error(errorText(l, auth.error ?? ErrorCode.unknown));
  }
}

AppBar bar(BuildContext c, String title, {List<Widget> actions = const []}) =>
    AppBar(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      actions: [
        ...actions,
        const LanguageMenu(),
        IconButton(
            tooltip: c.l10n.signOut,
            icon: const Icon(Icons.logout),
            onPressed: () => confirmSignOut(c)),
      ],
    );
