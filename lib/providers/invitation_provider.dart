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
  bool _loading = false, _busy = false;
  ErrorCode? _error;

  List<EmployeeInvitation> get shopInvitations => _shopInvites;
  List<EmployeeInvitation> get incoming => _incoming;
  bool get loading => _loading;
  bool get busy => _busy;
  ErrorCode? get error => _error;

  Future<void> _load(Future<void> Function() action) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } on AppException catch (e) {
      _error = e.code;
    } catch (_) {
      _error = ErrorCode.unknown;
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

  Future<void> loadShop(String shopId) => _load(() async => _shopInvites = await _repo.forShop(shopId));

  Future<void> loadIncoming(String email) =>
      _load(() async => _incoming = await _repo.pendingFor(email.trim().toLowerCase()));

  /// Owner: invites an e-mail address. The address is trimmed and lower-cased; inviting yourself
  /// is refused (the rules refuse it too).
  Future<bool> invite({
    required String shopId,
    required String email,
    required String ownerUid,
    required String ownerEmail,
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
    final ok = await _act(() => _repo.invite(shopId: shopId, email: e, ownerUid: ownerUid));
    if (ok) await loadShop(shopId);
    return ok;
  }

  Future<bool> revoke({required String shopId, required String invitationId}) async {
    final ok = await _act(() => _repo.revoke(shopId: shopId, invitationId: invitationId));
    await loadShop(shopId);
    return ok;
  }

  /// Invitee: accepts. On success the caller refreshes the signed-in user (role becomes employee).
  Future<bool> accept(EmployeeInvitation invitation, {required String uid, required String email}) async {
    final ok = await _act(() => _repo.accept(invitation, uid: uid, email: email));
    if (ok) {
      _incoming = _incoming.where((i) => i.id != invitation.id).toList();
      notifyListeners();
    } else {
      await loadIncoming(email);
    }
    return ok;
  }
}
