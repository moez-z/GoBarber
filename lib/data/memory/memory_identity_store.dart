import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/models/user.dart';

/// In-memory [IdentityStore] for tests and demo mode. Models the same data invariants the
/// Firestore rules enforce (customers only on creation, one application per account,
/// only pending applications can be reviewed).
class MemoryIdentityStore implements IdentityStore {
  final Map<String, String> _photoUrls = {};

  @override
  Future<String?> photoUrl(String uid) async => _photoUrls[uid];

  @override
  Future<void> updatePhotoUrl(String uid, String url) async {
    _photoUrls[uid] = url;
  }

  final profiles = <String, UserProfile>{};

  /// uids that have a `platformAdmins/{uid}` record (provisioned in the Firebase Console).
  final admins = <String>{};
  final applications = <String, OwnerApplication>{};
  final shops =
      <String, OwnerApplication>{}; // shopId -> the approved application

  /// shopId -> uid -> membership status (`shops/{shopId}/employees/{uid}`).
  final employees = <String, Map<String, String>>{};

  /// Mirrors the explicit type stored on each Firestore membership.
  final employeeTypes = <String, Map<String, String>>{};

  /// Invitation id linked to each accepted employee membership.
  final employeeInvitationIds = <String, Map<String, String>>{};
  final employeeBarberIds = <String, Map<String, String>>{};
  int _shopSeq = 0;

  /// Simulates a Firestore outage.
  bool offline = false;

  void _check() {
    if (offline) throw const AppException(ErrorCode.network);
  }

  void seedProfile(UserProfile p) => profiles[p.uid] = p;

  /// Mirrors the invitation-acceptance batch: membership + customer -> employee promotion.
  /// Refuses anyone who is not a plain customer (one shop per person).
  void promoteToEmployee(String uid, String shopId,
      {required EmployeeType employeeType, required String invitationId}) {
    final p = profiles[uid];
    if (p == null || p.role != Role.customer) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    employees.putIfAbsent(shopId, () => {})[uid] = 'active';
    employeeTypes.putIfAbsent(shopId, () => {})[uid] = employeeType.name;
    employeeInvitationIds.putIfAbsent(shopId, () => {})[uid] = invitationId;

    profiles[uid] = UserProfile(
        uid: p.uid,
        name: p.name,
        email: p.email,
        role: Role.employee,
        shopId: shopId,
        languageCode: p.languageCode,
        barberId: employeeBarberIds[shopId]?[uid],
        employeeType: employeeType.name);
  }

  /// Test helper: how the CEO is bootstrapped (a `platformAdmins/{uid}` document in the console).
  void seedAdmin(String uid) => admins.add(uid);

  @override
  Future<bool> isPlatformAdmin(String uid) async {
    _check();
    return admins.contains(uid);
  }

  @override
  Future<UserProfile?> profile(String uid) async {
    _check();
    return profiles[uid];
  }

  @override
  Future<List<UserProfile>> allProfiles() async {
    _check();
    return profiles.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  @override
  Future<void> updateProfile({
    required String uid,
    required String name,
    required String languageCode,
  }) async {
    _check();
    final profile = profiles[uid];
    if (profile == null) {
      throw const AppException(ErrorCode.profileMissing);
    }
    final trimmedName = name.trim();
    if (trimmedName.isEmpty ||
        trimmedName.length > 80 ||
        !const ['fr', 'ar'].contains(languageCode)) {
      throw const AppException(ErrorCode.invalidInput);
    }
    profiles[uid] = UserProfile(
      uid: profile.uid,
      name: trimmedName,
      email: profile.email,
      role: profile.role,
      shopId: profile.shopId,
      languageCode: languageCode,
      barberId: profile.barberId,
      employeeType: profile.employeeType,
    );
  }

  @override
  Future<Map<String, String?>> employeeMembership(
      String uid, String shopId) async {
    _check();
    return {
      'status': employees[shopId]?[uid],
      'employeeType': employeeTypes[shopId]?[uid],
      'barberId': employeeBarberIds[shopId]?[uid],
    };
  }

  @override
  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
    String? languageCode,
  }) async {
    _check();
    if (profiles.containsKey(uid)) {
      return; // never overwrite (and never downgrade) a profile
    }
    profiles[uid] = UserProfile(
        uid: uid,
        name: name,
        email: email.toLowerCase(),
        role: Role.customer,
        languageCode: languageCode);
  }

  @override
  Future<OwnerApplication?> application(String uid) async {
    _check();
    return applications[uid];
  }

  @override
  Future<void> submitApplication(OwnerApplication a) async {
    _check();
    if (applications.containsKey(a.uid)) {
      throw const AppException(ErrorCode.alreadyApplied);
    }
    applications[a.uid] = a.copyWith(status: ApplicationStatus.pending);
  }

  @override
  Future<List<OwnerApplication>> pendingApplications() async {
    _check();
    return applications.values
        .where((a) => a.status == ApplicationStatus.pending)
        .toList();
  }

  @override
  Future<String> approveApplication(String uid,
      {required String reviewerUid}) async {
    _check();
    final a = applications[uid];
    final p = profiles[uid];
    if (a == null ||
        a.status != ApplicationStatus.pending ||
        p == null ||
        p.role != Role.customer) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    final shopId = 'shop-${++_shopSeq}';
    final approved =
        a.copyWith(status: ApplicationStatus.approved, shopId: shopId);
    shops[shopId] = approved;
    applications[uid] = approved;
    profiles[uid] = UserProfile(
        uid: p.uid,
        name: p.name,
        email: p.email,
        role: Role.owner,
        shopId: shopId,
        languageCode: p.languageCode);
    return shopId;
  }

  @override
  Future<void> rejectApplication(String uid,
      {required String reviewerUid}) async {
    _check();
    final a = applications[uid];
    if (a == null || a.status != ApplicationStatus.pending) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    applications[uid] = a.copyWith(status: ApplicationStatus.rejected);
  }
}
