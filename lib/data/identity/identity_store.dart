import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/models/user.dart';

/// The stored profile of an account (`users/{uid}`).
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.shopId,
    this.languageCode,
    this.barberId,
    this.employeeType,
  });
  final String uid, name, email;
  final Role role;
  final String? shopId;
  final String? languageCode;
  final String? barberId;
  final String? employeeType;

  UserProfile copyWith({String? name, String? languageCode}) => UserProfile(
        uid: uid,
        name: name ?? this.name,
        email: email,
        role: role,
        shopId: shopId,
        languageCode: languageCode ?? this.languageCode,
        barberId: barberId,
        employeeType: employeeType,
      );
}

/// Seam over the identity data in Firestore (profiles, owner applications, shop provisioning),
/// so the logic above it is testable without Firebase. Implementations throw `AppException`.
///
/// Security note: this interface is NOT where authorization happens. The Firestore rules
/// (firestore.rules) decide who may do what; the store only maps those failures to
/// `ErrorCode.permissionDenied`.
abstract class IdentityStore {
  Future<UserProfile?> profile(String uid);

  /// Profile directory. Firestore rules restrict this to platform administrators.
  Future<List<UserProfile>> allProfiles();

  Future<String?> photoUrl(String uid);
  Future<void> updatePhotoUrl(String uid, String url);

  /// Updates only the profile name and language preference.
  Future<void> updateProfile({
    required String uid,
    required String name,
    required String languageCode,
  });

  /// Current employee membership details for the signed-in uid.
  Future<Map<String, String?>> employeeMembership(String uid, String shopId);

  /// Whether `platformAdmins/{uid}` exists. This record is the ONLY source of platform-admin
  /// privilege (it can be created only in the Firebase Console). `users.role` is just a hint.
  Future<bool> isPlatformAdmin(String uid);

  /// Creates `users/{uid}` as a CUSTOMER. There is no way to request another role here.
  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
    String? languageCode,
  });

  Future<OwnerApplication?> application(String uid);

  /// Creates a PENDING application. Throws `ErrorCode.alreadyApplied` if one exists.
  Future<void> submitApplication(OwnerApplication a);

  Future<List<OwnerApplication>> pendingApplications();

  /// Platform admin only (rules): one atomic batch that creates the public shop, its private
  /// profile, promotes the applicant to owner and marks the application approved. Returns the
  /// new shop id.
  Future<String> approveApplication(String uid, {required String reviewerUid});

  /// Platform admin only (rules): marks the application rejected.
  Future<void> rejectApplication(String uid, {required String reviewerUid});
}
