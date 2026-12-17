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
  // One test on purpose: the toastification singleton keeps its overlay
  // between tests, which would leak from one widget tree into the next.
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
  });
}
