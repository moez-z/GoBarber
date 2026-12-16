import 'package:flutter/foundation.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/validation/validators.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/employee_invitation.dart';

/// Employee invitations, both sides: the owner's list/invite/revoke and the invitee's
/// list/accept. Loaded on demand by the screens that need them.
class InvitationProvider extends ChangeNotifier {
  InvitationProvider(this._repo);
  final InvitationRepository _repo;

  List<EmployeeInvitation> _shopInvites = const [], _incoming = const [];
  EmployeeInvitation? _acceptedEmploymentInvitation;
  bool _loading = false, _busy = false;
  ErrorCode? _error;

  List<EmployeeInvitation> get shopInvitations => _shopInvites;
  List<EmployeeInvitation> get incoming => _incoming;
  EmployeeInvitation? get acceptedEmploymentInvitation =>
      _acceptedEmploymentInvitation;
  bool get loading => _loading;
  bool get busy => _busy;
  ErrorCode? get error => _error;

  /// Runs a list load. A normal load clears any stale [error]. When it is a reload that follows a
  /// FAILED action, [preserve] is that action's error: it stays set for the whole reload and is
  /// never overwritten, even if the reload itself fails.
  Future<void> _load(Future<void> Function() action,
      {ErrorCode? preserve}) async {
    _loading = true;
    _error = preserve;
    notifyListeners();
    try {
      await action();
    } on AppException catch (e) {
      _error = preserve ?? e.code;
    } catch (_) {
      _error = preserve ?? ErrorCode.unknown;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> _act(Future<void> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    var ok = false;
    try {
      await action();
      ok = true;
    } on AppException catch (e) {
      _error = e.code;
    } catch (_) {
      _error = ErrorCode.unknown;
    } finally {
      _busy = false;
      notifyListeners();
    }
    return ok;
  }

  Future<void> loadShop(String shopId) => _loadShop(shopId);

  Future<void> loadIncoming(String email) => _loadIncoming(email);

  Future<void> loadAcceptedForEmployee(
      {required String uid, required String shopId}) {
    // Don't briefly show another signed-in account's accepted invitation during account changes.
    _acceptedEmploymentInvitation = null;
    notifyListeners();
    return _load(() async => _acceptedEmploymentInvitation =
        await _repo.acceptedForEmployee(uid: uid, shopId: shopId));
  }

  Stream<List<EmployeeInvitation>> watchAcceptedBarbers(String shopId) =>
      _repo.watchAcceptedBarbers(shopId);

  Future<void> _loadShop(String shopId, {ErrorCode? preserve}) =>
      _load(() async => _shopInvites = await _repo.forShop(shopId),
          preserve: preserve);

  Future<void> _loadIncoming(String email, {ErrorCode? preserve}) => _load(
      () async =>
          _incoming = await _repo.pendingFor(email.trim().toLowerCase()),
      preserve: preserve);

  /// Owner: invites an e-mail address. The address is trimmed and lower-cased; inviting yourself
  /// is refused (the rules refuse it too).
  Future<bool> invite({
    required String shopId,
    required String email,
    required String ownerUid,
    required String ownerEmail,
    required EmployeeType employeeType,
  }) async {
    final e = email.trim().toLowerCase();
    if (validateEmail(e) != null) {
      _error = ErrorCode.invalidEmail;
      notifyListeners();
      return false;
    }
    if (e == ownerEmail.trim().toLowerCase()) {
      _error = ErrorCode.invalidInput;
      notifyListeners();
      return false;
    }
    final ok = await _act(() => _repo.invite(
        shopId: shopId,
        email: e,
        ownerUid: ownerUid,
        employeeType: employeeType));
    if (ok) await loadShop(shopId);
    return ok;
  }

  Future<bool> revoke(
      {required String shopId, required String invitationId}) async {
    final ok = await _act(
        () => _repo.revoke(shopId: shopId, invitationId: invitationId));
    await _loadShop(shopId, preserve: ok ? null : _error);
    return ok;
  }

  /// Invitee: accepts. On success the caller refreshes the signed-in user (role becomes employee).
  /// On failure the list is reloaded ONCE to show the real state, keeping the acceptance error.
  Future<bool> accept(EmployeeInvitation invitation,
      {required String uid, required String email}) async {
    // Legacy invitations lack an explicit type. Require the owner to review and reissue them.
    if (invitation.employeeType == null) {
      _error = ErrorCode.invitationUnavailable;
      notifyListeners();
      return false;
    }
    final ok =
        await _act(() => _repo.accept(invitation, uid: uid, email: email));
    if (ok) {
      _incoming = _incoming.where((i) => i.id != invitation.id).toList();
      notifyListeners();
    } else {
      await _loadIncoming(email, preserve: _error);
    }
    return ok;
  }
}
