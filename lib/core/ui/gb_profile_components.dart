import 'package:flutter/material.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/gb_components.dart';
import 'package:gobarber/models/user.dart';

class GbProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GbProfileAppBar(
      {super.key,
      required this.title,
      required this.languageLabel,
      required this.logoutLabel,
      required this.onLanguage,
      required this.onLogout,
      this.onBack,
      this.owner = false,
      this.showBack = false,
      this.showLanguage = false});
  final String title, languageLabel, logoutLabel;
  final VoidCallback onLanguage, onLogout;
  final VoidCallback? onBack;
  final bool owner;
  final bool showBack, showLanguage;
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final s = Theme.of(context).colorScheme;
    final c =
        Theme.of(context).extension<GoBarberColors>() ?? GoBarberColors.light;
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor:
          owner ? c.mistStart.withValues(alpha: .95) : Colors.transparent,
      shape: owner ? Border(bottom: BorderSide(color: s.outlineVariant)) : null,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: showBack ? 52 : 0,
      leading: showBack
          ? Padding(
              padding: const EdgeInsetsDirectional.only(start: 16),
              child: Center(
                  child: GbIconButton(
                      size: 36,
                      icon: rtl ? Icons.arrow_forward : Icons.arrow_back,
                      onPressed:
                          onBack ?? () => Navigator.maybePop(context))))
          : null,
      titleSpacing: 12,
      centerTitle: false,
      title: Text(title,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
      actions: [
        if (showLanguage) ...[
          GbIconButton(
              icon: Icons.language,
              tooltip: languageLabel,
              onPressed: onLanguage),
          const SizedBox(width: 8),
        ],
        GbIconButton(
            icon: Icons.logout, tooltip: logoutLabel, onPressed: onLogout),
        const SizedBox(width: 16),
      ],
    );
  }
}

class GbSectionLabel extends StatelessWidget {
  const GbSectionLabel(this.label, {super.key, this.uppercase = true});
  final String label;
  final bool uppercase;
  @override
  Widget build(BuildContext context) =>
      Text(uppercase ? label.toUpperCase() : label,
          style: (uppercase
                  ? Theme.of(context).textTheme.labelSmall
                  : Theme.of(context).textTheme.labelLarge)
              ?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  letterSpacing: uppercase ? 1.1 : 0));
}

class GbProfileLabeledField extends StatelessWidget {
  const GbProfileLabeledField(
      {super.key, required this.label, required this.child, this.counter});
  final String label;
  final String? counter;
  final Widget child;
  static InputDecoration decoration(BuildContext context,
      {bool owner = false}) {
    final s = Theme.of(context).colorScheme;
    final shape = BorderRadius.circular(10);
    return InputDecoration(
      filled: true,
      fillColor: s.surfaceContainerLow,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      enabledBorder: OutlineInputBorder(
          borderRadius: shape, borderSide: BorderSide(color: s.outlineVariant)),
      focusedBorder: OutlineInputBorder(
          borderRadius: shape, borderSide: BorderSide(color: s.primary)),
      errorBorder: OutlineInputBorder(
          borderRadius: shape, borderSide: BorderSide(color: s.error)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: shape, borderSide: BorderSide(color: s.error)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text(label,
                style: t.textTheme.labelSmall
                    ?.copyWith(color: t.colorScheme.onSurfaceVariant))),
        if (counter != null)
          Text(counter!,
              style: GoBarberTypography.monoSm()
                  .copyWith(color: t.colorScheme.onSurfaceVariant)),
      ]),
      const SizedBox(height: 6),
      child,
    ]);
  }
}

class GbInfoRow {
  const GbInfoRow(
      {required this.label,
      required this.value,
      required this.icon,
      this.detail,
      this.onAction,
      this.actionLabel});
  final String label, value;
  final String? detail, actionLabel;
  final IconData icon;
  final VoidCallback? onAction;
}

class GbInfoRowsCard extends StatelessWidget {
  const GbInfoRowsCard({super.key, required this.rows});
  final List<GbInfoRow> rows;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    return Material(
      color: s.surfaceContainerLowest,
      elevation: 1,
      shadowColor: s.shadow.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0)
            Divider(height: 1, thickness: 1, color: s.surfaceContainerHigh),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(children: [
                Expanded(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(rows[i].label,
                          style: t.textTheme.labelSmall
                              ?.copyWith(color: s.onSurfaceVariant)),
                      const SizedBox(height: 2),
                      Text(rows[i].value,
                          style: t.textTheme.bodyMedium
                              ?.copyWith(color: s.onSurface)),
                      if (rows[i].detail != null)
                        Text(rows[i].detail!,
                            style: GoBarberTypography.monoSm()
                                .copyWith(color: s.onSurfaceVariant)),
                    ])),
                if (rows[i].onAction != null)
                  GbIconButton(
                      icon: rows[i].icon,
                      tooltip: rows[i].actionLabel,
                      onPressed: rows[i].onAction)
                else
                  Icon(rows[i].icon, size: 18, color: s.onSurfaceVariant),
              ])),
        ],
      ]),
    );
  }
}

class GbProfileIdentityCard extends StatelessWidget {
  const GbProfileIdentityCard(
      {super.key,
      required this.name,
      required this.role,
      required this.roleLabel,
      required this.avatar,
      this.subtitle,
      this.photoLabel,
      this.onPhoto});
  final String name, roleLabel;
  final Role role;
  final Widget avatar;
  final String? subtitle, photoLabel;
  final VoidCallback? onPhoto;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final c = t.extension<GoBarberColors>() ?? GoBarberColors.light;
    final employee = role == Role.employee;
    final avatarSize = employee ? 56.0 : 80.0;
    final avatarBackground =
        role == Role.owner ? s.primary : s.surfaceContainerLow;
    final badgeBackground =
        role == Role.owner ? c.warningContainer : s.tertiaryContainer;
    final badgeForeground =
        role == Role.owner ? c.onWarning : s.onTertiaryContainer;
    final identity = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          employee ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        if (employee)
          Row(children: [
            Expanded(
                child: Text(name,
                    style: t.textTheme.titleMedium?.copyWith(
                        color: s.onSurface, fontWeight: FontWeight.w700))),
            const SizedBox(width: 8),
            _roleBadge(t, roleLabel, badgeBackground, badgeForeground),
          ])
        else ...[
          Text(name,
              textAlign: TextAlign.center,
              style: t.textTheme.headlineMedium
                  ?.copyWith(color: s.onSurface, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          _roleBadge(t, roleLabel, badgeBackground, badgeForeground),
        ],
        if (subtitle != null)
          Text(subtitle!,
              textAlign: employee ? TextAlign.start : TextAlign.center,
              style:
                  t.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
        if (photoLabel != null)
          TextButton(
              onPressed: onPhoto,
              style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: employee
                      ? AlignmentDirectional.centerStart
                      : Alignment.center),
              child: Text(photoLabel!,
                  textAlign: employee ? TextAlign.start : TextAlign.center,
                  style: t.textTheme.labelSmall?.copyWith(color: c.accent))),
      ],
    );

    final contents = employee
        ? Row(children: [
            _avatar(s, avatarBackground, avatarSize, avatar),
            const SizedBox(width: 12),
            Expanded(child: identity),
          ])
        : Column(mainAxisSize: MainAxisSize.min, children: [
            _avatar(s, avatarBackground, avatarSize, avatar),
            const SizedBox(height: 8),
            identity,
          ]);
    if (!employee) return contents;

    return Material(
      color: s.surfaceContainerLowest,
      elevation: 1,
      shadowColor: s.shadow.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(14),
      child: Padding(padding: const EdgeInsets.all(16), child: contents),
    );
  }

  Widget _avatar(
          ColorScheme scheme, Color background, double size, Widget child) =>
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: background,
          border: Border.all(
              color: role == Role.owner ? scheme.tertiary : scheme.primary,
              width: 2),
        ),
        padding: const EdgeInsets.all(2),
        child: ClipOval(child: child),
      );

  Widget _roleBadge(
          ThemeData theme, String label, Color background, Color foreground) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        decoration: BoxDecoration(
            color: background, borderRadius: BorderRadius.circular(9999)),
        child: Text(label,
            style: theme.textTheme.labelSmall?.copyWith(color: foreground)),
      );
}

class GbProfileFeedback extends StatelessWidget {
  const GbProfileFeedback(
      {super.key, required this.message, this.error = false});
  final String message;
  final bool error;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.extension<GoBarberColors>() ?? GoBarberColors.light;
    return Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
              color: error ? c.errorContainer : c.lime,
              borderRadius: BorderRadius.circular(9999)),
          child: Text(message,
              textAlign: TextAlign.center,
              style: t.textTheme.labelSmall?.copyWith(
                  color: error ? c.onError : GoBarberColors.heroInk,
                  fontWeight: FontWeight.w600)),
        ));
  }
}
