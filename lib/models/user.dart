enum Role { customer, employee, owner, platformAdmin }

/// Parses the role string stored in `users/{uid}.role`. Anything unknown becomes
/// [Role.customer] (least privilege).
Role roleFromWire(Object? v) {
  for (final r in Role.values) {
    if (r.name == v) return r;
  }
  return Role.customer;
}

/// Status of a shop-owner application (`ownerApplications/{uid}.status`).
enum ApplicationStatus { pending, approved, rejected }

ApplicationStatus? applicationStatusFromWire(Object? v) {
  for (final s in ApplicationStatus.values) {
    if (s.name == v) return s;
  }
  return null;
}

/// A signed-in person. Deliberately has NO password field: credentials are handled
/// only by Firebase Auth.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.emailVerified = true,
    this.isDemo = false,
    this.shopId,
    this.ownerApplication,
    this.barberId,
    this.employeeType,
    this.languageCode,
  });
  final String id, name, email;
  final Role role;
  final bool emailVerified;

  /// True only for debug-build demo identities. They have no Firebase identity, so they can
  /// never read or write real Firestore data.
  final bool isDemo;

  /// The shop this owner/employee belongs to (`users/{uid}.shopId`). Null for customers.
  final String? shopId;

  /// Status of this customer's shop-owner application, if they submitted one.
  final ApplicationStatus? ownerApplication;

  /// Barber catalog profile linked by the invitation, when the owner invited a listed barber.
  final String? barberId;
  final String? employeeType;

  /// Stored preferred language (`fr` or `ar`), if the account has chosen one.
  final String? languageCode;

  AppUser copyWith({
    String? name,
    String? languageCode,
  }) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        email: email,
        role: role,
        emailVerified: emailVerified,
        isDemo: isDemo,
        shopId: shopId,
        ownerApplication: ownerApplication,
        barberId: barberId,
        employeeType: employeeType,
        languageCode: languageCode ?? this.languageCode,
      );
}
