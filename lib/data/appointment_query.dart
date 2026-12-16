import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/models/user.dart';

/// Firestore equality constraints for the caller's role. Kept pure so role scoping can be
/// regression-tested independently from Firestore networking.
Map<String, Object> appointmentQueryFiltersFor(AppUser user) =>
    switch (user.role) {
      Role.customer => {'customerId': user.id},
      Role.owner => {'shopId': _shopId(user)},
      Role.employee => {'shopId': _shopId(user), 'employeeId': user.id},
      // FirestoreAppointmentRepository verifies the console-managed admin record before use.
      Role.platformAdmin => const {},
    };

String _shopId(AppUser user) {
  final shopId = user.shopId;
  if (shopId == null || shopId.isEmpty) {
    throw const AppException(ErrorCode.profileInvalid);
  }
  return shopId;
}
