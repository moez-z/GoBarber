import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/appointment_query.dart';
import 'package:gobarber/data/firebase/firestore_identity_store.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/user.dart';

/// Reads only appointments the signed-in role may query. Booking creation is intentionally denied
/// until an atomic reservation design is implemented and emulator-tested.
class FirestoreAppointmentRepository implements AppointmentRepository {
  FirestoreAppointmentRepository({FirebaseFirestore? db, FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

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

  @override
  Future<List<Appointment>> allFor(AppUser user) => _guard(() async {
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
        final snapshot = await query.orderBy('start').get().timeout(const Duration(seconds: 15));
        return [
          for (final doc in snapshot.docs)
            if (_isAppointment(doc.data())) _from(doc.id, doc.data()),
        ];
      });

  Future<bool> _isPlatformAdmin(String uid) async =>
      (await _db.collection('platformAdmins').doc(uid).get().timeout(const Duration(seconds: 15))).exists;

  bool _isAppointment(Map<String, dynamic> d) =>
      d['customerId'] is String &&
      d['shopId'] is String &&
      d['barberId'] is String &&
      d['serviceId'] is String &&
      d['start'] is Timestamp &&
      d['minutes'] is int &&
      d['priceMillimes'] is int;

  Appointment _from(String id, Map<String, dynamic> d) {
    final status = Status.values.where((s) => s.name == d['status']).firstOrNull ?? Status.confirmed;
    return Appointment(
      id: id,
      customerId: d['customerId'] as String,
      customerName: d['customerName'] is String ? d['customerName'] as String : '',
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
    );
  }

  @override
  Future<Appointment> book(Appointment draft) async =>
      throw const AppException(ErrorCode.unavailable);

  @override
  Future<void> setStatus(String id, Status status) => _guard(() async {
        await _db.collection('appointments').doc(id).update({'status': status.name});
      });
}
