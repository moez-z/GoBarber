import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/identity/store_owner_application_repository.dart';
import 'package:gobarber/data/memory/memory_identity_store.dart';
import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/owner_application_provider.dart';

void main() {
  late MemoryIdentityStore store;
  late OwnerApplicationProvider p;

  setUp(() async {
    store = MemoryIdentityStore();
    for (final id in ['a', 'b']) {
      store.seedProfile(UserProfile(
          uid: id, name: 'User $id', email: '$id@x.com', role: Role.customer));
      await store.submitApplication(OwnerApplication(
          uid: id,
          ownerName: 'User $id',
          email: '$id@x.com',
          shopName: 'Shop $id',
          city: 'Tunis',
          phone: '20123456'));
    }
    p = OwnerApplicationProvider(StoreOwnerApplicationRepository(store));
  });

  test('load lists the pending applications', () async {
    expect(p.loaded, isFalse);
    await p.load();
    expect(p.loaded, isTrue);
    expect(p.pending.map((a) => a.uid), ['a', 'b']);
    expect(p.error, isNull);
  });

  test('approving removes the application from the queue and creates the owner',
      () async {
    await p.load();
    expect(await p.review('a', approve: true, reviewerUid: 'ceo'), isTrue);
    expect(p.pending.map((a) => a.uid), ['b']);
    expect(store.profiles['a']!.role, Role.owner);
  });

  test('rejecting removes it without creating a shop', () async {
    await p.load();
    expect(await p.review('b', approve: false, reviewerUid: 'ceo'), isTrue);
    expect(p.pending.map((a) => a.uid), ['a']);
    expect(store.shops, isEmpty);
  });

  test('a failed review reports the error and keeps the list in sync',
      () async {
    await p.load();
    await store.approveApplication('a',
        reviewerUid: 'other-admin'); // another admin got there first
    expect(await p.review('a', approve: true, reviewerUid: 'ceo'), isFalse);
    expect(p.error, ErrorCode.permissionDenied);
    expect(p.pending.map((a) => a.uid), ['b']);
  });

  test('load failures are reported', () async {
    store.offline = true;
    await p.load();
    expect(p.error, ErrorCode.network);
    expect(p.loaded, isFalse);
  });
}
