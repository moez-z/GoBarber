import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/data/repositories.dart';

class StoreUserProfileRepository implements UserProfileRepository {
  StoreUserProfileRepository(this._store);

  final IdentityStore _store;

  @override
  Future<List<UserProfile>> allUsers() => _store.allProfiles();
  @override
  Future<String?> photoUrl(String uid) => _store.photoUrl(uid);

  @override
  Future<void> updatePhotoUrl(String uid, String url) =>
      _store.updatePhotoUrl(uid, url);

  @override
  Future<void> updateProfile({
    required String uid,
    required String name,
    required String languageCode,
  }) =>
      _store.updateProfile(
        uid: uid,
        name: name,
        languageCode: languageCode,
      );
}
