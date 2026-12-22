import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/theme/app_theme.dart';

Widget host(String lang) => MaterialApp(
      navigatorKey: AppNotifier.navigatorKey,
      theme: appTheme(lang, googleFonts: false),
      locale: Locale(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const Scaffold(),
    );

void main() {
  testWidgets('shows once, in the app direction, then closes itself',
      (tester) async {
    await tester.pumpWidget(host('ar'));
    await tester.pumpAndSettle();

    AppNotifier.error('رسالة');
    AppNotifier.error('رسالة');
    await tester.pump(); // builds the overlay and adds the toast
    await tester.pump(); // starts the entry animation, still zero height
    await tester.pump(const Duration(milliseconds: 400)); // finishes it

    expect(find.text('رسالة'), findsOneWidget);
    expect(find.text('صار مشكل'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('رسالة'))),
        TextDirection.rtl);

    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text('رسالة'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('close button dismisses the toast', (tester) async {
    await tester.pumpWidget(host('fr'));
    await tester.pumpAndSettle();
    AppNotifier.error('Message de test');
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Message de test'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('dismiss-toast')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Message de test'), findsNothing);
  });
}
