import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/validation/field_error_text.dart';
import 'package:gobarber/core/validation/validators.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/features/auth/auth_style.dart';
import 'package:gobarber/features/auth/owner_register_screen.dart';
import 'package:gobarber/providers/auth_provider.dart';

/// Registration for a client or a barber. Both create a CUSTOMER account; a barber is told how to
/// join a shop (the owner invites this e-mail, the barber accepts the invitation).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.barber = false});
  final bool barber;
  @override
  State<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends State<RegisterScreen> {
  final name = TextEditingController(),
      email = TextEditingController(),
      pw = TextEditingController();
  FieldError? nameErr, emailErr, pwErr;
  ErrorCode? err;
  bool passwordVisible = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    pw.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final l = context.l10n;
    final auth = context.read<AuthProvider>();
    setState(() {
      nameErr = validateName(name.text);
      emailErr = validateEmail(email.text);
      pwErr = validatePassword(pw.text);
      err = null;
    });
    if (nameErr != null || emailErr != null || pwErr != null) return;
    final ok = await auth.register(name.text, email.text, pw.text,
        languageCode: l.localeName);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context)
          .popUntil((r) => r.isFirst); // the app gate shows the new session
    } else {
      setState(() => err = auth.error);
    }
  }

  @override
  Widget build(BuildContext context) =>
      Theme(data: authTheme(Theme.of(context)), child: Builder(builder: _page));

  Widget _page(BuildContext context) {
    final l = context.l10n;
    final busy = context.watch<AuthProvider>().busy;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<GoBarberColors>() ?? GoBarberColors.light;
    String? msg(FieldError? e) => e == null ? null : fieldErrorText(l, e);
    final header = ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      child: DecoratedBox(
        decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [Color(0xFFF3ECE3), Color(0xFFBE9A9B)])),
        child: Stack(children: [
          PositionedDirectional(
              end: 24,
              bottom: 0,
              child: Image.asset('assets/images/barber_tools.png',
                  height: 104, excludeFromSemantics: true)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Row(children: [
                          GbIconButton(
                              icon: Icons.arrow_back,
                              tooltip: MaterialLocalizations.of(context)
                                  .backButtonTooltip,
                              onPressed: () =>
                                  Navigator.of(context).maybePop()),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(
                                    widget.barber
                                        ? l.roleEmployee
                                        : l.registrationCustomerEyebrow,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                        color: const Color(0xFF8C4A52), letterSpacing: 1)),
                                Text(
                                    widget.barber
                                        ? l.employeeSignupTitle
                                        : l.roleCustomer,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                            color: scheme.onSurface,
                                            fontWeight: FontWeight.w700)),
                              ])),
                          // Room for the artwork behind the header.
                          const SizedBox(width: 150),
                        ]),
            ),
          ),
        ]),
      ),
    );
    return Scaffold(
      backgroundColor: authCanvas,
      body: Column(
        children: [
          header,
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!widget.barber) ...[
                          Text.rich(
                              TextSpan(children: [
                                TextSpan(
                                    text: l.registrationCustomerHeadlineStart),
                                TextSpan(
                                    text:
                                        '\n${l.registrationCustomerHeadlineEnd}',
                                    style: const TextStyle(color: authAccent)),
                              ]),
                              style: theme.textTheme.headlineLarge?.copyWith(
                                  color: scheme.onSurface,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 12),
                          Text(l.registrationCustomerDescription,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: scheme.onSurfaceVariant)),
                          const SizedBox(height: 24),
                        ] else ...[
                          const SizedBox(height: 24),
                          Text(l.barberRegisterIntro,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: scheme.onSurfaceVariant)),
                          const SizedBox(height: 20),
                        ],
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              color: scheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x1F3A0A14),
                                    blurRadius: 24,
                                    offset: Offset(0, 8)),
                              ]),
                          child: Column(children: [
                            GbLabeledField(
                                label: l.fullName,
                                controller: name,
                                textCapitalization: TextCapitalization.words,
                                hintText: l.registrationNameHint,
                                prefixIcon: Icons.person_outline,
                                error: msg(nameErr)),
                            const SizedBox(height: 16),
                            GbLabeledField(
                                label: l.email,
                                controller: email,
                                keyboardType: TextInputType.emailAddress,
                                textDirection: TextDirection.ltr,
                                hintText: l.registrationEmailHint,
                                prefixIcon: Icons.mail_outline,
                                error: msg(emailErr)),
                            const SizedBox(height: 16),
                            GbLabeledField(
                                label: l.password,
                                controller: pw,
                                obscure: !passwordVisible,
                                textDirection: TextDirection.ltr,
                                hintText: '••••••••',
                                prefixIcon: Icons.lock_outline,
                                suffix: IconButton(
                                    onPressed: () => setState(() =>
                                        passwordVisible = !passwordVisible),
                                    icon: Icon(passwordVisible
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined)),
                                error: null),
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Row(children: [
                                Icon(
                                    pwErr == null
                                        ? Icons.info_outline
                                        : Icons.error_outline,
                                    size: 14,
                                    color: pwErr == null
                                        ? colors.amberInk
                                        : scheme.error),
                                const SizedBox(width: 6),
                                Expanded(
                                    child: Text(
                                        pwErr == null
                                            ? l.passwordRules
                                            : msg(pwErr)!,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                                color: pwErr == null
                                                    ? scheme.onSurfaceVariant
                                                    : scheme.error))),
                              ]),
                            ),
                            if (err != null)
                              Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(errorText(l, err!),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: scheme.error))),
                            const SizedBox(height: 20),
                            GbPillButton(
                                onPressed: busy ? null : submit,
                                label: l.createAccount),
                          ]),
                        ),
                      ]),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(l.haveAccount,
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant)),
                          TextButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                              child: Text(l.signIn,
                                  style: const TextStyle(
                                      decoration: TextDecoration.underline))),
                        ]),
                    TextButton(
                        onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => const OwnerRegisterScreen())),
                        child: Text(l.ownerRegisterLink,
                            style: const TextStyle(
                                decoration: TextDecoration.underline))),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
