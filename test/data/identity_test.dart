import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/auth/backend_auth_repository.dart';
import 'package:gobarber/data/identity/store_owner_application_repository.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/data/memory/memory_identity_store.dart';
import 'package:gobarber/models/user.dart';
import '../support/fake_auth_backend.dart';

Matcher failsWith(ErrorCode code) =>
    throwsA(isA<AppException>().having((e) => e.code, 'code', code));

void main() {
  late FakeAuthBackend backend;
  late MemoryIdentityStore store;
  late BackendAuthRepository repo;
  late StoreOwnerApplicationRepository admin;

  setUp(() {
    backend = FakeAuthBackend();
    store = MemoryIdentityStore();
    repo = BackendAuthRepository(backend, store);
    admin = StoreOwnerApplicationRepository(store);
  });

  Future<AppUser> applyAs(String email, {String shop = 'Barber King'}) =>
      repo.registerOwner(
          ownerName: 'Salah Ben Ali',
          email: email,
          password: 'Passw0rd1',
          shopName: shop,
          city: 'Tunis',
          phone: '+216 20 123 456',
          languageCode: 'fr');

  group('profiles (2.3)', () {
    test('registering stores a CUSTOMER profile', () async {
      final u = await repo.register(
          name: 'Ali Ben',
          email: 'Ali@Example.com',
          password: 'Passw0rd1',
          languageCode: 'ar');
      final p = store.profiles[u.id]!;
      expect(p.role, Role.customer);
      expect(p.shopId, isNull);
      expect(p.email, 'ali@example.com');
      expect(p.languageCode, 'ar');
      expect(u.role, Role.customer);
      expect(u.languageCode, 'ar');
    });

    test('profile directory updates preserve account authority fields',
        () async {
      store.seedProfile(const UserProfile(
        uid: 'employee-1',
        name: 'Barber',
        email: 'barber@example.com',
        role: Role.employee,
        shopId: 'shop-1',
        languageCode: 'fr',
      ));

      final users = await store.allProfiles();
      expect(users.single.uid, 'employee-1');
      await store.updateProfile(
        uid: 'employee-1',
        name: 'Updated Barber',
        languageCode: 'ar',
      );

      final updated = store.profiles['employee-1']!;
      expect(updated.name, 'Updated Barber');
      expect(updated.languageCode, 'ar');
      expect(updated.email, 'barber@example.com');
      expect(updated.role, Role.employee);
      expect(updated.shopId, 'shop-1');
    });

    test('the role is read from the stored profile on sign-in', () async {
      backend.seed(
          email: 'boss@example.com', password: 'Passw0rd1', name: 'Boss');
      store.seedProfile(const UserProfile(
          uid: 'uid-1',
          name: 'The Owner',
          email: 'boss@example.com',
          role: Role.owner,
          shopId: 'shop-9'));
      final u = await repo.signIn('boss@example.com', 'Passw0rd1');
      expect(u.role, Role.owner);
      expect(u.shopId, 'shop-9');
      expect(u.name, 'The Owner');
    });

    test('employees resolve from their profiles', () async {
      backend.seed(email: 'emp@example.com', password: 'Passw0rd1');
      store.seedProfile(const UserProfile(
          uid: 'uid-1',
          name: 'Emp',
          email: 'emp@example.com',
          role: Role.employee,
          shopId: 'shop-9'));
      store.employees['shop-9'] = {'uid-1': 'active'};
      final u = await repo.signIn('emp@example.com', 'Passw0rd1');
      expect(u.role, Role.employee);
      expect(u.shopId, 'shop-9');
    });

    test('platform admin comes ONLY from the platformAdmins record', () async {
      backend.seed(email: 'ceo@example.com', password: 'Passw0rd1');
      store.seedAdmin('uid-1');
      // even when the users.role hint says customer, the record wins
      store.seedProfile(const UserProfile(
          uid: 'uid-1',
          name: 'CEO',
          email: 'ceo@example.com',
          role: Role.customer));
      final u = await repo.signIn('ceo@example.com', 'Passw0rd1');
      expect(u.role, Role.platformAdmin);
      expect(u.ownerApplication, isNull);
    });

    test(
        'an admin record without a users profile still resolves as platform admin',
        () async {
      backend.seed(email: 'ceo@example.com', password: 'Passw0rd1');
      store.seedAdmin('uid-1');
      final u = await repo.signIn('ceo@example.com', 'Passw0rd1');
      expect(u.role, Role.platformAdmin);
    });

    test(
        'users.role == platformAdmin WITHOUT a platformAdmins record grants nothing',
        () async {
      backend.seed(email: 'fake@example.com', password: 'Passw0rd1');
      store.seedProfile(const UserProfile(
          uid: 'uid-1',
          name: 'Fake',
          email: 'fake@example.com',
          role: Role.platformAdmin,
          shopId: 'shop-9'));
      final u = await repo.signIn('fake@example.com', 'Passw0rd1');
      expect(u.role, Role.customer);
      expect(u.shopId, isNull);
    });

    test(
        'if the admin record cannot be checked the identity load reports the network error',
        () async {
      backend.seed(email: 'ceo@example.com', password: 'Passw0rd1');
      store.seedAdmin('uid-1');
      store.offline = true;
      await expectLater(repo.signIn('ceo@example.com', 'Passw0rd1'),
          failsWith(ErrorCode.network));
    });

    test('sign-in heals an account that has no profile yet, as a customer',
        () async {
      backend.seed(
          email: 'old@example.com', password: 'Passw0rd1', name: 'Old');
      expect(store.profiles, isEmpty);
      final u = await repo.signIn('old@example.com', 'Passw0rd1');
      expect(u.role, Role.customer);
      expect(store.profiles['uid-1']!.role, Role.customer);
    });

    test('creating a profile never overwrites or downgrades an existing one',
        () async {
      store.seedProfile(const UserProfile(
          uid: 'u',
          name: 'Boss',
          email: 'b@x.com',
          role: Role.owner,
          shopId: 's1'));
      await store.createCustomerProfile(
          uid: 'u', name: 'Hacker', email: 'b@x.com');
      expect(store.profiles['u']!.role, Role.owner);
      expect(store.profiles['u']!.name, 'Boss');
    });

    test(
        'if the profile cannot be read the identity load reports the network error',
        () async {
      backend.seed(email: 'boss@example.com', password: 'Passw0rd1');
      store.seedProfile(const UserProfile(
          uid: 'uid-1',
          name: 'Boss',
          email: 'boss@example.com',
          role: Role.owner,
          shopId: 's'));
      store.offline = true;
      await expectLater(repo.signIn('boss@example.com', 'Passw0rd1'),
          failsWith(ErrorCode.network));
    });

    test('unknown role strings in the database become customer', () {
      expect(roleFromWire('superuser'), Role.customer);
      expect(roleFromWire(null), Role.customer);
      expect(roleFromWire('owner'), Role.owner);
    });

    test('without a store every account is a customer (previous behaviour)',
        () async {
      final plain = BackendAuthRepository(backend);
      backend.seed(email: 'a@example.com', password: 'Passw0rd1');
      expect((await plain.signIn('a@example.com', 'Passw0rd1')).role,
          Role.customer);
      await expectLater(
          plain.registerOwner(
              ownerName: 'Sam',
              email: 'b@example.com',
              password: 'Passw0rd1',
              shopName: 'Shop',
              city: 'Tunis',
              phone: '20123456'),
          failsWith(ErrorCode.unavailable));
    });
  });

  group('owner registration (2.4)', () {
    test('creates a customer with a PENDING application, never an owner',
        () async {
      final u = await applyAs('salah@example.com');
      expect(u.role, Role.customer);
      expect(u.ownerApplication, ApplicationStatus.pending);
      expect(u.shopId, isNull);
      final a = store.applications[u.id]!;
      expect(a.status, ApplicationStatus.pending);
      expect(a.shopName, 'Barber King');
      expect(a.phone, '+21620123456'); // separators removed
      expect(backend.verificationsSent, ['salah@example.com']);
      expect(store.shops, isEmpty);
    });

    test('invalid shop details are rejected before any account is created',
        () async {
      await expectLater(applyAs('a@example.com', shop: 'X'),
          failsWith(ErrorCode.invalidInput));
      await expectLater(applyAs('a@example.com', shop: 'S' * 81),
          failsWith(ErrorCode.invalidInput));
      await expectLater(
          repo.registerOwner(
              ownerName: 'Sam',
              email: 'a@example.com',
              password: 'Passw0rd1',
              shopName: 'Shop',
              city: 'Tunis',
              phone: '12'),
          failsWith(ErrorCode.invalidInput));
      expect(backend.accountCount, 0);
    });

    test('the pending status survives a restart (read back from the store)',
        () async {
      await applyAs('salah@example.com');
      final restarted = BackendAuthRepository(backend, store);
      final u = await restarted.authStateChanges().first;
      expect(u?.ownerApplication, ApplicationStatus.pending);
      expect(u?.role, Role.customer);
    });

    test('a second application for the same account is refused', () async {
      final u = await applyAs('salah@example.com');
      await expectLater(store.submitApplication(store.applications[u.id]!),
          failsWith(ErrorCode.alreadyApplied));
    });
  });

  group('provisioning (2.4)', () {
    test('approval creates the shop and promotes the applicant to owner',
        () async {
      final applicant = await applyAs('salah@example.com');
      expect((await admin.pending()).map((a) => a.uid), [applicant.id]);

      await admin.review(applicant.id, approve: true, reviewerUid: 'ceo');

      expect(await admin.pending(), isEmpty);
      final p = store.profiles[applicant.id]!;
      expect(p.role, Role.owner);
      expect(p.shopId, isNotNull);
      expect(store.shops[p.shopId]!.shopName, 'Barber King');
      expect(store.applications[applicant.id]!.shopId, p.shopId);

      final refreshed = (await repo
          .reloadUser())!; // what the status screen's refresh button does
      expect(refreshed.role, Role.owner);
      expect(refreshed.shopId, p.shopId);
      expect(refreshed.ownerApplication, isNull);
    });

    test(
        'rejection keeps the applicant a customer and shows the rejected status',
        () async {
      final applicant = await applyAs('salah@example.com');
      await admin.review(applicant.id, approve: false, reviewerUid: 'ceo');
      final u = (await repo.reloadUser())!;
      expect(u.role, Role.customer);
      expect(u.ownerApplication, ApplicationStatus.rejected);
      expect(store.shops, isEmpty);
    });

    test('an application can only be reviewed once', () async {
      final applicant = await applyAs('salah@example.com');
      await admin.review(applicant.id, approve: true, reviewerUid: 'ceo');
      await expectLater(
          admin.review(applicant.id, approve: true, reviewerUid: 'ceo'),
          failsWith(ErrorCode.permissionDenied));
      await expectLater(
          admin.review(applicant.id, approve: false, reviewerUid: 'ceo'),
          failsWith(ErrorCode.permissionDenied));
      expect(store.shops.length, 1);
    });

    test('reviewing an unknown application is refused', () async {
      await expectLater(
          admin.review('nobody', approve: true, reviewerUid: 'ceo'),
          failsWith(ErrorCode.permissionDenied));
    });
  });
}
