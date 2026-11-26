import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/models/user.dart';

/// In-memory [IdentityStore] for tests and demo mode. Models the same data invariants the
/// Firestore rules enforce (customers only on creation, one application per account,
/// only pending applications can be reviewed).
class MemoryIdentityStore implements IdentityStore {
  final profiles = <String, UserProfile>{};
  final applications = <String, OwnerApplication>{};
  final shops = <String, OwnerApplication>{}; // shopId -> the approved application
  int _shopSeq = 0;

  /// Simulates a Firestore outage.
  bool offline = false;

  void _check() {
    if (offline) throw const AppException(ErrorCode.network);
  }

  /// Test helper: how the CEO account is bootstrapped in the Firebase console.
  void seedProfile(UserProfile p) => profiles[p.uid] = p;

  @override
  Future<UserProfile?> profile(String uid) async {
    _check();
    return profiles[uid];
  }

  @override
  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
    String? languageCode,
  }) async {
    _check();
    if (profiles.containsKey(uid)) return; // never overwrite (and never downgrade) a profile
    profiles[uid] = UserProfile(
        uid: uid, name: name, email: email.toLowerCase(), role: Role.customer, languageCode: languageCode);
  }

  @override
  Future<OwnerApplication?> application(String uid) async {
    _check();
    return applications[uid];
  }

  @override
  Future<void> submitApplication(OwnerApplication a) async {
    _check();
    if (applications.containsKey(a.uid)) throw const AppException(ErrorCode.alreadyApplied);
    applications[a.uid] = a.copyWith(status: ApplicationStatus.pending);
  }

  @override
  Future<List<OwnerApplication>> pendingApplications() async {
    _check();
    return applications.values.where((a) => a.status == ApplicationStatus.pending).toList();
  }

  @override
  Future<String> approveApplication(String uid, {required String reviewerUid}) async {
    _check();
    final a = applications[uid];
    final p = profiles[uid];
    if (a == null || a.status != ApplicationStatus.pending || p == null || p.role != Role.customer) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    final shopId = 'shop-${++_shopSeq}';
    final approved = a.copyWith(status: ApplicationStatus.approved, shopId: shopId);
    shops[shopId] = approved;
    applications[uid] = approved;
    profiles[uid] = UserProfile(
        uid: p.uid, name: p.name, email: p.email, role: Role.owner, shopId: shopId, languageCode: p.languageCode);
    return shopId;
  }

  @override
  Future<void> rejectApplication(String uid, {required String reviewerUid}) async {
    _check();
    final a = applications[uid];
    if (a == null || a.status != ApplicationStatus.pending) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    applications[uid] = a.copyWith(status: ApplicationStatus.rejected);
  }
}
