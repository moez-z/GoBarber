import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/validation/field_error_text.dart';
import 'package:gobarber/core/validation/validators.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/features/auth/forgot_password_screen.dart';
import 'package:gobarber/features/auth/owner_register_screen.dart';
import 'package:gobarber/features/auth/register_screen.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final email = TextEditingController(), pw = TextEditingController();
  ErrorCode? err;
  FieldError? emailErr, pwErr;
  bool passwordVisible = false;
  bool registerAsOwner = false;

  @override
  void dispose() {
    email.dispose();
    pw.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final auth = context.read<AuthProvider>();
    final e = validateEmail(email.text);
    // Sign-in only needs a non-empty password (older accounts may predate the policy).
    final p = pw.text.isEmpty ? FieldError.required : null;
    setState(() {
      emailErr = e;
      pwErr = p;
      err = null;
    });
    if (e != null || p != null) return;
    final ok = await auth.signIn(email.text, pw.text);
    if (!ok && mounted) setState(() => err = auth.error);
  }

  void demo(Role r) {
    final auth = context.read<AuthProvider>();
    if (!auth.signInDemo(r)) setState(() => err = auth.error);
  }

  void openRegistration() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => registerAsOwner
            ? const OwnerRegisterScreen()
            : const RegisterScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final auth = context.watch<AuthProvider>();
    String? msg(FieldError? e) => e == null ? null : fieldErrorText(l, e);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<GoBarberColors>() ?? GoBarberColors.light;
    return GbScaffold(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: Row(children: [
                  Text('GoBarber',
                      style: theme.textTheme.titleMedium?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w700)),
                  const Spacer(),
                  const LanguageMenu(chip: true),
                ]),
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 448),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 24),
                          const Center(child: GbLogo(size: 112)),
                          const SizedBox(height: 16),
                          Text(
                            l.loginEyebrow,
                            style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.tertiary, letterSpacing: 1),
                          ),
                          const SizedBox(height: 6),
                          Text.rich(
                            TextSpan(children: [
                              TextSpan(text: l.loginTitleStart),
                              TextSpan(
                                  text: l.loginTitleGreen,
                                  style: TextStyle(color: scheme.tertiary)),
                              TextSpan(
                                  text: l.loginTitleWarm,
                                  style: TextStyle(
                                      color: colors.loginWarmOatCream)),
                            ]),
                            style: theme.textTheme.displayMedium,
                          ),
                          Text(l.loginSubtitle,
                              style: GbCustomerText.muted(context)),
                          const SizedBox(height: 20),
                          _RegistrationRoleSelector(
                            customerLabel: l.roleCustomer,
                            ownerLabel: l.roleOwner,
                            ownerSelected: registerAsOwner,
                            onChanged: (owner) =>
                                setState(() => registerAsOwner = owner),
                          ),
                          const SizedBox(height: 16),
                          GbLabeledField(
                              label: l.email,
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              textDirection: TextDirection.ltr,
                              error: msg(emailErr)),
                          const SizedBox(height: 12),
                          GbLabeledField(
                              label: l.password,
                              controller: pw,
                              obscure: !passwordVisible,
                              textDirection: TextDirection.ltr,
                              error: msg(pwErr),
                              trailingLabel: TextButton(
                                  key: const ValueKey<String>(
                                      'login-forgot-password'),
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => ForgotPasswordScreen(
                                              initialEmail: email.text))),
                                  style: TextButton.styleFrom(
                                      foregroundColor: colors.amberInk,
                                      padding: EdgeInsets.zero,
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap),
                                  child: Text(l.loginForgotShort)),
                              suffix: IconButton(
                                  onPressed: () => setState(
                                      () => passwordVisible = !passwordVisible),
                                  icon: Icon(
                                      passwordVisible
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                      color: scheme.onSurfaceVariant))),
                          if (err != null)
                            Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(errorText(l, err!),
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(color: scheme.error))),
                          const SizedBox(height: 16),
                          GbPillButton(
                              onPressed: auth.busy ? null : submit,
                              label: l.signIn),
                          if (auth.demoEnabled) ...[
                            const SizedBox(height: 16),
                            Text(l.demoAccounts,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    letterSpacing: 1)),
                            const SizedBox(height: 8),
                            Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 8,
                                children: [
                                  for (final r in Role.values)
                                    ActionChip(
                                        key: ValueKey<String>(
                                            'demo-role-${r.name}'),
                                        label: Text(roleLabel(l, r)),
                                        onPressed: () => demo(r)),
                                ]),
                          ],
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l.loginFooterPrompt,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant)),
                    TextButton(
                      key: const ValueKey<String>('login-create-account'),
                      onPressed: openRegistration,
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.tertiary,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(l.loginCreateAccount,
                          style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.tertiary,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.none)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegistrationRoleSelector extends StatelessWidget {
  const _RegistrationRoleSelector({
    required this.customerLabel,
    required this.ownerLabel,
    required this.ownerSelected,
    required this.onChanged,
  });

  final String customerLabel;
  final String ownerLabel;
  final bool ownerSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Row(children: [
        _RoleOption(
            label: customerLabel,
            selected: !ownerSelected,
            onTap: () => onChanged(false)),
        _RoleOption(
            label: ownerLabel,
            selected: ownerSelected,
            onTap: () => onChanged(true)),
      ]),
    );
  }
}

class _RoleOption extends StatelessWidget {
  const _RoleOption(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey('registration-role-$label'),
            borderRadius: BorderRadius.circular(9999),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: selected ? s.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(9999),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: selected ? s.onPrimary : s.onSurfaceVariant,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
