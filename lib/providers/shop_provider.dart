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

  void clear() {
    _generation++;
    _shops = const [];
    _loading = false;
    _loaded = true;
    _error = null;
    notifyListeners();
  }
}
