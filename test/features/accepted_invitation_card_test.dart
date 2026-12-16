import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/features/employee/accepted_invitation_card.dart';
import 'package:gobarber/l10n/app_localizations.dart';
import 'package:gobarber/models/employee_invitation.dart';

void main() {
  testWidgets(
      'accepted invitation shows the employee type without an accept action',
      (tester) async {
    final invitation = EmployeeInvitation(
      id: 'invite-1',
      shopId: 'shop-1',
      email: 'barber@example.com',
      createdAt: DateTime(2026, 12, 1),
      status: InvitationStatus.accepted,
      shopName: 'Barber King',
      employeeType: EmployeeType.barber,
      acceptedBy: 'employee-1',
    );

    await tester.pumpWidget(MaterialApp(
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: AcceptedInvitationCard(invitation: invitation)),
    ));

    expect(find.text('Barber King'), findsOneWidget);
    expect(find.text('Barbier'), findsOneWidget);
    expect(find.text('Acceptée'), findsOneWidget);
    expect(find.text('Accepter'), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
  });
}
