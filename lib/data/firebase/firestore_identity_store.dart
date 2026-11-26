import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/models/user.dart';

/// Firestore implementation of [IdentityStore]. Collections:
///   users/{uid}               profile + role (role is only ever changed by the approval batch)
///   ownerApplications/{uid}   one application per account
///   shops/{shopId}            created at approval (full shop management arrives in Phase 4)
/// Authorization lives in firestore.rules; this class only reads/writes and maps errors.
class FirestoreIdentityStore implements IdentityStore {
  FirestoreIdentityStore([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection('users').doc(uid);
  DocumentReference<Map<String, dynamic>> _app(String uid) => _db.collection('ownerApplications').doc(uid);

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
  Future<UserProfile?> profile(String uid) => _guard(() async {
        final s = await _user(uid).get();
        final m = s.data();
        if (m == null) return null;
        return UserProfile(
          uid: uid,
          name: (m['name'] as String?) ?? '',
          email: (m['email'] as String?) ?? '',
          role: roleFromWire(m['role']),
          shopId: m['shopId'] as String?,
          languageCode: m['languageCode'] as String?,
        );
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
          if ((await tx.get(ref)).exists) throw const AppException(ErrorCode.alreadyApplied);
          tx.set(ref, {...a.toSubmitMap(), 'createdAt': FieldValue.serverTimestamp()});
        });
      });

  @override
  Future<List<OwnerApplication>> pendingApplications() => _guard(() async {
        final q = await _db
            .collection('ownerApplications')
            .where('status', isEqualTo: ApplicationStatus.pending.name)
            .get();
        return [for (final d in q.docs) OwnerApplication.fromMap(d.id, d.data())];
      });

  @override
  Future<String> approveApplication(String uid, {required String reviewerUid}) => _guard(() async {
        final shop = _db.collection('shops').doc();
        final appSnap = await _app(uid).get();
        final a = appSnap.data();
        if (a == null || a['status'] != ApplicationStatus.pending.name) {
          throw const AppException(ErrorCode.permissionDenied);
        }
        // One atomic batch: either the shop exists, the user is an owner AND the application is
        // approved, or nothing changed. The rules check all three writes belong together.
        final batch = _db.batch()
          ..set(shop, {
            'name': a['shopName'],
            'city': a['city'],
            'phone': a['phone'],
            'ownerId': uid,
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
  Future<void> rejectApplication(String uid, {required String reviewerUid}) => _guard(() => _app(uid).update({
        'status': ApplicationStatus.rejected.name,
        'reviewedBy': reviewerUid,
        'reviewedAt': FieldValue.serverTimestamp(),
      }));
}
