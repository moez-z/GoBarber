import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/data/auth/disabled_auth_repository.dart';
import 'package:gobarber/data/memory/memory_repositories.dart';
import 'package:gobarber/features/customer/barber_profile_screen.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/catalog_provider.dart';

void main() {
  testWidgets('profile confirms from the bottom bar after selecting a slot',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = MemoryDb();
    final barber = db.barbers.first;
    final catalog = CatalogProvider(MemoryCatalogRepository(db));
    final appointments = AppointmentProvider(MemoryAppointmentRepository(db));
    final auth = AuthProvider(const DisabledAuthRepository(), demoEnabled: true)
      ..signInDemo(Role.customer);
    await catalog.load(shopId: barber.shopId);
    final initialCount = db.appointments.length;
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: catalog),
          ChangeNotifierProvider.value(value: appointments),
          ChangeNotifierProvider.value(value: auth),
        ],
        child: MaterialApp(
          theme: appTheme('fr', googleFonts: false),
          locale: const Locale('fr'),
          localizationsDelegates: goBarberLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BarberProfileScreen(barber: barber, canBook: true),
        )));
    await tester.pumpAndSettle();
    final service = find.byKey(const ValueKey('service-s1'));
    await tester.ensureVisible(service);
    await tester.tap(service);
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final date = find.byKey(
        ValueKey('date-${tomorrow.year}-${tomorrow.month}-${tomorrow.day}'));
    await tester.ensureVisible(date);
    await tester.tap(date);
    await tester.pumpAndSettle();
    final time = DateTime(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day,
      barber.shopOpenMinutes ~/ 60,
      barber.shopOpenMinutes % 60,
    );
    final slot = find.byKey(ValueKey('time-${time.toIso8601String()}'));
    await tester.ensureVisible(slot);
    await tester.tap(slot);
    await tester.pumpAndSettle();

    final bar = find.byKey(const ValueKey('booking-confirm-bar'));
    final confirm = find.widgetWithText(ElevatedButton, 'Réserver');
    expect(tester.getSize(bar).height, lessThan(140));
    expect(tester.getBottomRight(bar).dy, 844);
    expect(tester.getTopLeft(find.byType(ListView).first).dy,
        lessThan(tester.getTopLeft(bar).dy));
    expect(slot.hitTestable(), findsOneWidget);
    expect(tester.widget<ElevatedButton>(confirm).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(db.appointments.length, initialCount + 1);
    expect(find.text("C'est fait"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
