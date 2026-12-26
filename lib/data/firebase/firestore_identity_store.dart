import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/models/user.dart';

/// Firestore implementation of [IdentityStore]. Collections:
///   platformAdmins/{uid}      administrator record, console-only (the sole admin authority)
///   users/{uid}               profile + role/shopId hints (changed only by the approval batch)
///   ownerApplications/{uid}   one application per account; approved/rejected are terminal
///   shops/{shopId}            PUBLIC data: name, city, photos, address/map, status
///   shops/{shopId}/private/profile   ownerId, applicationUid, phone (owner + admin only)
/// Authorization lives in firestore.rules; this class only reads/writes and maps errors.
class FirestoreIdentityStore implements IdentityStore {
  FirestoreIdentityStore([FirebaseFirestore? db])
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  Future<String?> photoUrl(String uid) => _guard(() async {
        final s = await _user(uid).get();
        return s.data()?['photoUrl'] as String?;
      });

  @override
  Future<void> updatePhotoUrl(String uid, String url) => _guard(() async {
        final userRef = _user(uid);
        final userSnapshot = await userRef.get();
        final userData = userSnapshot.data();
        final batch = _db.batch()..update(userRef, {'photoUrl': url});

        final role = userData?['role'];
        final shopId = userData?['shopId'];
        if (role == 'owner' && shopId is String) {
          try {
            final shopRef = _db.collection('shops').doc(shopId);
            final shopSnapshot = await shopRef.get();
            if (shopSnapshot.data()?['status'] == 'active') {
              final barbers = await shopRef
                  .collection('barbers')
                  .where('employeeId', isEqualTo: uid)
                  .get();
              for (final barber in barbers.docs) {
                batch.update(barber.reference, {'photoUrl': url});
              }
            }
          } on FirebaseException catch (error) {
            // A suspended shop's employee cannot read its public catalog. Their own
            // private user photo still saves; they can re-save it after access is restored.
            if (error.code != 'permission-denied') rethrow;
          }
        }
        if (role == 'employee' && userData?['employeeType'] == 'barber' &&
            shopId is String) {
          final membership = await _db
              .collection('shops')
              .doc(shopId)
              .collection('employees')
              .doc(uid)
              .get();
          final invitationId = membership.data()?['invitationId'];
          if (invitationId is String && invitationId.isNotEmpty) {
            final invitation = await _db
                .collection('shops')
                .doc(shopId)
                .collection('invitations')
                .doc(invitationId)
                .get();
            final barberId = invitation.data()?['barberId'];
            if (barberId is String && barberId.isNotEmpty) {
              batch.update(
                  _db.collection('shops').doc(shopId).collection('barbers').doc(barberId),
                  {'photoUrl': url});
            }
          }
        }
        await batch.commit();
      });

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);
  DocumentReference<Map<String, dynamic>> _app(String uid) =>
      _db.collection('ownerApplications').doc(uid);

  static ErrorCode mapCode(String code) => switch (code) {
        'permission-denied' || 'unauthenticated' => ErrorCode.permissionDenied,
        'unavailable' || 'deadline-exceeded' => ErrorCode.network,
        'already-exists' => ErrorCode.alreadyApplied,
        _ => ErrorCode.unknown,
      };

  Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on FirebaseException catch (e) {
      throw AppException(mapCode(e.code));
    }
  }

  @override
  Future<bool> isPlatformAdmin(String uid) => _guard(() async {
        // Readable by the signed-in user for their own uid only; absent for everyone else.
        final s = await _db.collection('platformAdmins').doc(uid).get();
        return s.exists;
      });

  @override
  Future<UserProfile?> profile(String uid) => _guard(() async {
        final s = await _user(uid).get();
        final m = s.data();
        if (m == null) return null;
        return _profileFrom(uid, m);
      });

  UserProfile _profileFrom(String uid, Map<String, dynamic> m) {
    final wireRole = m['role'];
    final name = m['name'];
    final email = m['email'];
    if (wireRole is! String ||
        !Role.values.any((role) => role.name == wireRole) ||
        name is! String ||
        name.trim().isEmpty ||
        email is! String ||
        email.trim().isEmpty) {
      throw const AppException(ErrorCode.profileInvalid);
    }
    final role = roleFromWire(wireRole);
    final shopId = m['shopId'];
    if ((role == Role.owner || role == Role.employee) &&
        (shopId is! String || shopId.isEmpty)) {
      throw const AppException(ErrorCode.profileInvalid);
    }
    if (shopId != null && shopId is! String) {
      throw const AppException(ErrorCode.profileInvalid);
    }
    final languageCode = m['languageCode'];
    final barberId = m['barberId'];
    final employeeType = m['employeeType'];
    if ((languageCode != null && languageCode is! String) ||
        (barberId != null && barberId is! String) ||
        (employeeType != null && employeeType is! String)) {
      throw const AppException(ErrorCode.profileInvalid);
    }
    return UserProfile(
      uid: uid,
      name: name,
      email: email,
      role: role,
      shopId: shopId as String?,
      languageCode: languageCode as String?,
      barberId: barberId as String?,
      employeeType: employeeType as String?,
    );
  }

  @override
  Future<List<UserProfile>> allProfiles() => _guard(() async {
        final snapshot = await _db
            .collection('users')
            .get()
            .timeout(const Duration(seconds: 15));
        final profiles = [
          for (final doc in snapshot.docs) _profileFrom(doc.id, doc.data()),
        ];
        profiles.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return profiles;
      });

  @override
  Future<void> updateProfile({
    required String uid,
    required String name,
    required String languageCode,
  }) =>
      _guard(() async {
        final trimmedName = name.trim();
        if (trimmedName.isEmpty ||
            trimmedName.length > 80 ||
            !const ['fr', 'ar'].contains(languageCode)) {
          throw const AppException(ErrorCode.invalidInput);
        }
        await _user(uid).update({
          'name': trimmedName,
          'languageCode': languageCode,
        });
      });

  @override
  Future<Map<String, String?>> employeeMembership(String uid, String shopId) =>
      _guard(() async {
        final snapshot = await _db
            .collection('shops')
            .doc(shopId)
            .collection('employees')
            .doc(uid)
            .get();
        final data = snapshot.data();
        final invitationId = data?['invitationId'];
        if (invitationId is! String || invitationId.isEmpty) {
          return {
            'status': data?['status'] as String?,
            'employeeType': data?['employeeType'] as String?,
            'barberId': null,
          };
        }
        final invitation = await _db
            .collection('shops')
            .doc(shopId)
            .collection('invitations')
            .doc(invitationId)
            .get();
        return {
          'status': data?['status'] as String?,
          'employeeType': data?['employeeType'] as String?,
          'barberId': invitation.data()?['barberId'] as String?,
        };
      });

  @override
  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
    String? languageCode,
  }) =>
      _guard(() => _user(uid).set({
            'name': name,
            'email': email.toLowerCase(),
            'role': Role.customer.name,
            'shopId': null,
            'languageCode': languageCode,
            'createdAt': FieldValue.serverTimestamp(),
          }));

  @override
  Future<OwnerApplication?> application(String uid) => _guard(() async {
        final s = await _app(uid).get();
        final m = s.data();
        return m == null ? null : OwnerApplication.fromMap(uid, m);
      });

  @override
  Future<void> submitApplication(OwnerApplication a) => _guard(() async {
        // A transaction makes "create only if absent" explicit instead of silently overwriting
        // a previous (e.g. rejected) application. The rules also forbid updates by the applicant.
        await _db.runTransaction((tx) async {
          final ref = _app(a.uid);
          if ((await tx.get(ref)).exists) {
            throw const AppException(ErrorCode.alreadyApplied);
          }
          tx.set(ref,
              {...a.toSubmitMap(), 'createdAt': FieldValue.serverTimestamp()});
        });
      });

  @override
  Future<List<OwnerApplication>> pendingApplications() => _guard(() async {
        final q = await _db
            .collection('ownerApplications')
            .where('status', isEqualTo: ApplicationStatus.pending.name)
            .get();
        return [
          for (final d in q.docs) OwnerApplication.fromMap(d.id, d.data())
        ];
      });

  @override
  Future<String> approveApplication(String uid,
          {required String reviewerUid}) =>
      _guard(() async {
        final shop = _db.collection('shops').doc();
        final appSnap = await _app(uid).get();
        final a = appSnap.data();
        if (a == null || a['status'] != ApplicationStatus.pending.name) {
          throw const AppException(ErrorCode.permissionDenied);
        }
        // ONE atomic batch of four writes. firestore.rules checks each write against the
        // post-batch state of the others (same shopId, same applicant, same details), so the
        // batch commits only if all four are present and consistent.
        final batch = _db.batch()
          ..set(shop, {
            'name': a['shopName'],
            'city': a['city'],
            'status': 'active',
            'createdAt': FieldValue.serverTimestamp(),
          })
          ..set(shop.collection('private').doc('profile'), {
            'ownerId': uid,
            'applicationUid': uid,
            'phone': a['phone'],
            'createdAt': FieldValue.serverTimestamp(),
          })
          ..update(_user(uid), {'role': Role.owner.name, 'shopId': shop.id})
          ..update(_app(uid), {
            'status': ApplicationStatus.approved.name,
            'shopId': shop.id,
            'reviewedBy': reviewerUid,
            'reviewedAt': FieldValue.serverTimestamp(),
          });
        await batch.commit();
        return shop.id;
      });

  @override
  Future<void> rejectApplication(String uid, {required String reviewerUid}) =>
      _guard(() => _app(uid).update({
            'status': ApplicationStatus.rejected.name,
            'reviewedBy': reviewerUid,
            'reviewedAt': FieldValue.serverTimestamp(),
          }));
}
