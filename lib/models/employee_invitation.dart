enum InvitationStatus { pending, accepted, revoked }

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
    this.barberId,
  });

  static const validity = Duration(days: 7);

  final String id, shopId, email;

  /// Public name of the shop (looked up for the invitee's screen; empty if unknown).
  final String shopName;
  /// Optional catalog profile this invitee will operate when their address matches a barber.
  final String? barberId;
  final InvitationStatus status;
  final DateTime createdAt;

  DateTime get expiresAt => createdAt.add(validity);
  bool isExpired(DateTime now) => !now.isBefore(expiresAt);

  /// Status to SHOW: a pending invitation past its window is displayed as expired.
  bool isUsable(DateTime now) => status == InvitationStatus.pending && !isExpired(now);

  EmployeeInvitation copyWith({InvitationStatus? status, String? shopName}) => EmployeeInvitation(
        id: id,
        shopId: shopId,
        email: email,
        createdAt: createdAt,
        status: status ?? this.status,
        shopName: shopName ?? this.shopName,
        barberId: barberId,
      );
}
