import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/validation/field_error_text.dart';
import 'package:gobarber/core/validation/validators.dart';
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
  Widget build(BuildContext context) {
    final l = context.l10n;
    final busy = context.watch<AuthProvider>().busy;
    String? msg(FieldError? e) => e == null ? null : fieldErrorText(l, e);
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.barber ? l.employeeSignupTitle : l.roleCustomer)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.barber) ...[
                      Text(l.barberRegisterIntro, style: muted),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                        controller: name,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                            hintText: l.fullName, errorText: msg(nameErr))),
                    const SizedBox(height: 12),
                    TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(
                            hintText: l.email, errorText: msg(emailErr))),
                    const SizedBox(height: 12),
                    TextField(
                        controller: pw,
                        obscureText: true,
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(
                            hintText: l.password,
                            helperText: l.passwordRules,
                            errorText: msg(pwErr))),
                    if (err != null)
                      Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(errorText(l, err!),
                              style: const TextStyle(color: C.err))),
                    const SizedBox(height: 20),
                    ElevatedButton(
                        onPressed: busy ? null : submit,
                        child: Text(l.createAccount)),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}
