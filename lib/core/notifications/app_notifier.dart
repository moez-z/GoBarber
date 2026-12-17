import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:toastification/toastification.dart';

/// The single entry point for transient in-app notifications.
///
/// Needs no [BuildContext]: toasts go on the root navigator's overlay, so they
/// survive `Navigator.pop` and work from stream listeners (push messages).
/// Pass [navigatorKey] to the app's `MaterialApp`.
abstract final class AppNotifier {
  static final navigatorKey = GlobalKey<NavigatorState>();

  /// Toasts on screen, by content, so repeated taps do not stack copies.
  static final _active = <Object, String>{};

  /// Requested but not added yet: toastification adds items after the frame.
  static final _pending = <Object>{};

  static void success(String message, {String? title}) =>
      _show(ToastificationType.success, message, title);

  static void error(String message, {String? title}) =>
      _show(ToastificationType.error, message, title);

  static void warning(String message, {String? title}) =>
      _show(ToastificationType.warning, message, title);

  static void info(String message, {String? title}) =>
      _show(ToastificationType.info, message, title);

  static void dismissAll() {
    _active.clear();
    _pending.clear();
    toastification.dismissAll(delayForAnimation: false);
  }

  static void _show(ToastificationType type, String message, String? title) {
    final navigator = navigatorKey.currentState;
    final overlay = navigator?.overlay;
    if (navigator == null || overlay == null) {
      debugPrint('Notification dropped, app not ready: $message');
      return;
    }

    final signature = (type, title, message);
    final previous = _active[signature];
    if (_pending.contains(signature) ||
        previous != null &&
            toastification.findToastificationItem(previous) != null) {
      return;
    }

    final context = navigator.context;
    final l = context.l10n;
    final (accent, icon, fallbackTitle) = switch (type) {
      ToastificationType.success => (
          C.ok,
          Icons.check_circle_outline,
          l.notifySuccessTitle
        ),
      ToastificationType.error => (
          C.err,
          Icons.error_outline,
          l.notifyErrorTitle
        ),
      ToastificationType.warning => (
          C.amber,
          Icons.warning_amber_rounded,
          l.notifyWarningTitle
        ),
      _ => (C.blue, Icons.info_outline, l.notifyInfoTitle),
    };

    final item = toastification.show(
      context: context,
      overlayState: overlay,
      type: type,
      style: ToastificationStyle.flat,
      alignment: Alignment.topCenter,
      autoCloseDuration: Duration(
          seconds: type == ToastificationType.error ||
                  type == ToastificationType.warning
              ? 6
              : 4),
      animationDuration: const Duration(milliseconds: 300),
      title: Text(title ?? fallbackTitle),
      description: Semantics(liveRegion: true, child: Text(message)),
      icon: Icon(icon, color: accent),
      primaryColor: accent,
      backgroundColor: C.card,
      foregroundColor: C.text,
      borderSide: BorderSide(color: accent),
      borderRadius: BorderRadius.circular(12),
      showProgressBar: true,
      progressBarTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: C.el,
        linearMinHeight: 3,
      ),
    );
    _active[signature] = item.id;
    _pending.add(signature);
    SchedulerBinding.instance
        .addPostFrameCallback((_) => _pending.remove(signature));
    // The item is added after the next frame; make sure one is coming.
    SchedulerBinding.instance.ensureVisualUpdate();
  }
}
