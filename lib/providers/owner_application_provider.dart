import 'package:flutter/foundation.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/owner_application.dart';

/// Platform-admin review queue. Loaded on demand (only the admin screen calls [load]).
class OwnerApplicationProvider extends ChangeNotifier {
  OwnerApplicationProvider(this._repo);
  final OwnerApplicationRepository _repo;

  List<OwnerApplication> _pending = const [];
  bool _loading = false;
  bool _loaded = false;
  ErrorCode? _error;
  final _reviewing = <String>{};

  List<OwnerApplication> get pending => _pending;
  bool get loading => _loading;
  bool get loaded => _loaded;
  ErrorCode? get error => _error;
  bool isReviewing(String uid) => _reviewing.contains(uid);

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _pending = await _repo.pending();
      _loaded = true;
    } on AppException catch (e) {
      _error = e.code;
    } catch (_) {
      _error = ErrorCode.unknown;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Returns true on success. On failure [error] is set and the list is reloaded so the
  /// screen reflects the real state (e.g. another admin already reviewed it).
  Future<bool> review(String uid,
      {required bool approve, required String reviewerUid}) async {
    if (!_reviewing.add(uid)) return false;
    _error = null;
    notifyListeners();
    var ok = false;
    try {
      await _repo.review(uid, approve: approve, reviewerUid: reviewerUid);
      ok = true;
    } on AppException catch (e) {
      _error = e.code;
    } catch (_) {
      _error = ErrorCode.unknown;
    }
    _reviewing.remove(uid);
    final err = _error;
    await load();
    if (err != null) {
      _error = err;
      notifyListeners();
    }
    return ok;
  }
}
