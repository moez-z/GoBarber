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
import 'package:gobarber/features/auth/account_type_screen.dart';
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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final auth = context.watch<AuthProvider>();
    String? msg(FieldError? e) => e == null ? null : fieldErrorText(l, e);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<GoBarberColors>() ?? GoBarberColors.light;
    return GbScaffold(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: const LanguageMenu(chip: true)),
                  const SizedBox(height: 32),
                  const Center(child: GbBrandTile()),
                  const SizedBox(height: 12),
                  Text('GoBarber',
                      textAlign: TextAlign.center,
                      style: GbCustomerText.page(context)),
                  Text(l.tagline,
                      textAlign: TextAlign.center,
                      style: GbCustomerText.muted(context)),
                  const SizedBox(height: 28),
                  GbCard(
                      salon: true,
                      padding: const EdgeInsets.all(24),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GbLabeledField(
                                label: l.email,
                                controller: email,
                                keyboardType: TextInputType.emailAddress,
                                textDirection: TextDirection.ltr,
                                error: msg(emailErr)),
                            const SizedBox(height: 20),
                            GbLabeledField(
                                label: l.password,
                                controller: pw,
                                obscure: !passwordVisible,
                                textDirection: TextDirection.ltr,
                                error: msg(pwErr),
                                trailingLabel: TextButton(
                                    onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                ForgotPasswordScreen(
                                                    initialEmail: email.text))),
                                    style: TextButton.styleFrom(
                                        foregroundColor: colors.amberInk,
                                        padding: EdgeInsets.zero,
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap),
                                    child: Text(l.forgotPassword)),
                                suffix: IconButton(
                                    onPressed: () => setState(() =>
                                        passwordVisible = !passwordVisible),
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
                            const SizedBox(height: 20),
                            GbPillButton(
                                onPressed: auth.busy ? null : submit,
                                label: l.signIn),
                          ])),
                  TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AccountTypeScreen())),
                      child: Text(l.newCustomer,
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline))),
                  if (auth.demoEnabled) ...[
                    const SizedBox(height: 16),
                    Text(l.demoAccounts,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant, letterSpacing: 1)),
                    const SizedBox(height: 8),
                    Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          for (final r in Role.values)
                            ActionChip(
                                label: Text(roleLabel(l, r)),
                                onPressed: () => demo(r)),
                        ]),
                  ],
                ]),
          ),
        ),
      ),
    );
  }
}
