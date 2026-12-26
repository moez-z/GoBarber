import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/portfolio_photo.dart';

class MemoryPortfolioRepository implements PortfolioRepository {
  MemoryPortfolioRepository(this._catalog);
  final CatalogRepository _catalog;
  final _photos = <String, List<PortfolioPhoto>>{};
  int _seq = 0;

  @override
  Future<String?> barberIdFor(
      {required String shopId, required String uid}) async {
    for (final barber in await _catalog.barbers(shopId: shopId)) {
      if (barber.userId == uid && barber.active) return barber.id;
    }
    return null;
  }

  @override
  Future<List<PortfolioPhoto>> photos(
          {required String shopId, required String barberId}) async =>
      List.of(_photos['$shopId/$barberId'] ?? const []);

  @override
  Future<void> add({
    required String shopId,
    required String barberId,
    required String imageUrl,
    required String title,
    required PortfolioCategory category,
    int? minutes,
  }) async {
    _photos.putIfAbsent('$shopId/$barberId', () => []).insert(
        0,
        PortfolioPhoto(
            id: 'photo-${++_seq}',
            imageUrl: imageUrl,
            title: title.trim(),
            category: category,
            minutes: minutes,
            createdAt: DateTime.now()));
  }

  @override
  Future<void> remove(
      {required String shopId,
      required String barberId,
      required String photoId}) async {
    _photos['$shopId/$barberId']?.removeWhere((photo) => photo.id == photoId);
  }
}
