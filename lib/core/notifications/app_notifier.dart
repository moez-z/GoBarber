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
          (Theme.of(context).extension<GoBarberColors>() ??
                  GoBarberColors.light)
              .success,
          Icons.check_circle_outline,
          l.notifySuccessTitle
        ),
      ToastificationType.error => (
          Theme.of(context).colorScheme.error,
          Icons.error_outline,
          l.notifyErrorTitle
        ),
      ToastificationType.warning => (
          (Theme.of(context).extension<GoBarberColors>() ??
                  GoBarberColors.light)
              .warning,
          Icons.warning_amber_rounded,
          l.notifyWarningTitle
        ),
      _ => (
          (Theme.of(context).extension<GoBarberColors>() ??
                  GoBarberColors.light)
              .info,
          Icons.info_outline,
          l.notifyInfoTitle
        ),
    };

    final item = toastification.showCustom(
      context: context,
      overlayState: overlay,
      alignment: Alignment.topCenter,
      autoCloseDuration: Duration(
          seconds: type == ToastificationType.error ||
                  type == ToastificationType.warning
              ? 6
              : 4),
      animationDuration: const Duration(milliseconds: 300),
      builder: (context, holder) => _AppToast(
          title: title ?? fallbackTitle,
          message: message,
          icon: icon,
          accent: accent,
          item: holder),
    );
    _active[signature] = item.id;
    _pending.add(signature);
    SchedulerBinding.instance
        .addPostFrameCallback((_) => _pending.remove(signature));
    // The item is added after the next frame; make sure one is coming.
    SchedulerBinding.instance.ensureVisualUpdate();
  }
}

class _AppToast extends StatelessWidget {
  const _AppToast(
      {required this.title,
      required this.message,
      required this.icon,
      required this.accent,
      required this.item});
  final String title, message;
  final IconData icon;
  final Color accent;
  final ToastificationItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Material(
      color: s.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      elevation: 3,
      child: ToastTimerAnimationBuilder(
        item: item,
        builder: (context, progress, _) =>
            Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 8),
              child: Row(children: [
                Icon(icon, color: accent),
                const SizedBox(width: 10),
                Expanded(
                    child: Semantics(
                        liveRegion: true,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: theme.textTheme.titleSmall),
                              Text(message, style: theme.textTheme.bodySmall),
                            ]))),
                SizedBox.square(
                    dimension: 40,
                    child: IconButton(
                        key: const ValueKey('dismiss-toast'),
                        tooltip: MaterialLocalizations.of(context)
                            .closeButtonTooltip,
                        constraints: const BoxConstraints.tightFor(
                            width: 40, height: 40),
                        padding: EdgeInsets.zero,
                        onPressed: () => toastification.dismiss(item),
                        icon: Icon(Icons.close,
                            color: s.onSurfaceVariant, size: 20))),
              ])),
          LinearProgressIndicator(
              value: 1 - progress,
              minHeight: 3,
              color: accent,
              backgroundColor: s.outlineVariant),
        ]),
      ),
    );
  }
}
