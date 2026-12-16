import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/data/memory/memory_identity_store.dart';
import 'package:gobarber/data/memory/memory_invitation_repository.dart';
import 'package:gobarber/data/repositories.dart';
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
    identity.seedProfile(const UserProfile(
        uid: 'owner1', name: 'Owner', email: 'o@x.com', role: Role.customer));
    await identity.submitApplication(const OwnerApplication(
        uid: 'owner1',
        ownerName: 'Owner',
        email: 'o@x.com',
        shopName: 'Barber King',
        city: 'Tunis',
        phone: '20123456'));
    await identity.approveApplication('owner1', reviewerUid: 'ceo');
    identity.seedProfile(const UserProfile(
        uid: 'emp1', name: 'Emp', email: 'emp@x.com', role: Role.customer));
    p = InvitationProvider(repo);
  });

  Future<bool> invite(String email) => p.invite(
      shopId: 'shop-1',
      email: email,
      ownerUid: 'owner1',
      ownerEmail: 'o@x.com',
      employeeType: EmployeeType.barber);

  test('invite trims and lower-cases the address, then reloads the list',
      () async {
    expect(await invite('  Emp@X.com '), isTrue);
    expect(p.shopInvitations.single.email, 'emp@x.com');
    expect(p.error, isNull);
  });

  test('owner-selected non-barber type is passed to the invitation repository',
      () async {
    expect(
        await p.invite(
          shopId: 'shop-1',
          email: 'emp@x.com',
          ownerUid: 'owner1',
          ownerEmail: 'o@x.com',
          employeeType: EmployeeType.nonBarber,
        ),
        isTrue);
    expect(repo.invitations.single.employeeType, EmployeeType.nonBarber);
  });

  test(
      'invalid addresses and inviting yourself are refused before reaching the repository',
      () async {
    expect(await invite('not-an-email'), isFalse);
    expect(p.error, ErrorCode.invalidEmail);
    expect(await invite('O@x.com'), isFalse);
    expect(p.error, ErrorCode.invalidInput);
    expect(repo.invitations, isEmpty);
  });

  test('revoke marks the invitation revoked and reloads', () async {
    await invite('emp@x.com');
    expect(
        await p.revoke(
            shopId: 'shop-1', invitationId: p.shopInvitations.single.id),
        isTrue);
    expect(p.shopInvitations.single.status, InvitationStatus.revoked);
  });

  test('the invitee loads and accepts; the invitation leaves the list',
      () async {
    await invite('emp@x.com');
    await p.loadIncoming('Emp@x.com');
    expect(p.incoming.single.shopName, 'Barber King');
    expect(await p.accept(p.incoming.single, uid: 'emp1', email: 'emp@x.com'),
        isTrue);
    expect(p.incoming, isEmpty);
    expect(identity.profiles['emp1']!.role, Role.employee);
  });

  test('a failed accept reports the error and reloads', () async {
    await invite('emp@x.com');
    await p.loadIncoming('emp@x.com');
    final inv = p.incoming.single;
    await repo.revoke(
        shopId: 'shop-1', invitationId: inv.id); // the owner revoked meanwhile
    expect(await p.accept(inv, uid: 'emp1', email: 'emp@x.com'), isFalse);
    expect(p.error, ErrorCode.invitationUnavailable);
    expect(p.incoming, isEmpty);
  });

  group('error preservation after a failed accept', () {
    late _CountingRepo counting;
    late InvitationProvider q;
    late EmployeeInvitation inv;

    // The invitee loads an invitation, then the owner revokes it before they tap "accept".
    setUp(() async {
      await invite('emp@x.com');
      counting = _CountingRepo(repo);
      q = InvitationProvider(counting);
      await q.loadIncoming('emp@x.com');
      inv = q.incoming.single;
      await repo.revoke(shopId: 'shop-1', invitationId: inv.id);
    });

    test('a refresh that FAILS does not overwrite the acceptance error',
        () async {
      counting.failPending = true;
      expect(await q.accept(inv, uid: 'emp1', email: 'emp@x.com'), isFalse);
      expect(q.error, ErrorCode.invitationUnavailable); // not ErrorCode.network
      expect(q.loading, isFalse);
      expect(q.busy, isFalse);
    });

    test('a normal successful load afterwards clears the stale error',
        () async {
      expect(await q.accept(inv, uid: 'emp1', email: 'emp@x.com'), isFalse);
      expect(q.error, ErrorCode.invitationUnavailable);
      await q.loadIncoming('emp@x.com');
      expect(q.error, isNull);
      expect(q.incoming, isEmpty);
    });

    test('reloads exactly once and the error is never cleared in between',
        () async {
      final seen = <ErrorCode?>[];
      q.addListener(() => seen.add(q.error));
      expect(counting.pendingCalls, 1); // the initial load only
      expect(await q.accept(inv, uid: 'emp1', email: 'emp@x.com'), isFalse);
      expect(counting.pendingCalls, 2); // exactly one reload after the failure
      final firstError = seen.indexWhere((e) => e != null);
      expect(firstError, isNonNegative);
      expect(
          seen
              .skip(firstError)
              .every((e) => e == ErrorCode.invitationUnavailable),
          isTrue);
      expect(q.loading, isFalse);
    });

    test('a successful accept does not reload at all', () async {
      // a fresh, still valid invitation for the same person
      await repo.invite(
          shopId: 'shop-1',
          email: 'emp@x.com',
          ownerUid: 'owner1',
          employeeType: EmployeeType.barber);
      await q.loadIncoming('emp@x.com');
      final fresh = q.incoming.single;
      final before = counting.pendingCalls;
      expect(await q.accept(fresh, uid: 'emp1', email: 'emp@x.com'), isTrue);
      expect(counting.pendingCalls, before);
      expect(q.error, isNull);
    });
  });

  test('a failed revoke keeps its error after the list is reloaded', () async {
    await invite('emp@x.com');
    final inv = p.shopInvitations.single;
    expect(await p.revoke(shopId: 'shop-1', invitationId: inv.id), isTrue);
    // Revoking an already revoked invitation is refused; the error must survive the reload.
    expect(await p.revoke(shopId: 'shop-1', invitationId: inv.id), isFalse);
    expect(p.error, ErrorCode.permissionDenied);
    expect(p.shopInvitations.single.status, InvitationStatus.revoked);
  });

  test('a successful action clears an earlier error', () async {
    expect(await invite('not-an-email'), isFalse);
    expect(p.error, ErrorCode.invalidEmail);
    expect(await invite('emp@x.com'), isTrue);
    expect(p.error, isNull);
  });

  test('a repository refusal when inviting is reported', () async {
    expect(
        await p.invite(
            shopId: 'nope',
            email: 'a@x.com',
            ownerUid: 'owner1',
            ownerEmail: 'o@x.com',
            employeeType: EmployeeType.barber),
        isFalse);
    expect(p.error, ErrorCode.permissionDenied);
  });
}

/// Delegates to the in-memory repository, counts refreshes and can make the refresh fail.
class _CountingRepo implements InvitationRepository {
  _CountingRepo(this._inner);
  final MemoryInvitationRepository _inner;
  bool failPending = false;
  int pendingCalls = 0;

  @override
  Future<List<EmployeeInvitation>> forShop(String shopId) =>
      _inner.forShop(shopId);

  @override
  Future<void> invite(
          {required String shopId,
          required String email,
          required String ownerUid,
          required EmployeeType employeeType}) =>
      _inner.invite(
          shopId: shopId,
          email: email,
          ownerUid: ownerUid,
          employeeType: employeeType);

  @override
  Future<void> revoke({required String shopId, required String invitationId}) =>
      _inner.revoke(shopId: shopId, invitationId: invitationId);

  @override
  Future<List<EmployeeInvitation>> pendingFor(String email) async {
    pendingCalls++;
    if (failPending) throw const AppException(ErrorCode.network);
    return _inner.pendingFor(email);
  }

  @override
  Future<EmployeeInvitation?> acceptedForEmployee(
          {required String uid, required String shopId}) =>
      _inner.acceptedForEmployee(uid: uid, shopId: shopId);

  @override
  Stream<List<EmployeeInvitation>> watchAcceptedBarbers(String shopId) =>
      _inner.watchAcceptedBarbers(shopId);

  @override
  Future<void> accept(EmployeeInvitation invitation,
          {required String uid, required String email}) =>
      _inner.accept(invitation, uid: uid, email: email);
}
