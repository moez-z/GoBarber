import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/app.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/features/auth/login_screen.dart';
import 'package:gobarber/features/auth/welcome_screen.dart';
import 'package:gobarber/l10n/app_localizations.dart';

void main() {
  testWidgets('first launch records welcome and opens login', (tester) async {
    var recorded = false;
    await tester.pumpWidget(GoBarberApp(
      deps: AppDependencies.memory(),
      useGoogleFonts: false,
      showWelcome: true,
      onWelcomeSeen: () async {
        recorded = true;
      },
    ));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await tester.tap(find.text('Prendre rendez-vous'));
    await tester.pumpAndSettle();
    expect(recorded, isTrue);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('welcome continues when the booking button is tapped',
      (tester) async {
    var continued = false;
    await tester.pumpWidget(MaterialApp(
      theme: appTheme('fr', googleFonts: false),
      locale: const Locale('fr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: WelcomeScreen(onContinue: () => continued = true),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Votre prochain rendez-vous beauté à portée de main.'),
        findsOneWidget);
    await tester.tap(find.text('Prendre rendez-vous'));
    expect(continued, isTrue);
  });
}
