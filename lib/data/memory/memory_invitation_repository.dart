import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/memory/memory_identity_store.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/employee_invitation.dart';

/// In-memory invitations for tests and demo mode. Models the invariants the Firestore rules
/// enforce: one use, 7-day window, only plain customers can become employees.
class MemoryInvitationRepository implements InvitationRepository {
  MemoryInvitationRepository(this._identity, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;
  final MemoryIdentityStore _identity;
  final DateTime Function() _now;
  final invitations = <EmployeeInvitation>[];
  int _seq = 0;

  @override
  Future<List<EmployeeInvitation>> forShop(String shopId) async =>
      invitations.where((i) => i.shopId == shopId).toList().reversed.toList();

  @override
  Future<void> invite({required String shopId, required String email, required String ownerUid}) async {
    if (!_identity.shops.containsKey(shopId)) throw const AppException(ErrorCode.permissionDenied);
    invitations.add(EmployeeInvitation(id: 'inv-${++_seq}', shopId: shopId, email: email, createdAt: _now()));
  }

  int _index(String shopId, String id) => invitations.indexWhere((i) => i.shopId == shopId && i.id == id);

  @override
  Future<void> revoke({required String shopId, required String invitationId}) async {
    final n = _index(shopId, invitationId);
    if (n < 0 || invitations[n].status != InvitationStatus.pending) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    invitations[n] = invitations[n].copyWith(status: InvitationStatus.revoked);
  }

  @override
  Future<List<EmployeeInvitation>> pendingFor(String email) async => [
        for (final i in invitations)
          if (i.email == email.toLowerCase() && i.isUsable(_now()))
            i.copyWith(shopName: _identity.shops[i.shopId]?.shopName ?? '')
      ];

  @override
  Future<void> accept(EmployeeInvitation invitation, {required String uid, required String email}) async {
    final n = _index(invitation.shopId, invitation.id);
    if (n < 0) throw const AppException(ErrorCode.invitationUnavailable);
    final inv = invitations[n];
    if (inv.email != email.toLowerCase() || !inv.isUsable(_now())) {
      throw const AppException(ErrorCode.invitationUnavailable);
    }
    _identity.promoteToEmployee(uid, inv.shopId, barberId: inv.barberId); // throws permissionDenied for owners/employees
    invitations[n] = inv.copyWith(status: InvitationStatus.accepted);
  }
}
