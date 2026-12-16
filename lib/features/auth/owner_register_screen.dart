import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/validation/field_error_text.dart';
import 'package:gobarber/core/validation/validators.dart';
import 'package:gobarber/providers/auth_provider.dart';

/// Shop-owner registration: creates an account + a PENDING application. It never grants rights
/// by itself; a platform admin must approve it.
class OwnerRegisterScreen extends StatefulWidget {
  const OwnerRegisterScreen({super.key});
  @override
  State<OwnerRegisterScreen> createState() => _OwnerRegisterState();
}

class _OwnerRegisterState extends State<OwnerRegisterScreen> {
  final name = TextEditingController(),
      email = TextEditingController(),
      pw = TextEditingController(),
      shop = TextEditingController(),
      city = TextEditingController(),
      phone = TextEditingController();
  FieldError? nameErr, emailErr, pwErr, shopErr, cityErr, phoneErr;
  ErrorCode? err;

  @override
  void dispose() {
    for (final c in [name, email, pw, shop, city, phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    final l = context.l10n;
    final auth = context.read<AuthProvider>();
    setState(() {
      nameErr = validateName(name.text);
      emailErr = validateEmail(email.text);
      pwErr = validatePassword(pw.text);
      shopErr = validateName(shop.text);
      cityErr = validateName(city.text);
      phoneErr = validatePhone(phone.text);
      err = null;
    });
    if ([nameErr, emailErr, pwErr, shopErr, cityErr, phoneErr]
        .any((e) => e != null)) return;
    final ok = await auth.registerOwner(
        ownerName: name.text,
        email: email.text,
        password: pw.text,
        shopName: shop.text,
        city: city.text,
        phone: phone.text,
        languageCode: l.localeName);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context)
          .popUntil((r) => r.isFirst); // the app gate shows the pending screen
    } else {
      setState(() => err = auth.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final busy = context.watch<AuthProvider>().busy;
    String? msg(FieldError? e) => e == null ? null : fieldErrorText(l, e);
    Widget field(TextEditingController c, String hint, FieldError? e,
            {TextInputType? type,
            bool obscure = false,
            bool ltr = false,
            String? helper}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
              controller: c,
              keyboardType: type,
              obscureText: obscure,
              autocorrect: !(ltr || obscure),
              textDirection: ltr ? TextDirection.ltr : null,
              decoration: InputDecoration(
                  hintText: hint, helperText: helper, errorText: msg(e))),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.ownerRegisterTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l.ownerRegisterIntro, style: muted),
                    const SizedBox(height: 16),
                    field(name, l.fullName, nameErr),
                    field(email, l.email, emailErr,
                        type: TextInputType.emailAddress, ltr: true),
                    field(pw, l.password, pwErr,
                        obscure: true, ltr: true, helper: l.passwordRules),
                    field(shop, l.shopName, shopErr),
                    field(city, l.shopCity, cityErr),
                    field(phone, l.shopPhone, phoneErr,
                        type: TextInputType.phone, ltr: true),
                    if (err != null)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(errorText(l, err!),
                              style: const TextStyle(color: C.err))),
                    ElevatedButton(
                        onPressed: busy ? null : submit,
                        child: Text(l.ownerSubmit)),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}
