import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/auth/disabled_auth_repository.dart';
import 'package:gobarber/data/memory/memory_repositories.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/features/customer/explore_screen.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/catalog_provider.dart';
import 'package:gobarber/providers/shop_provider.dart';

void main() {
  test(
      'shop provider publishes only the active shops returned by its repository',
      () async {
    final repository = _ShopRepository(const [
      Shop(id: 'active', name: 'Active House', city: 'Tunis'),
    ]);
    final provider = ShopProvider(repository);

    await provider.load();

    expect(provider.loaded, isTrue);
    expect(provider.error, isNull);
    expect(provider.shops.map((shop) => shop.id), ['active']);
    expect(await provider.activeShop('pending'), isNull);
    expect(await provider.activeShop('suspended'), isNull);
  });

  test('shop provider exposes loading, empty and error states', () async {
    final pending = Completer<List<Shop>>();
    final provider = ShopProvider(_ShopRepository.fromFuture(pending.future));
    final load = provider.load();
    expect(provider.loading, isTrue);
    pending.complete(const []);
    await load;
    expect(provider.loaded, isTrue);
    expect(provider.shops, isEmpty);

    final failing = ShopProvider(_ShopRepository.failure());
    await failing.load();
    expect(failing.loaded, isTrue);
    expect(failing.error, ErrorCode.network);
    expect(failing.shops, isEmpty);
  });

  testWidgets('marketplace searches by city and opens active shop catalog',
      (tester) async {
    final db = MemoryDb();
    final shops = ShopProvider(_ShopRepository(const [
      Shop(
          id: 'demo-downtown',
          name: 'Downtown Barber Co.',
          city: 'Tunis',
          description: 'City center cuts'),
      Shop(id: 'demo-atelier', name: 'Atelier Blades', city: 'Sfax'),
    ]))
      ..load();
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: shops),
        ChangeNotifierProvider(
            create: (_) => CatalogProvider(MemoryCatalogRepository(db))),
        ChangeNotifierProvider(
            create: (_) =>
                AppointmentProvider(MemoryAppointmentRepository(db))),
        ChangeNotifierProvider(
            create: (_) => AuthProvider(const DisabledAuthRepository(),
                demoEnabled: false)),
      ],
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: goBarberLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: ExploreScreen()),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Downtown Barber Co.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Atelier Blades'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Atelier Blades'), findsOneWidget);
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Sfax');
    await tester.pumpAndSettle();
    expect(find.text('Atelier Blades'), findsOneWidget);
    expect(find.text('Downtown Barber Co.'), findsNothing);

    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Tunis');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Downtown Barber Co.'));
    await tester.pumpAndSettle();
    expect(find.text('City center cuts'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Marcus Vance'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Marcus Vance'), findsOneWidget);
    expect(find.text('Voir les créneaux'), findsNothing);
    await tester.scrollUntilVisible(find.text('Coupe & coiffage'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Coupe & coiffage'), findsOneWidget);
  });

  testWidgets(
      'marketplace displays an empty state when there are no active shops',
      (tester) async {
    final db = MemoryDb();
    final shops = ShopProvider(_ShopRepository(const []))..load();
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: shops),
        ChangeNotifierProvider(
            create: (_) => CatalogProvider(MemoryCatalogRepository(db))),
        ChangeNotifierProvider(
            create: (_) =>
                AppointmentProvider(MemoryAppointmentRepository(db))),
        ChangeNotifierProvider(
            create: (_) => AuthProvider(const DisabledAuthRepository(),
                demoEnabled: false)),
      ],
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: goBarberLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: ExploreScreen()),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Aucun salon actif trouvé.'), findsOneWidget);
  });
}

class _ShopRepository implements ShopRepository {
  _ShopRepository(this.result, {this.error, this.future});
  _ShopRepository.fromFuture(Future<List<Shop>> value)
      : this(const [], future: value);
  _ShopRepository.failure()
      : this(const [], error: const AppException(ErrorCode.network));

  final List<Shop> result;
  final AppException? error;
  final Future<List<Shop>>? future;

  @override
  Future<List<Shop>> activeShops() async {
    if (error != null) throw error!;
    final pending = future;
    return pending == null ? result : await pending;
  }

  @override
  Future<Shop?> activeShop(String shopId) async =>
      result.where((shop) => shop.id == shopId).firstOrNull;

  @override
  Future<Shop?> ownerShop(String shopId) async =>
      result.where((shop) => shop.id == shopId).firstOrNull;

  @override
  Future<void> updateIdentity({
    required String shopId,
    required String name,
    required String city,
  }) async {}

  @override
  Future<void> updatePhotos({
    required String shopId,
    required List<String> photoUrls,
  }) async {}

  @override
  Future<void> updateLocation({
    required String shopId,
    required String address,
    required double latitude,
    required double longitude,
  }) async {}

  @override
  Future<void> updateSchedule({
    required String shopId,
    required int openMinutes,
    required int closeMinutes,
    required int dayOff,
    required DayOffPolicy dayOffPolicy,
  }) async {}
}
