import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/features/customer/invitations_screen.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/features/customer/appointments_screen.dart';
import 'package:gobarber/features/customer/explore_screen.dart';
import 'package:gobarber/features/profile/profile_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});
  @override
  State<CustomerShell> createState() => _CShellState();
}

class _CShellState extends State<CustomerShell> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: bar(context, i == 0 ? 'GoBarber' : l.titleAppointments, actions: [
        if (context.watch<AuthProvider>().user?.isDemo == false)
          IconButton(
              tooltip: l.myInvitationsTitle,
              icon: const Icon(Icons.mail_outline),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const MyInvitationsScreen()))),
        IconButton(
            tooltip: l.profileTitle,
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()))),
      ]),
      body: i == 0 ? const ExploreScreen() : const AppointmentsScreen(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.explore_outlined), label: l.navExplore),
          NavigationDestination(
              icon: const Icon(Icons.confirmation_number_outlined),
              label: l.navAppointments),
        ],
      ),
    );
  }
}
