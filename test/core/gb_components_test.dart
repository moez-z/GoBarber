import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/ui.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
      theme: appTheme('fr', googleFonts: false),
      home: Scaffold(body: Center(child: child)));

  testWidgets('floating nav renders caller items and selects tapped item',
      (tester) async {
    var selected = 0;
    await tester.pumpWidget(host(StatefulBuilder(
        builder: (context, setState) => GbFloatingNav(items: [
              GbNavItem(
                  id: 'explore',
                  icon: Icons.explore_outlined,
                  label: 'Explorer',
                  onTap: () => setState(() => selected = 0)),
              GbNavItem(
                  id: 'appointments',
                  icon: Icons.event_note_outlined,
                  label: 'Rendez-vous',
                  onTap: () => setState(() => selected = 1)),
            ],
            selectedIndex: selected,
            profileInitials: 'GB',
            onProfileTap: () {}))));
    expect(find.text('Explorer'), findsOneWidget);
    expect(find.text('Rendez-vous'), findsNothing);
    expect(find.byKey(const ValueKey('appointments')), findsOneWidget);
    final semantics = tester
        .getSemantics(find.byKey(const ValueKey('appointments')))
        .getSemanticsData();
    expect(semantics.label, contains('Rendez-vous'));
    expect(semantics.flagsCollection.isButton, isTrue);
    expect(semantics.hasAction(SemanticsAction.tap), isTrue);
    await tester.tap(find.byKey(const ValueKey('appointments')));
    await tester.pumpAndSettle();
    expect(selected, 1);
    expect(find.text('Rendez-vous'), findsOneWidget);
    expect(find.text('Explorer'), findsNothing);
  });

  testWidgets('status badge uses success and warning tokens', (tester) async {
    await tester.pumpWidget(
        host(const Column(mainAxisSize: MainAxisSize.min, children: [
      GbStatusBadge(status: GbStatus.confirmed, label: 'Confirmé'),
      GbStatusBadge(status: GbStatus.pending, label: 'En attente'),
    ])));
    final success = tester.widget<Container>(find
        .ancestor(of: find.text('Confirmé'), matching: find.byType(Container))
        .first);
    final warning = tester.widget<Container>(find
        .ancestor(of: find.text('En attente'), matching: find.byType(Container))
        .first);
    expect((success.decoration! as BoxDecoration).color,
        GoBarberColors.light.successContainer);
    expect((warning.decoration! as BoxDecoration).color,
        GoBarberColors.light.warningContainer);
  });
}

