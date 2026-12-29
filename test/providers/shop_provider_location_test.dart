import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/providers/shop_provider.dart';

void main() {
  test('saves a trimmed address and selected map coordinates', () async {
    final repository = _ShopRepository();
    final provider = ShopProvider(repository);

    await provider.updateLocation(
      shopId: 'shop-1',
      address: '  12 Rue de Tunis  ',
      latitude: 36.8,
      longitude: 10.1,
    );

    expect(repository.shopId, 'shop-1');
    expect(repository.address, '12 Rue de Tunis');
    expect(repository.latitude, 36.8);
    expect(repository.longitude, 10.1);
  });

  test('rejects invalid addresses and coordinates', () {
    final provider = ShopProvider(_ShopRepository());

    expect(
      () => provider.updateLocation(
        shopId: 'shop-1',
        address: '12',
        latitude: 36.8,
        longitude: 10.1,
      ),
      throwsA(isA<AppException>()),
    );
    expect(
      () => provider.updateLocation(
        shopId: 'shop-1',
        address: '12 Rue de Tunis',
        latitude: 91,
        longitude: 10.1,
      ),
      throwsA(isA<AppException>()),
    );
  });

  test('owner updates shop hours and day-off policy', () async {
    final repository = _ShopRepository()
      ..seededShop = const Shop(id: 'shop-1', name: 'Salon', city: 'Tunis');
    final provider = ShopProvider(repository);
    await provider.load();

    await provider.updateSchedule(
      shopId: 'shop-1',
      openMinutes: 8 * 60 + 30,
      closeMinutes: 18 * 60,
      dayOff: 0,
      dayOffPolicy: DayOffPolicy.perBarber,
    );

    expect(repository.openMinutes, 8 * 60 + 30);
    expect(repository.closeMinutes, 18 * 60);
    expect(repository.dayOffPolicy, DayOffPolicy.perBarber);
    expect(provider.shops.single.openMinutes, 8 * 60 + 30);
    expect(provider.shops.single.dayOffPolicy, DayOffPolicy.perBarber);
  });
}

class _ShopRepository implements ShopRepository {
  String? shopId;
  String? address;
  double? latitude;
  double? longitude;
  int? openMinutes;
  int? closeMinutes;
  int? dayOff;
  DayOffPolicy? dayOffPolicy;
  Shop? seededShop;

  @override
  Future<List<Shop>> activeShops() async =>
      seededShop == null ? const [] : [seededShop!];

  @override
  Future<Shop?> activeShop(String shopId) async => null;

  @override
  Future<Shop?> ownerShop(String shopId) async => null;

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
  }) async {
    this.shopId = shopId;
    this.address = address;
    this.latitude = latitude;
    this.longitude = longitude;
  }

  @override
  Future<void> updateSchedule({
    required String shopId,
    required int openMinutes,
    required int closeMinutes,
    required int dayOff,
    required DayOffPolicy dayOffPolicy,
  }) async {
    this.openMinutes = openMinutes;
    this.closeMinutes = closeMinutes;
    this.dayOff = dayOff;
    this.dayOffPolicy = dayOffPolicy;
  }
}
