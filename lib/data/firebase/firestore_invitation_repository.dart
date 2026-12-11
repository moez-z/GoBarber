import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/firebase/firestore_identity_store.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/models/user.dart';

/// Firestore implementation of [InvitationRepository]:
///   shops/{shopId}/invitations/{id}   email, status, createdBy, createdAt (server time)
///   shops/{shopId}/employees/{uid}    membership created by the acceptance batch
/// All authorization lives in firestore.rules; this class only reads/writes and maps errors.
class FirestoreInvitationRepository implements InvitationRepository {
  FirestoreInvitationRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _invites(String shopId) =>
      _db.collection('shops').doc(shopId).collection('invitations');

  Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on TimeoutException {
      throw const AppException(ErrorCode.network);
    } on FirebaseException catch (e) {
      throw AppException(FirestoreIdentityStore.mapCode(e.code));
    }
  }

  EmployeeInvitation _from(String shopId, String id, Map<String, dynamic> m, {String shopName = ''}) {
    final createdAt = m['createdAt'];
    return EmployeeInvitation(
      id: id,
      shopId: shopId,
      email: m['email'] is String ? m['email'] as String : '',
      status: invitationStatusFromWire(m['status']) ?? InvitationStatus.pending,
      // createdAt is null only in the instant after our own write, before the server answers.
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
      shopName: shopName,
        barberId: m['barberId'] is String ? m['barberId'] as String : null,
    );
  }

  @override
  Future<List<EmployeeInvitation>> forShop(String shopId) => _guard(() async {
        final q = await _invites(shopId).orderBy('createdAt', descending: true).get();
        return [for (final d in q.docs) _from(shopId, d.id, d.data())];
      });

  @override
  Future<void> invite({required String shopId, required String email, required String ownerUid}) =>
      _guard(() async {
        final normalizedEmail = email.trim().toLowerCase();
        final staff = await _db
            .collection('shops')
            .doc(shopId)
            .collection('privateStaff')
            .where('email', isEqualTo: normalizedEmail)
            .limit(1)
            .get()
            .timeout(const Duration(seconds: 15));
        final data = <String, dynamic>{
            'shopId': shopId,
            'email': normalizedEmail,
            'role': Role.employee.name,
            'status': InvitationStatus.pending.name,
            'createdBy': ownerUid,
            'createdAt': FieldValue.serverTimestamp(),
        };
        if (staff.docs.isNotEmpty) data['barberId'] = staff.docs.first.id;
        await _invites(shopId).doc().set(data);
      });

  @override
  Future<void> revoke({required String shopId, required String invitationId}) =>
      _guard(() => _invites(shopId).doc(invitationId).update({
            'status': InvitationStatus.revoked.name,
            'revokedAt': FieldValue.serverTimestamp(),
          }));

  @override
  Future<List<EmployeeInvitation>> pendingFor(String email) => _guard(() async {
        // Collection-group query: needs the index override in firestore.indexes.json.
        final q = await _db
            .collectionGroup('invitations')
            .where('email', isEqualTo: email.toLowerCase())
            .where('status', isEqualTo: InvitationStatus.pending.name)
            .get()
            .timeout(const Duration(seconds: 15));
        final now = DateTime.now();
        final result = <EmployeeInvitation>[];
        for (final d in q.docs) {
          // A collection-group query matches every collection named "invitations", including
          // unexpected or future paths. Only shops/{shopId}/invitations/{id} is a valid invite.
          final path = d.reference.path.split('/');
          if (path.length != 4 || path[0] != 'shops' || path[2] != 'invitations') continue;
          final shopId = path[1];
          var inv = _from(shopId, d.id, d.data());
          if (!inv.isUsable(now)) continue;
          try {
            final shop = await _db
                .collection('shops')
                .doc(shopId)
                .get() // public while the shop is active
                .timeout(const Duration(seconds: 15));
            inv = inv.copyWith(shopName: (shop.data()?['name'] as String?) ?? '');
          } on FirebaseException {
            // A suspended shop is not readable by the invitee: show the invitation without a name.
          }
          result.add(inv);
        }
        return result;
      });

  @override
  Future<void> accept(EmployeeInvitation invitation, {required String uid, required String email}) =>
      _guard(() async {
        if (!invitation.isUsable(DateTime.now())) {
          throw const AppException(ErrorCode.invitationUnavailable);
        }
        final shopId = invitation.shopId;
        final membership = <String, dynamic>{
          'userId': uid,
          'status': 'active',
          'invitationId': invitation.id,
          'createdAt': FieldValue.serverTimestamp(),
        };
        final userUpdate = <String, dynamic>{'role': Role.employee.name, 'shopId': shopId};
        if (invitation.barberId != null) {
          membership['barberId'] = invitation.barberId;
          userUpdate['barberId'] = invitation.barberId;
        }
        // ONE atomic batch of three writes. firestore.rules checks each write against the
        // post-batch state of the others (same invitation, shop, user and verified e-mail).
        final batch = _db.batch()
          ..set(_db.collection('shops').doc(shopId).collection('employees').doc(uid), membership)
          ..update(_db.collection('users').doc(uid), userUpdate)
          ..update(_invites(shopId).doc(invitation.id), {
            'status': InvitationStatus.accepted.name,
            'acceptedBy': uid,
            'acceptedAt': FieldValue.serverTimestamp(),
          });
        await batch.commit();
      });
}
