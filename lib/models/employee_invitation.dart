enum InvitationStatus { pending, accepted, revoked }

/// The employee's work type. A missing value is retained for legacy invitations and must be
/// reviewed/reissued; it is never inferred from an existing barber record or email.
enum EmployeeType { barber, nonBarber }

EmployeeType? employeeTypeFromWire(Object? value) {
  for (final type in EmployeeType.values) {
    if (type.name == value) return type;
  }
  return null;
}

InvitationStatus? invitationStatusFromWire(Object? v) {
  for (final s in InvitationStatus.values) {
    if (s.name == v) return s;
  }
  return null;
}

/// An owner's invitation for [email] to join [shopId] as an employee
/// (`shops/{shopId}/invitations/{id}`). It expires [validity] after [createdAt]
/// (the server time set by Firestore); the rules enforce the same window.
class EmployeeInvitation {
  const EmployeeInvitation({
    required this.id,
    required this.shopId,
    required this.email,
    required this.createdAt,
    this.status = InvitationStatus.pending,
    this.shopName = '',
    this.employeeType,
    this.barberId,
    this.acceptedBy,
  });

  static const validity = Duration(days: 7);

  final String id, shopId, email;

  /// Public name of the shop (looked up for the invitee's screen; empty if unknown).
  final String shopName;

  /// Null only for a legacy invitation that must be reviewed and reissued.
  final EmployeeType? employeeType;

  /// Retained for reading legacy associations only. New invitation acceptance never uses it.
  final String? barberId;
  final String? acceptedBy;
  final InvitationStatus status;
  final DateTime createdAt;

  DateTime get expiresAt => createdAt.add(validity);
  bool isExpired(DateTime now) => !now.isBefore(expiresAt);

  /// Status to SHOW: a pending invitation past its window is displayed as expired.
  bool isUsable(DateTime now) =>
      status == InvitationStatus.pending && !isExpired(now);

  EmployeeInvitation copyWith(
          {InvitationStatus? status, String? shopName, String? acceptedBy}) =>
      EmployeeInvitation(
        id: id,
        shopId: shopId,
        email: email,
        createdAt: createdAt,
        status: status ?? this.status,
        shopName: shopName ?? this.shopName,
        employeeType: employeeType,
        barberId: barberId,
        acceptedBy: acceptedBy ?? this.acceptedBy,
      );
}
