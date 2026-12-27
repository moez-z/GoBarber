import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/validation/field_error_text.dart';
import 'package:gobarber/core/validation/validators.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/features/auth/auth_style.dart';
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
  bool passwordVisible = false;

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
  Widget build(BuildContext context) =>
      Theme(data: authTheme(Theme.of(context)), child: Builder(builder: _page));

  Widget _page(BuildContext context) {
    final l = context.l10n;
    final busy = context.watch<AuthProvider>().busy;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    String? msg(FieldError? e) => e == null ? null : fieldErrorText(l, e);
    return Scaffold(
      backgroundColor: authCanvas,
      body: SafeArea(
        child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    GbIconButton(
                        size: 40,
                        icon: Icons.arrow_back,
                        tooltip:
                            MaterialLocalizations.of(context).backButtonTooltip,
                        onPressed: () => Navigator.of(context).maybePop()),
                    const SizedBox(width: 12),
                    Icon(Icons.content_cut, size: 34, color: scheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('GoBarber',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                  color: authInk, fontWeight: FontWeight.w700)),
                          Text(l.ownerRegisterTitle,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: scheme.onSurfaceVariant)),
                        ])),
                  ]),
                  const SizedBox(height: 20),
                  GbCard(
                    padding: const EdgeInsets.all(12),
                    surfaceColor: const Color(0xFFF3E3E1),
                    borderColor: const Color(0xFFD9B4B6),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.verified_user_outlined,
                              color: scheme.primary, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(l.ownerRegisterIntro,
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(color: scheme.onSurface))),
                        ]),
                  ),
                  const SizedBox(height: 16),
                  GbCard(
                    padding: const EdgeInsets.all(16),
                    borderColor: scheme.outlineVariant,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _OwnerSectionHeading(
                              title: l.registrationOwnerAccountStep,
                              step: '1 / 2'),
                          const SizedBox(height: 12),
                          GbLabeledField(
                              label: l.fullName,
                              controller: name,
                              textCapitalization: TextCapitalization.words,
                              hintText: l.registrationOwnerNameHint,
                              prefixIcon: Icons.person_outline,
                              error: msg(nameErr)),
                          const SizedBox(height: 12),
                          GbLabeledField(
                              label: l.email,
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              textDirection: TextDirection.ltr,
                              hintText: l.registrationOwnerEmailHint,
                              prefixIcon: Icons.mail_outline,
                              error: msg(emailErr)),
                          const SizedBox(height: 12),
                          GbLabeledField(
                              label: l.password,
                              controller: pw,
                              obscure: !passwordVisible,
                              textDirection: TextDirection.ltr,
                              hintText: '••••••••',
                              prefixIcon: Icons.lock_outline,
                              suffix: IconButton(
                                  onPressed: () => setState(
                                      () => passwordVisible = !passwordVisible),
                                  icon: Icon(passwordVisible
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined)),
                              error: null),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(children: [
                              Icon(
                                  pwErr == null
                                      ? Icons.info_outline
                                      : Icons.error_outline,
                                  size: 14,
                                  color: pwErr == null
                                      ? scheme.onSurfaceVariant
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
                        ]),
                  ),
                  const SizedBox(height: 12),
                  GbCard(
                    padding: const EdgeInsets.all(16),
                    borderColor: scheme.outlineVariant,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _OwnerSectionHeading(
                              title: l.registrationOwnerShopStep,
                              step: '2 / 2'),
                          const SizedBox(height: 12),
                          GbLabeledField(
                              label: l.shopName,
                              controller: shop,
                              hintText: l.registrationShopNameHint,
                              prefixIcon: Icons.storefront_outlined,
                              error: msg(shopErr)),
                          const SizedBox(height: 12),
                          GbLabeledField(
                              label: l.shopCity,
                              controller: city,
                              hintText: l.registrationCityHint,
                              prefixIcon: Icons.location_on_outlined,
                              error: msg(cityErr)),
                          const SizedBox(height: 12),
                          GbLabeledField(
                              label: l.shopPhone,
                              controller: phone,
                              keyboardType: TextInputType.phone,
                              textDirection: TextDirection.ltr,
                              hintText: l.registrationPhoneHint,
                              prefixIcon: Icons.phone_outlined,
                              error: msg(phoneErr)),
                        ]),
                  ),
                  if (err != null)
                    Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(errorText(l, err!),
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: scheme.error))),
                  const SizedBox(height: 16),
                  GbPillButton(
                      onPressed: busy ? null : submit, label: l.ownerSubmit),
                  const SizedBox(height: 8),
                  Text(l.registrationOwnerApprovalNote,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                ]),
          ),
        ),
      ),
      ),
    );
  }
}

class _OwnerSectionHeading extends StatelessWidget {
  const _OwnerSectionHeading({required this.title, required this.step});
  final String title;
  final String step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(children: [
      Expanded(
          child: Text(title,
              style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onSurface, fontWeight: FontWeight.w600))),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
            color: const Color(0xFFF6E7D2),
            border: Border.all(color: const Color(0xFFCDA777)),
            borderRadius: BorderRadius.circular(20)),
        child: Text(step,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.labelSmall
                ?.copyWith(color: const Color(0xFF7A5324))),
      ),
    ]);
  }
}
