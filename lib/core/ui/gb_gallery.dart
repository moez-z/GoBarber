import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/ui.dart';

/// Debug-only component preview. Open temporarily with `home: const GbGallery()`
/// in MaterialApp, then remove that override; it is not wired into app routes.
class GbGallery extends StatelessWidget {
  const GbGallery({super.key});
  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();
    return DefaultTabController(
        length: 2,
        child: Scaffold(
            appBar: AppBar(
                title: const Text('GoBarber UI gallery'),
                bottom: const TabBar(
                    tabs: [Tab(text: 'Light'), Tab(text: 'Dark')])),
            body: TabBarView(
                children: [_page(Brightness.light), _page(Brightness.dark)])));
  }

  Widget _page(Brightness brightness) => Theme(
      data: appTheme('fr', googleFonts: false, brightness: brightness),
      child: Builder(
          builder: (context) => GbScaffold(
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                Text('Components',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 16),
                const GbAppBar(
                    title: 'Mon salon', variant: GbAppBarVariant.owner),
                const SizedBox(height: 16),
                const GbHeroRevenueCard(
                    label: 'Revenus du mois',
                    amount: '42,000 DT',
                    caption: 'Derniers rendez-vous',
                    change: '+14%'),
                const SizedBox(height: 12),
                const Row(children: [
                  Expanded(
                      child: GbKpiCard(label: 'Réservations', value: '128')),
                  SizedBox(width: 8),
                  Expanded(child: GbKpiCard(label: 'Barbiers', value: '4'))
                ]),
                const SizedBox(height: 12),
                const GbCard(child: Text('Card')),
                const SizedBox(height: 12),
                const GbPillButton(label: 'Primary button', onPressed: null),
                const GbSecondaryButton(
                    label: 'Secondary button', onPressed: null),
                const SizedBox(height: 12),
                const GbIconButton(icon: Icons.more_horiz, onPressed: null),
                const SizedBox(height: 12),
                GbFilterChips(items: const [
                  GbFilterChipData('Tous', count: 12),
                  GbFilterChipData('En attente', count: 3)
                ], selectedIndex: 0, onSelected: (_) {}),
                const SizedBox(height: 12),
                const Wrap(spacing: 8, children: [
                  GbStatusBadge(status: GbStatus.confirmed, label: 'Confirmé'),
                  GbStatusBadge(status: GbStatus.pending, label: 'En attente'),
                  GbStatusBadge(status: GbStatus.inProgress, label: 'En cours'),
                  GbStatusBadge(status: GbStatus.cancelled, label: 'Annulé')
                ]),
                const SizedBox(height: 12),
                const GbSearchField(hintText: 'Rechercher'),
                const SizedBox(height: 12),
                const GbRatingChip(rating: '4.9'),
                const SizedBox(height: 12),
                const GbAvatar(initials: 'GB'),
                const SizedBox(height: 80)
              ]))));
}
