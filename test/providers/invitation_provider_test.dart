import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/data/memory/memory_identity_store.dart';
import 'package:gobarber/data/memory/memory_invitation_repository.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/invitation_provider.dart';

void main() {
  late MemoryIdentityStore identity;
  late MemoryInvitationRepository repo;
  late InvitationProvider p;

  setUp(() async {
    identity = MemoryIdentityStore();
    repo = MemoryInvitationRepository(identity);
    identity.seedProfile(const UserProfile(uid: 'owner1', name: 'Owner', email: 'o@x.com', role: Role.customer));
    await identity.submitApplication(const OwnerApplication(
        uid: 'owner1', ownerName: 'Owner', email: 'o@x.com', shopName: 'Barber King', city: 'Tunis', phone: '20123456'));
    await identity.approveApplication('owner1', reviewerUid: 'ceo');
    identity.seedProfile(const UserProfile(uid: 'emp1', name: 'Emp', email: 'emp@x.com', role: Role.customer));
    p = InvitationProvider(repo);
  });

  Future<bool> invite(String email) =>
      p.invite(shopId: 'shop-1', email: email, ownerUid: 'owner1', ownerEmail: 'o@x.com');

  test('invite trims and lower-cases the address, then reloads the list', () async {
    expect(await invite('  Emp@X.com '), isTrue);
    expect(p.shopInvitations.single.email, 'emp@x.com');
    expect(p.error, isNull);
  });

  test('invalid addresses and inviting yourself are refused before reaching the repository', () async {
    expect(await invite('not-an-email'), isFalse);
    expect(p.error, ErrorCode.invalidEmail);
    expect(await invite('O@x.com'), isFalse);
    expect(p.error, ErrorCode.invalidInput);
    expect(repo.invitations, isEmpty);
  });

  test('revoke marks the invitation revoked and reloads', () async {
    await invite('emp@x.com');
    expect(await p.revoke(shopId: 'shop-1', invitationId: p.shopInvitations.single.id), isTrue);
    expect(p.shopInvitations.single.status, InvitationStatus.revoked);
  });

  test('the invitee loads and accepts; the invitation leaves the list', () async {
    await invite('emp@x.com');
    await p.loadIncoming('Emp@x.com');
    expect(p.incoming.single.shopName, 'Barber King');
    expect(await p.accept(p.incoming.single, uid: 'emp1', email: 'emp@x.com'), isTrue);
    expect(p.incoming, isEmpty);
    expect(identity.profiles['emp1']!.role, Role.employee);
  });

  test('a failed accept reports the error and reloads', () async {
    await invite('emp@x.com');
    await p.loadIncoming('emp@x.com');
    final inv = p.incoming.single;
    await repo.revoke(shopId: 'shop-1', invitationId: inv.id); // the owner revoked meanwhile
    expect(await p.accept(inv, uid: 'emp1', email: 'emp@x.com'), isFalse);
    expect(p.error, ErrorCode.invitationUnavailable);
    expect(p.incoming, isEmpty);
  });

  test('a repository refusal when inviting is reported', () async {
    expect(await p.invite(shopId: 'nope', email: 'a@x.com', ownerUid: 'owner1', ownerEmail: 'o@x.com'), isFalse);
    expect(p.error, ErrorCode.permissionDenied);
  });
}
