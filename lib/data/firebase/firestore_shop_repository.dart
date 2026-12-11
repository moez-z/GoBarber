import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/firebase/firestore_identity_store.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/shop.dart';

/// Reads only public shops that the marketplace is allowed to discover.
class FirestoreShopRepository implements ShopRepository {
  FirestoreShopRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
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
            Shop(id: doc.id, name: doc.data()['name'] as String, city: doc.data()['city'] as String),
      ];
    } on TimeoutException {
      throw const AppException(ErrorCode.network);
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }
}
