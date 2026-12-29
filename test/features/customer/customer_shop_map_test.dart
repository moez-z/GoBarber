import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/features/customer/customer_shop_map.dart';
import 'package:gobarber/models/shop.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('maps only complete, valid shop coordinates', () {
    const base = Shop(id: 'a', name: 'Salon', city: 'Tunis');
    expect(shopMapPoint(base), isNull);
    expect(
        shopMapPoint(const Shop(
          id: 'a',
          name: 'Salon',
          city: 'Tunis',
          latitude: 36.8,
        )),
        isNull);
    expect(
        shopMapPoint(const Shop(
          id: 'a',
          name: 'Salon',
          city: 'Tunis',
          latitude: 91,
          longitude: 10,
        )),
        isNull);
    expect(
        shopMapPoint(const Shop(
          id: 'a',
          name: 'Salon',
          city: 'Tunis',
          latitude: double.nan,
          longitude: 10,
        )),
        isNull);
    final point = shopMapPoint(const Shop(
      id: 'a',
      name: 'Salon',
      city: 'Tunis',
      latitude: 36.8065,
      longitude: 10.1815,
    ));
    expect(point?.latitude, 36.8065);
    expect(point?.longitude, 10.1815);
  });

  test('map bounds include customer and located shops', () {
    final customer = LatLng(36.8, 10.1);
    final bounds = shopMapBounds(customer, [
      const Shop(
        id: 'a',
        name: 'Located',
        city: 'Tunis',
        latitude: 36.9,
        longitude: 10.3,
      ),
      const Shop(
        id: 'b',
        name: 'Unlocated',
        city: 'Tunis',
        latitude: 90,
        longitude: 10,
      ),
    ]);

    expect(bounds, isNotNull);
    expect(bounds!.southWest.latitude, 36.8);
    expect(bounds.southWest.longitude, 10.1);
    expect(bounds.northEast.latitude, 36.9);
    expect(bounds.northEast.longitude, 10.3);
  });

  test('map bounds are omitted when there is no distinct shop location', () {
    expect(shopMapBounds(const LatLng(36.8, 10.1), const []), isNull);
    expect(
      shopMapBounds(const LatLng(36.8, 10.1), [
        const Shop(
          id: 'a',
          name: 'Nearby',
          city: 'Tunis',
          latitude: 36.8,
          longitude: 10.1,
        ),
      ]),
      isNull,
    );
  });

  testWidgets('map view shows the selected salon below the map', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: goBarberLocalizationsDelegates,
      home: Scaffold(
        body: SingleChildScrollView(
          child: SalonMapView(
            shops: const [
              Shop(
                id: 'a',
                name: 'Salon',
                city: 'Tunis',
                latitude: 36.8065,
                longitude: 10.1815,
              ),
            ],
            nearby: false,
            cardBuilder: (_, __) => const SizedBox.shrink(),
            onMapTouch: (_) {},
          ),
        ),
      ),
    ));
    await tester.pump();

    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text('Voir le salon'), findsOneWidget);
  });
}
