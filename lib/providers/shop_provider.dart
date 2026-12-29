import 'package:flutter/foundation.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/shop.dart';

/// State for the customer-facing public shop marketplace.
class ShopProvider extends ChangeNotifier {
  ShopProvider(this._repository);
  final ShopRepository _repository;

  List<Shop> _shops = const [];
  bool _loading = false;
  bool _loaded = false;
  ErrorCode? _error;
  int _generation = 0;

  List<Shop> get shops => _shops;
  bool get loading => _loading;
  bool get loaded => _loaded;
  ErrorCode? get error => _error;

  Future<void> load() async {
    final generation = ++_generation;
    _loading = true;
    _loaded = false;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.activeShops();
      if (generation != _generation) return;
      _shops = result;
    } on AppException catch (e) {
      if (generation != _generation) return;
      _error = e.code;
      _shops = const [];
    } catch (_) {
      if (generation != _generation) return;
      _error = ErrorCode.unknown;
      _shops = const [];
    }
    _loading = false;
    _loaded = true;
    notifyListeners();
  }

  Future<Shop?> activeShop(String id) => _repository.activeShop(id);

  Future<Shop?> ownerShop(String id) => _repository.ownerShop(id);

  Future<void> updateIdentity({
    required String shopId,
    required String name,
    required String city,
  }) {
    final trimmedName = name.trim();
    final trimmedCity = city.trim();
    if (trimmedName.length < 2 ||
        trimmedName.length > 80 ||
        trimmedCity.length < 2 ||
        trimmedCity.length > 60) {
      throw const AppException(ErrorCode.invalidInput);
    }
    return _repository
        .updateIdentity(shopId: shopId, name: trimmedName, city: trimmedCity)
        .then((_) {
      _shops = [
        for (final shop in _shops)
          if (shop.id == shopId)
            Shop(
              id: shop.id,
              name: trimmedName,
              city: trimmedCity,
              photoUrls: shop.photoUrls,
              description: shop.description,
              address: shop.address,
              latitude: shop.latitude,
              longitude: shop.longitude,
              rating: shop.rating,
              reviews: shop.reviews,
              openMinutes: shop.openMinutes,
              closeMinutes: shop.closeMinutes,
              dayOff: shop.dayOff,
              dayOffPolicy: shop.dayOffPolicy,
            )
          else
            shop,
      ];
      notifyListeners();
    });
  }

  Future<void> updatePhotos({
    required String shopId,
    required List<String> photoUrls,
  }) {
    if (photoUrls.length > 6 || photoUrls.toSet().length != photoUrls.length) {
      throw const AppException(ErrorCode.invalidInput);
    }
    for (final value in photoUrls) {
      final uri = Uri.tryParse(value);
      if (value.length > 500 ||
          uri == null ||
          uri.scheme != 'https' ||
          uri.host != 'res.cloudinary.com' ||
          !value.startsWith(
              'https://res.cloudinary.com/dofmbjoqy/image/upload/')) {
        throw const AppException(ErrorCode.invalidInput);
      }
    }
    final photos = List<String>.unmodifiable(photoUrls);
    return _repository
        .updatePhotos(shopId: shopId, photoUrls: photos)
        .then((_) {
      _shops = [
        for (final shop in _shops)
          if (shop.id == shopId)
            Shop(
              id: shop.id,
              name: shop.name,
              city: shop.city,
              photoUrls: photos,
              description: shop.description,
              address: shop.address,
              latitude: shop.latitude,
              longitude: shop.longitude,
              rating: shop.rating,
              reviews: shop.reviews,
              openMinutes: shop.openMinutes,
              closeMinutes: shop.closeMinutes,
              dayOff: shop.dayOff,
              dayOffPolicy: shop.dayOffPolicy,
            )
          else
            shop,
      ];
      notifyListeners();
    });
  }

  Future<void> updateLocation({
    required String shopId,
    required String address,
    required double latitude,
    required double longitude,
  }) {
    final trimmedAddress = address.trim();
    if (trimmedAddress.length < 3 ||
        trimmedAddress.length > 200 ||
        !latitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        !longitude.isFinite ||
        longitude < -180 ||
        longitude > 180) {
      throw const AppException(ErrorCode.invalidInput);
    }
    return _repository.updateLocation(
      shopId: shopId,
      address: trimmedAddress,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<void> updateSchedule({
    required String shopId,
    required int openMinutes,
    required int closeMinutes,
    required int dayOff,
    required DayOffPolicy dayOffPolicy,
  }) async {
    if (openMinutes < 0 ||
        openMinutes >= 24 * 60 ||
        closeMinutes <= 0 ||
        closeMinutes > 24 * 60 ||
        openMinutes >= closeMinutes ||
        dayOff < 0 ||
        dayOff > 7 ||
        (dayOffPolicy == DayOffPolicy.perBarber && dayOff != 0)) {
      throw const AppException(ErrorCode.invalidInput);
    }
    await _repository.updateSchedule(
      shopId: shopId,
      openMinutes: openMinutes,
      closeMinutes: closeMinutes,
      dayOff: dayOff,
      dayOffPolicy: dayOffPolicy,
    );
    _shops = [
      for (final shop in _shops)
        if (shop.id == shopId)
          Shop(
            id: shop.id,
            name: shop.name,
            city: shop.city,
            photoUrls: shop.photoUrls,
            description: shop.description,
            address: shop.address,
            latitude: shop.latitude,
            longitude: shop.longitude,
            rating: shop.rating,
            reviews: shop.reviews,
            openMinutes: openMinutes,
            closeMinutes: closeMinutes,
            dayOff: dayOff,
            dayOffPolicy: dayOffPolicy,
          )
        else
          shop,
    ];
    notifyListeners();
  }

  void clear() {
    _generation++;
    _shops = const [];
    _loading = false;
    _loaded = true;
    _error = null;
    notifyListeners();
  }
}
