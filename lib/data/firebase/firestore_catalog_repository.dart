import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/firebase/firestore_identity_store.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/models/shop.dart';

/// Shop-scoped catalog records live under shops/{shopId}/barbers and /services.
class FirestoreCatalogRepository implements CatalogRepository {
  FirestoreCatalogRepository(this._shops,
      [FirebaseFirestore? db, FirebaseAuth? auth])
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final ShopRepository _shops;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on TimeoutException {
      throw const AppException(ErrorCode.network);
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }

  Future<List<Shop>> _scope(String? shopId) async {
    final shops = await _shops.activeShops();
    if (shopId == null) return shops;
    return shops.where((s) => s.id == shopId).toList();
  }

  @override
  Future<List<Barber>> barbers({String? shopId}) => _guard(() async {
        final result = <Barber>[];
        for (final shop in await _scope(shopId)) {
          final query = await _db
              .collection('shops')
              .doc(shop.id)
              .collection('barbers')
              .where('active', isEqualTo: true)
              .get()
              .timeout(const Duration(seconds: 15));
          result.addAll(query.docs.map((d) => _barber(shop, d.id, d.data())));
        }
        return result;
      });

  @override
  Future<List<Service>> services({String? shopId}) => _guard(() async {
        final result = <Service>[];
        for (final shop in await _scope(shopId)) {
          final query = await _db
              .collection('shops')
              .doc(shop.id)
              .collection('services')
              .where('active', isEqualTo: true)
              .get()
              .timeout(const Duration(seconds: 15));
          result
              .addAll(query.docs.map((d) => _service(shop.id, d.id, d.data())));
        }
        return result;
      });

  Barber _barber(Shop shop, String id, Map<String, dynamic> data) {
    return Barber(
      id: id,
      userId: data['employeeId'] is String
          ? data['employeeId'] as String
          : data['userId'] is String
              ? data['userId'] as String
              : '',
      email: '',
      photoUrl: data['photoUrl'] is String ? data['photoUrl'] as String : null,
      name: data['name'] is String ? data['name'] as String : 'Barber',
      specialty: data['specialty'] is String ? data['specialty'] as String : '',
      shop: shop.name,
      shopId: shop.id,
      active: data['active'] == true,
      rating: data['rating'] is num ? (data['rating'] as num).toDouble() : 5,
      reviews: data['reviews'] is int ? data['reviews'] as int : 0,
      shopOpenMinutes: shop.openMinutes,
      shopCloseMinutes: shop.closeMinutes,
      dayOff: data['dayOff'] is int ? data['dayOff'] as int : 0,
      shopDayOff: shop.dayOff,
      shopWideDayOff: shop.dayOffPolicy == DayOffPolicy.shopWide,
    );
  }

  Service _service(String shopId, String id, Map<String, dynamic> data) =>
      Service(
        id: id,
        name: data['name'] is String ? data['name'] as String : 'Service',
        minutes: data['minutes'] is int ? data['minutes'] as int : 30,
        priceMillimes:
            data['priceMillimes'] is int ? data['priceMillimes'] as int : 0,
        desc: data['desc'] is String ? data['desc'] as String : '',
        shopId: shopId,
        active: data['active'] == true,
      );

  @override
  Future<Barber> addBarber({
    required String name,
    required String email,
    required String specialty,
    required String shop,
    String? shopId,
  }) =>
      _guard(() async {
        final id = _requiredShopId(shopId);
        final account = _auth.currentUser;
        // An owner who also cuts hair links the card to their own account.
        final isSelf =
            account?.email?.toLowerCase() == email.trim().toLowerCase();
        final employeeId =
            isSelf ? account!.uid : await _acceptedBarberId(id, email);
        if (employeeId == null) {
          throw const AppException(ErrorCode.barberNotLinked);
        }
        final ref = _db.collection('shops').doc(id).collection('barbers').doc();
        final data = {
          'name': name.trim(),
          'specialty': specialty.trim(),
          'active': true,
          'rating': 5.0,
          'reviews': 0,
          'dayOff': 0,
          'createdAt': FieldValue.serverTimestamp(),
          'employeeId': employeeId,
        };
        final staffRef = _db
            .collection('shops')
            .doc(id)
            .collection('privateStaff')
            .doc(ref.id);
        final batch = _db.batch()
          ..set(ref, data)
          ..set(staffRef, {
            'barberId': ref.id,
            'email': email.trim().toLowerCase(),
            'createdAt': FieldValue.serverTimestamp(),
          });
        await batch.commit();
        final shopInfo = (await _scope(id)).single;
        return _barber(shopInfo, ref.id, {...data, 'userId': ''});
      });

  @override
  Future<bool> syncAcceptedBarbers({
    required String shopId,
    required List<EmployeeInvitation> accepted,
    required String specialty,
  }) =>
      _guard(() async {
        final shop = _db.collection('shops').doc(shopId);
        // Includes removed (inactive) cards, so a deleted barber is not added back.
        final cards = await shop
            .collection('barbers')
            .get()
            .timeout(const Duration(seconds: 15));
        final linked = {for (final d in cards.docs) d.data()['employeeId']};
        // One card per e-mail: the newest invitation wins.
        final newest = <String, EmployeeInvitation>{};
        for (final i in [...accepted]
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt))) {
          newest[i.email] = i;
        }
        var created = false;
        for (final invitation in newest.values) {
          final uid = invitation.acceptedBy;
          if (uid == null || linked.contains(uid)) continue;
          // The owner cannot read the employee's profile, so the name comes from the e-mail.
          final prefix = invitation.email.split('@').first;
          final name = prefix.length >= 2 ? prefix : invitation.email;
          // The uid is the card id, so the same barber cannot be added twice.
          final batch = _db.batch()
            ..set(shop.collection('barbers').doc(uid), {
              'name': name.length > 80 ? name.substring(0, 80) : name,
              'specialty': specialty,
              'active': true,
              'rating': 5.0,
              'reviews': 0,
              'dayOff': 0,
              'createdAt': FieldValue.serverTimestamp(),
              'employeeId': uid,
            })
            ..set(shop.collection('privateStaff').doc(uid), {
              'barberId': uid,
              'email': invitation.email,
              'createdAt': FieldValue.serverTimestamp(),
            });
          await batch.commit();
          created = true;
        }
        return created;
      });

  Future<String?> _acceptedBarberId(String shopId, String email) async {
    final memberships = await _db
        .collection('shops')
        .doc(shopId)
        .collection('employees')
        .where('employeeType', isEqualTo: 'barber')
        .get()
        .timeout(const Duration(seconds: 15));
    final normalizedEmail = email.trim().toLowerCase();
    for (final membership in memberships.docs) {
      final member = membership.data();
      if (member['status'] != 'active' || member['userId'] != membership.id) {
        continue;
      }
      final invitationId = member['invitationId'];
      if (invitationId is! String || invitationId.isEmpty) continue;
      final invitation = await _db
          .collection('shops')
          .doc(shopId)
          .collection('invitations')
          .doc(invitationId)
          .get()
          .timeout(const Duration(seconds: 15));
      final data = invitation.data();
      if (invitation.exists &&
          data?['status'] == 'accepted' &&
          data?['employeeType'] == 'barber' &&
          data?['acceptedBy'] == membership.id &&
          data?['email'] == normalizedEmail) {
        return membership.id;
      }
    }
    return null;
  }

  @override
  Future<void> removeBarber(String id, {String? shopId}) => _guard(() async {
        await _db
            .collection('shops')
            .doc(_requiredShopId(shopId))
            .collection('barbers')
            .doc(id)
            .update({'active': false});
      });

  @override
  Future<void> updateBarber({
    required String id,
    required String name,
    required String specialty,
    required String shopId,
  }) =>
      _guard(() async {
        if (name.trim().isEmpty ||
            name.trim().length > 80 ||
            specialty.trim().isEmpty ||
            specialty.trim().length > 80) {
          throw const AppException(ErrorCode.invalidInput);
        }
        await _db
            .collection('shops')
            .doc(_requiredShopId(shopId))
            .collection('barbers')
            .doc(id)
            .update({
          'name': name.trim(),
          'specialty': specialty.trim(),
        });
      });

  @override
  Future<void> updateBarberDayOff({
    required String id,
    required int dayOff,
    required String shopId,
  }) =>
      _guard(() async {
        if (dayOff < 0 || dayOff > 7) {
          throw const AppException(ErrorCode.invalidInput);
        }
        await _db
            .collection('shops')
            .doc(_requiredShopId(shopId))
            .collection('barbers')
            .doc(id)
            .update({'dayOff': dayOff});
      });

  @override
  Future<Service> addService({
    required String name,
    required int minutes,
    required int priceMillimes,
    String? shopId,
  }) =>
      _guard(() async {
        final id = _requiredShopId(shopId);
        if (name.trim().isEmpty ||
            minutes <= 0 ||
            minutes > 60 ||
            priceMillimes < 0) {
          throw const AppException(ErrorCode.invalidInput);
        }
        final ref =
            _db.collection('shops').doc(id).collection('services').doc();
        final data = {
          'name': name.trim(),
          'minutes': minutes,
          'priceMillimes': priceMillimes,
          'desc': '',
          'active': true,
          'createdAt': FieldValue.serverTimestamp(),
        };
        await ref.set(data);
        return _service(id, ref.id, data);
      });

  @override
  Future<void> removeService(String id, {String? shopId}) => _guard(() async {
        await _db
            .collection('shops')
            .doc(_requiredShopId(shopId))
            .collection('services')
            .doc(id)
            .update({'active': false});
      });

  @override
  Future<void> updateService({
    required String id,
    required String name,
    required int minutes,
    required int priceMillimes,
    required String shopId,
  }) =>
      _guard(() async {
        if (name.trim().isEmpty ||
            name.trim().length > 80 ||
            minutes <= 0 ||
            minutes > 60 ||
            priceMillimes < 0) {
          throw const AppException(ErrorCode.invalidInput);
        }
        await _db
            .collection('shops')
            .doc(_requiredShopId(shopId))
            .collection('services')
            .doc(id)
            .update({
          'name': name.trim(),
          'minutes': minutes,
          'priceMillimes': priceMillimes,
        });
      });

  String _requiredShopId(String? shopId) {
    if (shopId == null || shopId.isEmpty) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    return shopId;
  }
}
