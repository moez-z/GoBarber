import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/firebase/firestore_identity_store.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/portfolio_photo.dart';

/// shops/{shopId}/barbers/{barberId}/portfolio/{photoId}
class FirestorePortfolioRepository implements PortfolioRepository {
  FirestorePortfolioRepository([FirebaseFirestore? db])
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _barbers(String shopId) =>
      _db.collection('shops').doc(shopId).collection('barbers');

  CollectionReference<Map<String, dynamic>> _portfolio(
          String shopId, String barberId) =>
      _barbers(shopId).doc(barberId).collection('portfolio');

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AppException(ErrorCode.network);
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }

  @override
  Future<String?> barberIdFor({required String shopId, required String uid}) =>
      _guard(() async {
        final cards =
            await _barbers(shopId).where('employeeId', isEqualTo: uid).get();
        for (final card in cards.docs) {
          if (card.data()['active'] == true) return card.id;
        }
        return null;
      });

  @override
  Future<List<PortfolioPhoto>> photos(
          {required String shopId, required String barberId}) =>
      _guard(() async {
        final result = await _portfolio(shopId, barberId)
            .orderBy('createdAt', descending: true)
            .get();
        final photos = <PortfolioPhoto>[];
        for (final doc in result.docs) {
          final data = doc.data();
          final url = data['imageUrl'];
          final title = data['title'];
          final category = PortfolioCategory.values
              .where((value) => value.name == data['category'])
              .firstOrNull;
          if (url is! String || title is! String || category == null) continue;
          final createdAt = data['createdAt'];
          photos.add(PortfolioPhoto(
              id: doc.id,
              imageUrl: url,
              title: title,
              category: category,
              minutes: data['minutes'] is int ? data['minutes'] as int : null,
              createdAt:
                  createdAt is Timestamp ? createdAt.toDate() : DateTime.now()));
        }
        return photos;
      });

  @override
  Future<void> add({
    required String shopId,
    required String barberId,
    required String imageUrl,
    required String title,
    required PortfolioCategory category,
    int? minutes,
  }) =>
      _guard(() => _portfolio(shopId, barberId).doc().set({
            'imageUrl': imageUrl,
            'title': title.trim(),
            'category': category.name,
            if (minutes != null) 'minutes': minutes,
            'createdAt': FieldValue.serverTimestamp(),
          }));

  @override
  Future<void> remove(
          {required String shopId,
          required String barberId,
          required String photoId}) =>
      _guard(() => _portfolio(shopId, barberId).doc(photoId).delete());
}
