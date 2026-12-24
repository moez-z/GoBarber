import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/features/customer/customer_shop_map.dart';
import 'package:gobarber/models/shop.dart';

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
}
