import 'package:gobarber/models/user.dart';

/// A request to open a shop on GoBarber. Created by the applicant, reviewed by a platform admin.
/// Approval (done by the admin's app, enforced by Firestore rules) promotes the applicant to
/// [Role.owner] and creates their shop.
class OwnerApplication {
  const OwnerApplication({
    required this.uid,
    required this.ownerName,
    required this.email,
    required this.shopName,
    required this.city,
    required this.phone,
    this.status = ApplicationStatus.pending,
    this.shopId,
  });

  final String uid, ownerName, email, shopName, city, phone;
  final ApplicationStatus status;

  /// Set when approved: id of the shop created for this owner.
  final String? shopId;

  /// Fields the applicant controls. Status and shopId are never taken from the client.
  Map<String, Object?> toSubmitMap() => {
        'uid': uid,
        'ownerName': ownerName,
        'email': email,
        'shopName': shopName,
        'city': city,
        'phone': phone,
        'status': ApplicationStatus.pending.name,
      };

  factory OwnerApplication.fromMap(String uid, Map<String, Object?> m) =>
      OwnerApplication(
        uid: uid,
        ownerName: (m['ownerName'] as String?) ?? '',
        email: (m['email'] as String?) ?? '',
        shopName: (m['shopName'] as String?) ?? '',
        city: (m['city'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        status:
            applicationStatusFromWire(m['status']) ?? ApplicationStatus.pending,
        shopId: m['shopId'] as String?,
      );

  OwnerApplication copyWith({ApplicationStatus? status, String? shopId}) =>
      OwnerApplication(
        uid: uid,
        ownerName: ownerName,
        email: email,
        shopName: shopName,
        city: city,
        phone: phone,
        status: status ?? this.status,
        shopId: shopId ?? this.shopId,
      );
}
