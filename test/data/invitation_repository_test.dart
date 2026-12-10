import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/data/memory/memory_identity_store.dart';
import 'package:gobarber/data/memory/memory_invitation_repository.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/models/user.dart';

Matcher failsWith(ErrorCode code) => throwsA(isA<AppException>().having((e) => e.code, 'code', code));

void main() {
  late MemoryIdentityStore identity;
  late MemoryInvitationRepository repo;
  var now = DateTime(2026, 11, 28, 12);

  setUp(() async {
    now = DateTime(2026, 11, 28, 12);
    identity = MemoryIdentityStore();
    repo = MemoryInvitationRepository(identity, clock: () => now);
    // An approved shop owned by 'owner1' (shop-1) and a plain customer who will be invited.
    identity.seedProfile(const UserProfile(uid: 'owner1', name: 'Owner', email: 'o@x.com', role: Role.customer));
    await identity.submitApplication(const OwnerApplication(
        uid: 'owner1', ownerName: 'Owner', email: 'o@x.com', shopName: 'Barber King', city: 'Tunis', phone: '20123456'));
    await identity.approveApplication('owner1', reviewerUid: 'ceo');
    identity.seedProfile(const UserProfile(uid: 'emp1', name: 'Emp', email: 'emp@x.com', role: Role.customer));
  });

  Future<EmployeeInvitation> inviteEmp([String email = 'emp@x.com']) async {
    await repo.invite(shopId: 'shop-1', email: email, ownerUid: 'owner1');
    return repo.invitations.last;
  }

  test('an owner can invite and list invitations, newest first', () async {
    await inviteEmp('a@x.com');
    await inviteEmp('b@x.com');
    expect((await repo.forShop('shop-1')).map((i) => i.email), ['b@x.com', 'a@x.com']);
    expect(await repo.forShop('other-shop'), isEmpty);
  });

  test('inviting into a shop that does not exist is refused', () async {
    await expectLater(repo.invite(shopId: 'nope', email: 'a@x.com', ownerUid: 'owner1'), failsWith(ErrorCode.permissionDenied));
  });

  test('the invitee sees usable invitations with the shop name (case-insensitive e-mail)', () async {
    await inviteEmp();
    final list = await repo.pendingFor('EMP@x.com');
    expect(list.single.shopName, 'Barber King');
    expect(await repo.pendingFor('someone@x.com'), isEmpty);
  });

  test('revoked and expired invitations are not offered', () async {
    final a = await inviteEmp('emp@x.com');
    await repo.revoke(shopId: 'shop-1', invitationId: a.id);
    expect(await repo.pendingFor('emp@x.com'), isEmpty);
    await inviteEmp('emp@x.com');
    now = now.add(EmployeeInvitation.validity + const Duration(minutes: 1));
    expect(await repo.pendingFor('emp@x.com'), isEmpty);
  });

  test('accepting promotes the customer to employee of that shop and uses the invitation', () async {
    final inv = await inviteEmp();
    await repo.accept(inv, uid: 'emp1', email: 'emp@x.com');
    expect(identity.profiles['emp1']!.role, Role.employee);
    expect(identity.profiles['emp1']!.shopId, 'shop-1');
    expect(identity.employees['shop-1']!['emp1'], 'active');
    expect(repo.invitations.single.status, InvitationStatus.accepted);
  });

  test('an invitation can be used only once', () async {
    final inv = await inviteEmp();
    await repo.accept(inv, uid: 'emp1', email: 'emp@x.com');
    await expectLater(repo.accept(inv, uid: 'emp1', email: 'emp@x.com'), failsWith(ErrorCode.invitationUnavailable));
  });

  test('only the addressed e-mail can accept', () async {
    final inv = await inviteEmp();
    await expectLater(repo.accept(inv, uid: 'emp1', email: 'other@x.com'), failsWith(ErrorCode.invitationUnavailable));
    expect(identity.profiles['emp1']!.role, Role.customer);
  });

  test('an expired invitation cannot be accepted', () async {
    final inv = await inviteEmp();
    now = now.add(EmployeeInvitation.validity);
    await expectLater(repo.accept(inv, uid: 'emp1', email: 'emp@x.com'), failsWith(ErrorCode.invitationUnavailable));
  });

  test('a revoked invitation cannot be accepted, and revocation is final', () async {
    final inv = await inviteEmp();
    await repo.revoke(shopId: 'shop-1', invitationId: inv.id);
    await expectLater(repo.accept(inv, uid: 'emp1', email: 'emp@x.com'), failsWith(ErrorCode.invitationUnavailable));
    await expectLater(repo.revoke(shopId: 'shop-1', invitationId: inv.id), failsWith(ErrorCode.permissionDenied));
  });

  test('an owner or an existing employee cannot be turned into an employee', () async {
    identity.seedProfile(const UserProfile(uid: 'own2', name: 'O2', email: 'o2@x.com', role: Role.owner, shopId: 'shop-9'));
    final inv = await inviteEmp('o2@x.com');
    await expectLater(repo.accept(inv, uid: 'own2', email: 'o2@x.com'), failsWith(ErrorCode.permissionDenied));
    expect(identity.profiles['own2']!.role, Role.owner);

    final inv2 = await inviteEmp();
    await repo.accept(inv2, uid: 'emp1', email: 'emp@x.com');
    final inv3 = await inviteEmp();
    await expectLater(repo.accept(inv3, uid: 'emp1', email: 'emp@x.com'), failsWith(ErrorCode.permissionDenied));
  });
}
