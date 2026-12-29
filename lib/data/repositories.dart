import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/models/portfolio_photo.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/data/identity/identity_store.dart';

/// Repository interfaces: the UI and Providers depend only on these, so the in-memory
/// demo implementation can be replaced by Firebase (Phase 2/3) without touching screens.
/// Implementations throw `AppException` on expected failures.
abstract class AuthRepository {
  /// Emits the current user (or null) first, then every change. Used for session restore.
  Stream<AppUser?> authStateChanges();
  Future<AppUser> signIn(String email, String password);

  /// Creates a CUSTOMER account. Nobody can register as owner/employee/platformAdmin here.
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    String? languageCode,
  });

  /// Creates a CUSTOMER account and files a shop-owner application for it. The account only
  /// becomes an owner after a platform admin approves the application (see
  /// [OwnerApplicationRepository]); until then the user is a customer with a pending application.
  Future<AppUser> registerOwner({
    required String ownerName,
    required String email,
    required String password,
    required String shopName,
    required String city,
    required String phone,
    String? languageCode,
  });
  Future<void> sendPasswordReset(String email, {String? languageCode});
  Future<void> sendEmailVerification({String? languageCode});
  Future<AppUser?> reloadUser();
  Future<void> signOut();
}

abstract class CatalogRepository {
  Future<List<Barber>> barbers({String? shopId});
  Future<List<Service>> services({String? shopId});
  Future<Barber> addBarber({
    required String name,
    required String email,
    required String specialty,
    required String shop,
    String? shopId,
  });
  Future<void> updateBarber({
    required String id,
    required String name,
    required String specialty,
    required String shopId,
  });
  Future<void> updateBarberDayOff({
    required String id,
    required int dayOff,
    required String shopId,
  });
  Future<void> removeBarber(String id, {String? shopId});

  /// Creates the missing barber cards for accepted barbers. A barber who already has a
  /// card, even a removed one, is skipped. Returns true when a card was created.
  Future<bool> syncAcceptedBarbers({
    required String shopId,
    required List<EmployeeInvitation> accepted,
    required String specialty,
  });
  Future<Service> addService(
      {required String name,
      required int minutes,
      required int priceMillimes,
      String? shopId});
  Future<void> updateService({
    required String id,
    required String name,
    required int minutes,
    required int priceMillimes,
    required String shopId,
  });
  Future<void> removeService(String id, {String? shopId});
}

/// Public marketplace shops. Implementations must only return active, discoverable shops.
abstract class ShopRepository {
  Future<List<Shop>> activeShops();

  /// Returns the public shop only while it remains active and discoverable.
  Future<Shop?> activeShop(String shopId);

  /// Reads a shop owned by the signed-in user, including suspended shops.
  Future<Shop?> ownerShop(String shopId);

  /// Updates the public salon identity fields already permitted by Firestore.
  Future<void> updateIdentity({
    required String shopId,
    required String name,
    required String city,
  }) =>
      Future.error(const AppException(ErrorCode.unavailable));

  /// Replaces the public shop gallery URLs after owner validation.
  Future<void> updatePhotos({
    required String shopId,
    required List<String> photoUrls,
  }) =>
      Future.error(const AppException(ErrorCode.unavailable));

  /// Updates the public address and map pin. Firestore rules enforce ownership.
  Future<void> updateLocation({
    required String shopId,
    required String address,
    required double latitude,
    required double longitude,
  });

  Future<void> updateSchedule({
    required String shopId,
    required int openMinutes,
    required int closeMinutes,
    required int dayOff,
    required DayOffPolicy dayOffPolicy,
  }) =>
      Future.error(const AppException(ErrorCode.unavailable));
}

abstract class AppointmentRepository {
  /// Returns only data for the authenticated application's verified role/context.
  Future<List<Appointment>> allFor(AppUser user);

  /// Emits the current role-scoped appointments and subsequent changes.
  Stream<List<Appointment>> watchFor(AppUser user) =>
      Stream.fromFuture(allFor(user));

  /// Throws AppException(ErrorCode.slotTaken) when the slot overlaps another appointment.
  Future<Appointment> book(Appointment draft);

  /// Public, customer-safe occupancy markers for one barber and calendar day.
  Future<List<DateTime>> reservedSlotStarts(Barber barber, DateTime day);

  /// Count of customers who have checked in before this appointment's start.
  Stream<int> checkedInAhead(Appointment appointment);
  Future<void> setStatus(String id, Status status);
  Future<void> rateShop(Appointment appointment, int rating);
}

/// Platform-admin side of owner provisioning. Authorization is enforced by Firestore rules,
/// not by this interface.
abstract class OwnerApplicationRepository {
  Future<List<OwnerApplication>> pending();

  /// Approving creates the shop and promotes the applicant to owner atomically.
  Future<void> review(String uid,
      {required bool approve, required String reviewerUid});
}

abstract class UserProfileRepository {
  /// Lists profiles for the platform-admin user directory.
  Future<List<UserProfile>> allUsers();
  Future<String?> photoUrl(String uid);
  Future<void> updatePhotoUrl(String uid, String url);

  /// Updates only the name and language preference. Authorization is enforced by Firestore.
  Future<void> updateProfile({
    required String uid,
    required String name,
    required String languageCode,
  });
}

/// Employee invitations (Phase 2.6). Authorization is enforced by Firestore rules, not here.
abstract class InvitationRepository {
  /// Owner: invitations of their shop (newest first).
  Future<List<EmployeeInvitation>> forShop(String shopId);

  /// Owner: invites [email] (already validated and lower-cased by the caller).
  Future<void> invite(
      {required String shopId,
      required String email,
      required String ownerUid,
      required EmployeeType employeeType});

  /// Owner: revokes a pending invitation. Final.
  Future<void> revoke({required String shopId, required String invitationId});

  /// Invitee: usable (pending, not expired) invitations addressed to [email].
  Future<List<EmployeeInvitation>> pendingFor(String email);

  /// Employee: the invitation linked by the employee's verified active membership.
  Future<EmployeeInvitation?> acceptedForEmployee(
      {required String uid, required String shopId});

  /// Invitee: accepts atomically (invitation, membership, user promotion). Throws
  /// `ErrorCode.invitationUnavailable` if it is no longer usable.
  Future<void> accept(EmployeeInvitation invitation,
      {required String uid, required String email});

  /// Owner: live accepted barber invitations, validated against active memberships.
  Stream<List<EmployeeInvitation>> watchAcceptedBarbers(String shopId);
}

/// Public photos of a barber's work. Writes are limited to the barber's own card by rules.
abstract class PortfolioRepository {
  /// The active barber card linked to [uid] in [shopId], or null when there is none.
  Future<String?> barberIdFor({required String shopId, required String uid});

  /// Newest first.
  Future<List<PortfolioPhoto>> photos(
      {required String shopId, required String barberId});
  Future<void> add({
    required String shopId,
    required String barberId,
    required String imageUrl,
    required String title,
    required PortfolioCategory category,
    int? minutes,
  });
  Future<void> remove(
      {required String shopId,
      required String barberId,
      required String photoId});
}
