import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/owner_application.dart';

class StoreOwnerApplicationRepository implements OwnerApplicationRepository {
  StoreOwnerApplicationRepository(this._store);
  final IdentityStore _store;

  @override
  Future<List<OwnerApplication>> pending() => _store.pendingApplications();

  @override
  Future<void> review(String uid,
      {required bool approve, required String reviewerUid}) async {
    if (approve) {
      await _store.approveApplication(uid, reviewerUid: reviewerUid);
    } else {
      await _store.rejectApplication(uid, reviewerUid: reviewerUid);
    }
  }
}
