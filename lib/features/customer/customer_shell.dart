import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/core/ui/ui.dart' as gb;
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
    final user = context.watch<AuthProvider>().user;
    return gb.GbScaffold(
      appBar: null,
      bottomNavigationBar: gb.GbFloatingNav(
        selectedIndex: i,
        items: [
          gb.GbNavItem(
              id: 'explore',
              icon: Icons.explore_outlined,
              selectedIcon: Icons.explore,
              label: l.navExplore,
              onTap: () => setState(() => i = 0)),
          gb.GbNavItem(
              id: 'appointments',
              icon: Icons.calendar_today_outlined,
              selectedIcon: Icons.calendar_today,
              label: l.navAppointments,
              onTap: () => setState(() => i = 1)),
          gb.GbNavItem(
              id: 'profile',
              icon: Icons.person_outline,
              selectedIcon: Icons.person,
              label: l.navProfile,
              onTap: () => setState(() => i = 2)),
        ],
      ),
      child: switch (i) {
        0 => const ExploreScreen(),
        1 => const AppointmentsScreen(),
        _ => const ProfileScreen(showBottomClearance: true),
      },
    );
  }
}
