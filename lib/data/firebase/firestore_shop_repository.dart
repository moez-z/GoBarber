import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/firebase/firestore_identity_store.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/shop.dart';

/// Reads public marketplace shops and updates owner-managed public shop details.
class FirestoreShopRepository implements ShopRepository {
  FirestoreShopRepository([FirebaseFirestore? db])
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  Future<List<Shop>> activeShops() async {
    try {
      final result = await _db
          .collection('shops')
          .where('status', isEqualTo: 'active')
          .get()
          .timeout(const Duration(seconds: 15));
      return [
        for (final doc in result.docs)
          if (doc.data()['name'] is String && doc.data()['city'] is String)
            _shop(doc.id, doc.data()),
      ];
    } on TimeoutException {
      throw const AppException(ErrorCode.network);
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }

  @override
  Future<Shop?> activeShop(String shopId) async {
    try {
      final doc = await _db
          .collection('shops')
          .doc(shopId)
          .get()
          .timeout(const Duration(seconds: 15));
      final data = doc.data();
      if (data == null ||
          data['status'] != 'active' ||
          data['name'] is! String ||
          data['city'] is! String) {
        return null;
      }
      return _shop(doc.id, data);
    } on TimeoutException {
      throw const AppException(ErrorCode.network);
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }

  @override
  Future<Shop?> ownerShop(String shopId) async {
    try {
      final doc = await _db
          .collection('shops')
          .doc(shopId)
          .get()
          .timeout(const Duration(seconds: 15));
      final data = doc.data();
      if (data == null || data['name'] is! String || data['city'] is! String) {
        return null;
      }
      return _shop(doc.id, data);
    } on TimeoutException {
      throw const AppException(ErrorCode.network);
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }

  @override
  Future<void> updateIdentity({
    required String shopId,
    required String name,
    required String city,
  }) async {
    try {
      await _db.collection('shops').doc(shopId).update({
        'name': name.trim(),
        'city': city.trim(),
      });
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }

  @override
  Future<void> updatePhotos({
    required String shopId,
    required List<String> photoUrls,
  }) async {
    try {
      await _db.collection('shops').doc(shopId).update({
        'photoUrls': photoUrls,
      });
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }

  @override
  Future<void> updateLocation({
    required String shopId,
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    try {
      await _db.collection('shops').doc(shopId).update({
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
      });
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }

  Shop _shop(String id, Map<String, dynamic> data) => Shop(
        id: id,
        name: data['name'] as String,
        city: data['city'] as String,
        photoUrls: data['photoUrls'] is List
            ? (data['photoUrls'] as List)
                .whereType<String>()
                .take(6)
                .toList(growable: false)
            : const [],
        description: data['description'] is String
            ? (data['description'] as String).trim()
            : null,
        address: data['address'] is String
            ? (data['address'] as String).trim()
            : null,
        latitude: data['latitude'] is num
            ? (data['latitude'] as num).toDouble()
            : null,
        longitude: data['longitude'] is num
            ? (data['longitude'] as num).toDouble()
            : null,
        rating: data['rating'] is num ? (data['rating'] as num).toDouble() : 0,
        reviews: data['reviews'] is int ? data['reviews'] as int : 0,
      );
}
