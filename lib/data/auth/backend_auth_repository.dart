import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/validation/validators.dart';
import 'package:gobarber/data/auth/auth_backend.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/models/owner_application.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/user.dart';

/// Real authentication on top of an [AuthBackend] (Firebase in the app, a fake in tests).
///
/// With an [IdentityStore], the role comes from the stored profile `users/{uid}`, never from
/// anything the client sends. Without one (tests / platforms without Firestore) every account
/// is a customer. Missing or inconsistent profiles fail closed instead of being treated as a
/// customer, which could otherwise trigger a customer-scoped appointment read for a staff user.
class BackendAuthRepository implements AuthRepository {
  BackendAuthRepository(this._backend, [this._store]);
  final AuthBackend _backend;
  final IdentityStore? _store;

  String _fallbackName(AuthAccount a) {
    final dn = a.displayName?.trim();
    if (dn != null && dn.isNotEmpty) return dn;
    return a.email.contains('@') ? a.email.split('@').first : a.email;
  }

  Future<AppUser> _toUser(AuthAccount a) async {
    var role = Role.customer;
    String? shopId, name, barberId, employeeType, languageCode;
    ApplicationStatus? application;
    final store = _store;
    if (store != null) {
      try {
        // Administrator authority comes ONLY from platformAdmins/{uid}. A `platformAdmin` value
        // in users.role is just an (untrusted) hint and is ignored without that record.
        final isAdmin = await store.isPlatformAdmin(a.uid);
        final p = await store.profile(a.uid);
        if (p != null && p.name.trim().isNotEmpty) name = p.name.trim();
        languageCode = p?.languageCode;
        if (isAdmin) {
          role = Role.platformAdmin;
        } else {
          if (p == null) throw const AppException(ErrorCode.profileMissing);
          if ((p.role == Role.customer && p.shopId != null) ||
              ((p.role == Role.owner || p.role == Role.employee) &&
                  (p.shopId == null || p.shopId!.isEmpty))) {
            throw const AppException(ErrorCode.profileInvalid);
          }
          role = p.role == Role.platformAdmin ? Role.customer : p.role;
          shopId = role == Role.customer ? null : p.shopId;
          barberId = role == Role.employee ? p.barberId : null;
          if (role == Role.employee) {
            final employeeShopId = shopId;
            if (employeeShopId == null || employeeShopId.isEmpty) {
              throw const AppException(ErrorCode.profileInvalid);
            }
            final membership =
                await store.employeeMembership(a.uid, employeeShopId);
            if (membership['status'] == null) {
              throw const AppException(ErrorCode.employeeMembershipMissing);
            }
            if (membership['status'] != 'active') {
              throw const AppException(ErrorCode.employeeMembershipInactive);
            }
            barberId = membership['barberId'];
            employeeType = membership['employeeType'];
          }
          if (role == Role.customer) {
            application = (await store.application(a.uid))?.status;
          }
        }
      } on AppException {
        rethrow;
      } catch (_) {
        throw const AppException(ErrorCode.unknown);
      }
    }
    return AppUser(
        id: a.uid,
        name: name ?? _fallbackName(a),
        email: a.email,
        role: role,
        emailVerified: a.emailVerified,
        shopId: shopId,
        barberId: barberId,
        employeeType: employeeType,
        ownerApplication: application,
        languageCode: languageCode);
  }

  /// Heals accounts created before profiles existed (or whose profile write failed).
  Future<void> _ensureProfile(AuthAccount a) async {
    final store = _store;
    if (store == null) return;
    try {
      if (await store.profile(a.uid) == null) {
        await store.createCustomerProfile(
            uid: a.uid, name: _fallbackName(a), email: a.email);
      }
    } catch (_) {}
  }

  static ErrorCode mapCode(String code) => switch (code) {
        'invalid-email' => ErrorCode.invalidEmail,
        'user-disabled' => ErrorCode.userDisabled,
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' ||
        'invalid-login-credentials' =>
          ErrorCode.wrongCredentials,
        'email-already-in-use' => ErrorCode.emailInUse,
        'weak-password' => ErrorCode.weakPassword,
        'too-many-requests' => ErrorCode.tooManyRequests,
        'network-request-failed' => ErrorCode.network,
        'operation-not-allowed' => ErrorCode.unavailable,
        _ => ErrorCode.unknown,
      };

  Future<T> _run<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on BackendAuthException catch (e) {
      throw AppException(mapCode(e.code));
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException(ErrorCode.unknown);
    }
  }

  Future<void> _language(String? code) async {
    try {
      await _backend.setLanguage(code);
    } catch (_) {/* the e-mail just stays in the default language */}
  }

  @override
  Stream<AppUser?> authStateChanges() => _backend
      .userChanges()
      .asyncMap((a) async => a == null ? null : await _toUser(a));

  @override
  Future<AppUser> signIn(String email, String password) async {
    // Same message for every credential failure: do not reveal which accounts exist.
    if (validateEmail(email) != null || password.isEmpty) {
      throw const AppException(ErrorCode.wrongCredentials);
    }
    final account = await _run(() => _backend.signIn(email.trim(), password));
    await _ensureProfile(account);
    return _toUser(account);
  }

  Future<AuthAccount> _createAccount({
    required String name,
    required String email,
    required String password,
    String? languageCode,
  }) async {
    if (validateEmail(email) != null) {
      throw const AppException(ErrorCode.invalidEmail);
    }
    if (validatePassword(password) != null) {
      throw const AppException(ErrorCode.weakPassword);
    }
    if (validateName(name) != null) {
      throw const AppException(ErrorCode.invalidInput);
    }

    await _language(languageCode);
    var account = await _run(() => _backend.createUser(email.trim(), password));
    // Best effort: the account exists even if these steps fail (the banner offers a resend,
    // and sign-in heals a missing profile).
    try {
      await _backend.updateDisplayName(name.trim());
    } catch (_) {}
    try {
      await _store?.createCustomerProfile(
          uid: account.uid,
          name: name.trim(),
          email: email.trim(),
          languageCode: languageCode);
    } catch (_) {}
    try {
      await _backend.sendEmailVerification();
    } catch (_) {}
    try {
      account = await _backend.reload() ?? account;
    } catch (_) {}
    return account;
  }

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    String? languageCode,
  }) async =>
      _toUser(await _createAccount(
          name: name,
          email: email,
          password: password,
          languageCode: languageCode));

  @override
  Future<AppUser> registerOwner({
    required String ownerName,
    required String email,
    required String password,
    required String shopName,
    required String city,
    required String phone,
    String? languageCode,
  }) async {
    final store = _store;
    if (store == null) throw const AppException(ErrorCode.unavailable);
    // Same limits as firestore.rules, so a bad value fails here with a clear error.
    if (validateName(shopName) != null ||
        validateName(city) != null ||
        validatePhone(phone) != null ||
        ownerName.trim().length > 80 ||
        shopName.trim().length > 80 ||
        city.trim().length > 60) {
      throw const AppException(ErrorCode.invalidInput);
    }
    final account = await _createAccount(
        name: ownerName,
        email: email,
        password: password,
        languageCode: languageCode);
    // The profile must exist as a customer first: the application is tied to it.
    await _ensureProfile(account);
    await store.submitApplication(OwnerApplication(
        uid: account.uid,
        ownerName: ownerName.trim(),
        email: email.trim().toLowerCase(),
        shopName: shopName.trim(),
        city: city.trim(),
        phone: phone.trim().replaceAll(RegExp(r'[\s\-.]'), '')));
    return _toUser(account);
  }

  @override
  Future<void> sendPasswordReset(String email, {String? languageCode}) async {
    if (validateEmail(email) != null) {
      throw const AppException(ErrorCode.invalidEmail);
    }
    await _language(languageCode);
    try {
      await _backend.sendPasswordReset(email.trim());
    } on BackendAuthException catch (e) {
      if (e.code == 'user-not-found') {
        return; // neutral: never reveal whether the account exists
      }
      throw AppException(mapCode(e.code));
    } catch (_) {
      throw const AppException(ErrorCode.unknown);
    }
  }

  @override
  Future<void> sendEmailVerification({String? languageCode}) async {
    await _language(languageCode);
    await _run(() => _backend.sendEmailVerification());
  }

  @override
  Future<AppUser?> reloadUser() async {
    final a = await _run(() => _backend.reload());
    return a == null ? null : await _toUser(a);
  }

  @override
  Future<void> signOut() => _run(() => _backend.signOut());
}
