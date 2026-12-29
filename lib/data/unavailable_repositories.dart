import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/models/portfolio_photo.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/data/identity/identity_store.dart';

/// Explicit production-mode failure when Firebase did not initialize. It never returns demo data.
Never _unavailable() => throw const AppException(ErrorCode.unavailable);

class UnavailableAuthRepository implements AuthRepository {
  const UnavailableAuthRepository();
  @override
  Stream<AppUser?> authStateChanges() => Stream<AppUser?>.value(null);
  @override
  Future<AppUser> signIn(String email, String password) async => _unavailable();
  @override
  Future<AppUser> register(
          {required String name,
          required String email,
          required String password,
          String? languageCode}) async =>
      _unavailable();
  @override
  Future<AppUser> registerOwner(
          {required String ownerName,
          required String email,
          required String password,
          required String shopName,
          required String city,
          required String phone,
          String? languageCode}) async =>
      _unavailable();
  @override
  Future<void> sendPasswordReset(String email, {String? languageCode}) async =>
      _unavailable();
  @override
  Future<void> sendEmailVerification({String? languageCode}) async =>
      _unavailable();
  @override
  Future<AppUser?> reloadUser() async => _unavailable();
  @override
  Future<void> signOut() async {}
}

class UnavailableCatalogRepository implements CatalogRepository {
  const UnavailableCatalogRepository();
  @override
  Future<List<Barber>> barbers({String? shopId}) async => _unavailable();
  @override
  Future<List<Service>> services({String? shopId}) async => _unavailable();
  @override
  Future<Barber> addBarber(
          {required String name,
          required String email,
          required String specialty,
          required String shop,
          String? shopId}) async =>
      _unavailable();
  @override
  Future<void> removeBarber(String id, {String? shopId}) async =>
      _unavailable();
  @override
  Future<void> updateBarber({
    required String id,
    required String name,
    required String specialty,
    required String shopId,
  }) async =>
      _unavailable();
  @override
  Future<void> updateBarberDayOff({
    required String id,
    required int dayOff,
    required String shopId,
  }) async =>
      _unavailable();
  @override
  Future<Service> addService(
          {required String name,
          required int minutes,
          required int priceMillimes,
          String? shopId}) async =>
      _unavailable();
  @override
  Future<void> removeService(String id, {String? shopId}) async =>
      _unavailable();
  @override
  Future<void> updateService({
    required String id,
    required String name,
    required int minutes,
    required int priceMillimes,
    required String shopId,
  }) async =>
      _unavailable();

  @override
  Future<bool> syncAcceptedBarbers(
          {required String shopId,
          required List<EmployeeInvitation> accepted,
          required String specialty}) async =>
      _unavailable();
}

class UnavailableShopRepository implements ShopRepository {
  const UnavailableShopRepository();
  @override
  Future<List<Shop>> activeShops() async => _unavailable();
  @override
  Future<Shop?> activeShop(String shopId) async => _unavailable();
  @override
  Future<Shop?> ownerShop(String shopId) async => _unavailable();
  @override
  Future<void> updateIdentity({
    required String shopId,
    required String name,
    required String city,
  }) async =>
      _unavailable();
  @override
  Future<void> updatePhotos({
    required String shopId,
    required List<String> photoUrls,
  }) async =>
      _unavailable();
  @override
  Future<void> updateLocation({
    required String shopId,
    required String address,
    required double latitude,
    required double longitude,
  }) async =>
      _unavailable();
  @override
  Future<void> updateSchedule({
    required String shopId,
    required int openMinutes,
    required int closeMinutes,
    required int dayOff,
    required DayOffPolicy dayOffPolicy,
  }) async =>
      _unavailable();
}

class UnavailableAppointmentRepository implements AppointmentRepository {
  const UnavailableAppointmentRepository();
  @override
  Future<List<Appointment>> allFor(AppUser user) async => _unavailable();
  @override
  Stream<List<Appointment>> watchFor(AppUser user) =>
      Stream.error(const AppException(ErrorCode.unavailable));
  @override
  Future<Appointment> book(Appointment draft) async => _unavailable();
  @override
  Future<List<DateTime>> reservedSlotStarts(
          Barber barber, DateTime day) async =>
      _unavailable();
  @override
  Stream<int> checkedInAhead(Appointment appointment) =>
      Stream.error(const AppException(ErrorCode.unavailable));
  @override
  Future<void> setStatus(String id, Status status) async => _unavailable();
  @override
  Future<void> rateShop(Appointment appointment, int rating) async =>
      _unavailable();
}

class UnavailableOwnerApplicationRepository
    implements OwnerApplicationRepository {
  const UnavailableOwnerApplicationRepository();
  @override
  Future<List<OwnerApplication>> pending() async => _unavailable();
  @override
  Future<void> review(String uid,
          {required bool approve, required String reviewerUid}) async =>
      _unavailable();
}

class UnavailableUserProfileRepository implements UserProfileRepository {
  const UnavailableUserProfileRepository();
  @override
  Future<List<UserProfile>> allUsers() async => _unavailable();

  @override
  Future<String?> photoUrl(String uid) async => null;

  @override
  Future<void> updatePhotoUrl(String uid, String url) async =>
      throw const AppException(ErrorCode.unknown);
  @override
  Future<void> updateProfile({
    required String uid,
    required String name,
    required String languageCode,
  }) async =>
      _unavailable();
}

class UnavailableInvitationRepository implements InvitationRepository {
  const UnavailableInvitationRepository();
  @override
  Future<List<EmployeeInvitation>> forShop(String shopId) async =>
      _unavailable();
  @override
  Future<void> invite(
          {required String shopId,
          required String email,
          required String ownerUid,
          required EmployeeType employeeType}) async =>
      _unavailable();
  @override
  Future<void> revoke(
          {required String shopId, required String invitationId}) async =>
      _unavailable();
  @override
  Future<List<EmployeeInvitation>> pendingFor(String email) async =>
      _unavailable();
  @override
  Future<EmployeeInvitation?> acceptedForEmployee(
          {required String uid, required String shopId}) async =>
      _unavailable();
  @override
  Stream<List<EmployeeInvitation>> watchAcceptedBarbers(String shopId) =>
      Stream.error(const AppException(ErrorCode.unknown));
  @override
  Future<void> accept(EmployeeInvitation invitation,
          {required String uid, required String email}) async =>
      _unavailable();
}

class UnavailablePortfolioRepository implements PortfolioRepository {
  const UnavailablePortfolioRepository();
  @override
  Future<String?> barberIdFor(
          {required String shopId, required String uid}) async =>
      _unavailable();
  @override
  Future<List<PortfolioPhoto>> photos(
          {required String shopId, required String barberId}) async =>
      _unavailable();
  @override
  Future<void> add({
    required String shopId,
    required String barberId,
    required String imageUrl,
    required String title,
    required PortfolioCategory category,
    int? minutes,
  }) async =>
      _unavailable();
  @override
  Future<void> remove(
          {required String shopId,
          required String barberId,
          required String photoId}) async =>
      _unavailable();
}
