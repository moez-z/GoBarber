import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/appointment_query.dart';
import 'package:gobarber/data/firebase/firestore_identity_store.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/user.dart';

/// Role-scoped appointments and transaction-backed barber slot reservations.
class FirestoreAppointmentRepository implements AppointmentRepository {
  FirestoreAppointmentRepository({FirebaseFirestore? db, FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<Query<Map<String, dynamic>>> _queryFor(AppUser user) async {
    final account = _auth.currentUser;
    if (account == null || account.uid != user.id) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    final filters = appointmentQueryFiltersFor(user);
    Query<Map<String, dynamic>> query = _db.collection('appointments');
    if (user.role == Role.employee) {
      final shopId = user.shopId!;
      final membership = await _db
          .collection('shops')
          .doc(shopId)
          .collection('employees')
          .doc(user.id)
          .get()
          .timeout(const Duration(seconds: 15));
      final membershipStatus = membership.data()?['status'];
      if (membershipStatus == null) {
        throw const AppException(ErrorCode.employeeMembershipMissing);
      }
      if (membershipStatus != 'active') {
        throw const AppException(ErrorCode.employeeMembershipInactive);
      }
    }
    if (user.role == Role.platformAdmin && !await _isPlatformAdmin(user.id)) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    for (final filter in filters.entries) {
      query = query.where(filter.key, isEqualTo: filter.value);
    }
    return query.orderBy('start');
  }

  List<Appointment> _appointments(
          Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs) =>
      [
        for (final doc in docs)
          if (_isAppointment(doc.data())) _from(doc.id, doc.data()),
      ];

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on TimeoutException {
      throw const AppException(ErrorCode.network);
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }

  @override
  Future<List<Appointment>> allFor(AppUser user) => _guard(() async {
        final snapshot = await (await _queryFor(user))
            .get()
            .timeout(const Duration(seconds: 15));
        return _appointments(snapshot.docs);
      });
  @override
  Stream<List<Appointment>> watchFor(AppUser user) =>
      Stream.fromFuture(_queryFor(user))
          .asyncExpand((query) => query.snapshots())
          .map((snapshot) => _appointments(snapshot.docs))
          .handleError(
            (Object e) => throw AppException(
                FirestoreIdentityStore.mapCode((e as FirebaseException).code)),
            test: (e) => e is FirebaseException,
          );

  Future<bool> _isPlatformAdmin(String uid) async => (await _db
          .collection('platformAdmins')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 15)))
      .exists;

  bool _isAppointment(Map<String, dynamic> d) =>
      d['customerId'] is String &&
      d['shopId'] is String &&
      d['barberId'] is String &&
      d['serviceId'] is String &&
      d['start'] is Timestamp &&
      d['minutes'] is int &&
      d['priceMillimes'] is int;

  Appointment _from(String id, Map<String, dynamic> d) {
    final status =
        Status.values.where((s) => s.name == d['status']).firstOrNull ??
            Status.confirmed;
    return Appointment(
      id: id,
      customerId: d['customerId'] as String,
      customerName:
          d['customerName'] is String ? d['customerName'] as String : '',
      barberId: d['barberId'] as String,
      barberName: d['barberName'] is String ? d['barberName'] as String : '',
      serviceId: d['serviceId'] as String,
      serviceName: d['serviceName'] is String ? d['serviceName'] as String : '',
      start: (d['start'] as Timestamp).toDate(),
      minutes: d['minutes'] as int,
      priceMillimes: d['priceMillimes'] as int,
      status: status,
      shopId: d['shopId'] as String,
      employeeId: d['employeeId'] is String ? d['employeeId'] as String : '',
      shopRating: d['shopRating'] is int ? d['shopRating'] as int : null,
      serviceIds: d['serviceIds'] is List
          ? (d['serviceIds'] as List).whereType<String>().toList()
          : null,
      serviceNames: d['serviceNames'] is List
          ? (d['serviceNames'] as List).whereType<String>().toList()
          : null,
    );
  }

  @override
  Future<Appointment> book(Appointment draft) => _guard(() async {
        final account = _auth.currentUser;
        if (account == null || account.uid != draft.customerId) {
          throw const AppException(ErrorCode.permissionDenied);
        }
        final appointmentRef = _db.collection('appointments').doc();
        final slotTimes = _slotTimes(draft.start, draft.minutes);
        final slotRefs = [
          for (final slotTime in slotTimes)
            _slotRef(draft.shopId, draft.barberId, slotTime),
        ];
        await _db.runTransaction((transaction) async {
          final existing = <DocumentSnapshot<Map<String, dynamic>>>[];
          for (final ref in slotRefs) {
            existing.add(await transaction.get(ref));
          }
          if (existing.any((slot) => slot.exists)) {
            throw const AppException(ErrorCode.slotTaken);
          }

          transaction.set(appointmentRef, {
            'shopId': draft.shopId,
            'barberId': draft.barberId,
            'employeeId': draft.employeeId,
            'customerId': draft.customerId,
            'customerName': draft.customerName,
            'barberName': draft.barberName,
            'serviceId': draft.serviceId,
            'serviceName': draft.serviceName,
            'serviceIds': draft.serviceIds,
            'serviceNames': draft.serviceNames,
            'start': Timestamp.fromDate(draft.start),
            'minutes': draft.minutes,
            'priceMillimes': draft.priceMillimes,
            'status': Status.pending.name,
            'usesSlotLocks': true,
            'createdAt': FieldValue.serverTimestamp(),
          });
          for (var i = 0; i < slotRefs.length; i++) {
            transaction.set(slotRefs[i], {
              'shopId': draft.shopId,
              'barberId': draft.barberId,
              'appointmentId': appointmentRef.id,
              'slotStart': Timestamp.fromDate(slotTimes[i]),
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        });
        return draft.copyWithId(appointmentRef.id);
      });

  @override
  Future<List<DateTime>> reservedSlotStarts(Barber barber, DateTime day) =>
      _guard(() async {
        if (barber.shopId.isEmpty || barber.id.isEmpty) {
          throw const AppException(ErrorCode.invalidInput);
        }
        final from = DateTime(day.year, day.month, day.day);
        final until = from.add(const Duration(days: 1));
        final snapshot = await _db
            .collection('shops')
            .doc(barber.shopId)
            .collection('barberSlots')
            .doc(barber.id)
            .collection('slots')
            .where('slotStart',
                isGreaterThanOrEqualTo: Timestamp.fromDate(from))
            .where('slotStart', isLessThan: Timestamp.fromDate(until))
            .get()
            .timeout(const Duration(seconds: 15));
        return [
          for (final doc in snapshot.docs)
            if (doc.data()['slotStart'] is Timestamp)
              (doc.data()['slotStart'] as Timestamp).toDate(),
        ];
      });

  @override
  Stream<int> checkedInAhead(Appointment appointment) {
    final dayStart = DateTime(
        appointment.start.year, appointment.start.month, appointment.start.day);
    return _db
        .collection('shops')
        .doc(appointment.shopId)
        .collection('barberQueue')
        .where('barberId', isEqualTo: appointment.barberId)
        .where('start', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
        .where('start', isLessThan: Timestamp.fromDate(appointment.start))
        .snapshots()
        .map((snapshot) => snapshot.size);
  }

  DocumentReference<Map<String, dynamic>> _slotRef(
          String shopId, String barberId, DateTime start) =>
      _db
          .collection('shops')
          .doc(shopId)
          .collection('barberSlots')
          .doc(barberId)
          .collection('slots')
          .doc('${start.millisecondsSinceEpoch ~/ 1000}');

  List<DateTime> _slotTimes(DateTime start, int minutes) => [
        for (var offset = 0; offset < minutes; offset += 30)
          start.add(Duration(minutes: offset)),
      ];

  @override
  Future<void> setStatus(String id, Status status) => _guard(() async {
        final appointmentRef = _db.collection('appointments').doc(id);
        if (!status.releasesSlot) {
          await appointmentRef.update({'status': status.name});
          return;
        }
        final snapshot = await appointmentRef.get();
        final data = snapshot.data();
        if (data == null) return;
        final batch = _db.batch()
          ..update(appointmentRef, {'status': status.name});
        if (data['usesSlotLocks'] == true &&
            data['shopId'] is String &&
            data['barberId'] is String &&
            data['start'] is Timestamp &&
            data['minutes'] is int) {
          for (final time in _slotTimes(
              (data['start'] as Timestamp).toDate(), data['minutes'] as int)) {
            batch.delete(_slotRef(
                data['shopId'] as String, data['barberId'] as String, time));
          }
        }
        await batch.commit();
      });

  @override
  Future<void> rateShop(Appointment appointment, int rating) =>
      _guard(() async {
        final account = _auth.currentUser;
        if (account == null || account.uid != appointment.customerId) {
          throw const AppException(ErrorCode.permissionDenied);
        }
        if (rating < 1 || rating > 5 || appointment.shopId.isEmpty) {
          throw const AppException(ErrorCode.invalidInput);
        }

        final appointmentRef =
            _db.collection('appointments').doc(appointment.id);
        final shopRef = _db.collection('shops').doc(appointment.shopId);
        final ratingRef = _db
            .collection('shops')
            .doc(appointment.shopId)
            .collection('ratings')
            .doc(appointment.id);
        await _db.runTransaction((transaction) async {
          final current = await transaction.get(appointmentRef);
          final shop = await transaction.get(shopRef);
          final existingRating = await transaction.get(ratingRef);
          final data = current.data();
          if (!current.exists ||
              !shop.exists ||
              data == null ||
              data['customerId'] != account.uid ||
              data['shopId'] != appointment.shopId ||
              data['status'] != Status.completed.name ||
              data['shopRating'] != null ||
              existingRating.exists) {
            throw const AppException(ErrorCode.permissionDenied);
          }
          final shopData = shop.data()!;
          final reviews =
              shopData['reviews'] is int ? shopData['reviews'] as int : 0;
          final ratingTotal = shopData['ratingTotal'] is num
              ? (shopData['ratingTotal'] as num).toDouble()
              : (shopData['rating'] is num
                      ? (shopData['rating'] as num).toDouble()
                      : 0) *
                  reviews;
          transaction.update(appointmentRef, {'shopRating': rating});
          transaction.set(ratingRef, {
            'rating': rating,
            'createdAt': FieldValue.serverTimestamp(),
          });
          transaction.update(shopRef, {
            'ratingTotal': ratingTotal + rating,
            'reviews': reviews + 1,
            'lastRatingAppointmentId': appointment.id,
          });
        }).timeout(const Duration(seconds: 15));
      });
}
