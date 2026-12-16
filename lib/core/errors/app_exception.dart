import 'package:gobarber/l10n/app_localizations.dart';

enum ErrorCode {
  wrongCredentials,
  invalidInput,
  invalidEmail,
  weakPassword,
  emailInUse,
  network,
  tooManyRequests,
  userDisabled,
  unavailable,
  slotTaken,
  barberNotLinked,
  permissionDenied,
  profileMissing,
  profileInvalid,
  employeeMembershipMissing,
  employeeMembershipInactive,
  alreadyApplied,
  invitationUnavailable,
  unknown,
}

/// Domain error thrown by repositories. The UI turns the [code] into a localized message.
class AppException implements Exception {
  const AppException(this.code);
  final ErrorCode code;
  @override
  String toString() => 'AppException($code)';
}

String errorText(AppLocalizations l, ErrorCode code) => switch (code) {
      ErrorCode.wrongCredentials => l.errWrongCredentials,
      ErrorCode.invalidInput => l.errInvalidInput,
      ErrorCode.invalidEmail => l.errInvalidEmail,
      ErrorCode.weakPassword => l.errWeakPassword,
      ErrorCode.emailInUse => l.errEmailInUse,
      ErrorCode.network => l.errNetwork,
      ErrorCode.tooManyRequests => l.errTooMany,
      ErrorCode.userDisabled => l.errUserDisabled,
      ErrorCode.unavailable => l.errUnavailable,
      ErrorCode.slotTaken => l.errSlotTaken,
      ErrorCode.barberNotLinked => l.errBarberNotLinked,
      ErrorCode.permissionDenied => l.errPermissionDenied,
      ErrorCode.profileMissing => l.errProfileMissing,
      ErrorCode.profileInvalid => l.errProfileInvalid,
      ErrorCode.employeeMembershipMissing => l.errEmployeeMembershipMissing,
      ErrorCode.employeeMembershipInactive => l.errEmployeeMembershipInactive,
      ErrorCode.alreadyApplied => l.errAlreadyApplied,
      ErrorCode.invitationUnavailable => l.errInvitationUnavailable,
      ErrorCode.unknown => l.errUnknown,
    };
