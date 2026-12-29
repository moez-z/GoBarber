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

const _loginCanvas = Color(0xFFFAF5EF);
const _loginAccent = Color(0xFFB86F45);
const _loginInk = Color(0xFF3A0A14);
const _loginField = Color(0xFFFDF9F4);
const _loginBorder = Color(0xFFE2D6CC);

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

  Widget _fieldLabel(String text, ThemeData theme) => Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: _loginInk,
          fontWeight: FontWeight.w700,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final auth = context.watch<AuthProvider>();
    String? msg(FieldError? e) => e == null ? null : fieldErrorText(l, e);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final formDecoration = InputDecoration(
      filled: true,
      fillColor: _loginField,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _loginBorder)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _loginAccent, width: 1.5)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.5)),
    );
    return Scaffold(
      backgroundColor: _loginCanvas,
      extendBodyBehindAppBar: true,
      body: LayoutBuilder(builder: (context, viewport) {
        final heroHeight = viewport.maxHeight * 0.45;
        return SingleChildScrollView(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: heroHeight + 24,
                child: Stack(clipBehavior: Clip.none, children: [
                  PositionedDirectional(
                    top: 0,
                    start: 0,
                    end: 0,
                    height: heroHeight,
                    child: ClipPath(
                      clipper: _HeroCurveClipper(),
                      child: Image.asset('assets/images/login_hero.jpg',
                          fit: BoxFit.cover,
                          alignment: const Alignment(0, 0.15)),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 20, 0),
                      child: Row(children: [
                        Text('GoBarber',
                            style: theme.textTheme.titleMedium?.copyWith(
                                color: _loginInk, fontWeight: FontWeight.w700)),
                        const Spacer(),
                        const LanguageMenu(chip: true),
                      ]),
                    ),
                  ),
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    bottom: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: _loginCanvas,
                          border: Border.all(
                              color: const Color(0xFFE8CDB0), width: 1.5),
                          borderRadius: BorderRadius.circular(35),
                        ),
                        child: const GbLogo(size: 96),
                      ),
                    ),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l.loginEyebrow,
                            style: theme.textTheme.labelSmall?.copyWith(
                                color: _loginAccent, letterSpacing: 1.2)),
                        const SizedBox(height: 6),
                        Text.rich(
                          TextSpan(children: [
                            TextSpan(
                                text: l.loginTitleStart,
                                style: const TextStyle(color: _loginInk)),
                            TextSpan(
                                text: l.loginTitleGreen,
                                style: const TextStyle(color: _loginAccent)),
                            TextSpan(
                                text: l.loginTitleWarm,
                                style: const TextStyle(
                                    color: Color.fromRGBO(184, 111, 69, 1))),
                          ]),
                          style: theme.textTheme.displayMedium,
                        ),
                        Text(l.loginSubtitle,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: const Color(0xFF685A55))),
                        const SizedBox(height: 20),
                        _RegistrationRoleSelector(
                          customerLabel: l.roleCustomer,
                          ownerLabel: l.roleOwner,
                          ownerSelected: registerAsOwner,
                          onChanged: (owner) =>
                              setState(() => registerAsOwner = owner),
                        ),
                        const SizedBox(height: 18),
                        _fieldLabel(l.email, theme),
                        const SizedBox(height: 6),
                        TextField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodyMedium,
                          decoration:
                              formDecoration.copyWith(errorText: msg(emailErr)),
                        ),
                        const SizedBox(height: 16),
                        Row(children: [
                          Expanded(child: _fieldLabel(l.password, theme)),
                          TextButton(
                              key: const ValueKey<String>(
                                  'login-forgot-password'),
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => ForgotPasswordScreen(
                                          initialEmail: email.text))),
                              style: TextButton.styleFrom(
                                  foregroundColor: _loginInk,
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap),
                              child: Text(l.loginForgotShort)),
                        ]),
                        const SizedBox(height: 6),
                        TextField(
                          controller: pw,
                          obscureText: !passwordVisible,
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodyMedium,
                          decoration: formDecoration.copyWith(
                            errorText: msg(pwErr),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                  () => passwordVisible = !passwordVisible),
                              icon: Icon(passwordVisible
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                            ),
                          ),
                        ),
                        if (err != null) ...[
                          const SizedBox(height: 10),
                          Text(errorText(l, err!),
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: scheme.error)),
                        ],
                        const SizedBox(height: 10),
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
                        const SizedBox(height: 20),
                        Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(l.loginFooterPrompt,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: const Color.fromRGBO(
                                          104, 90, 85, 1))),
                              TextButton(
                                key: const ValueKey<String>(
                                    'login-create-account'),
                                onPressed: openRegistration,
                                style: TextButton.styleFrom(
                                  foregroundColor: _loginAccent,
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(l.loginCreateAccount,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                        color: const Color.fromRGBO(
                                            184, 111, 69, 1),
                                        fontWeight: FontWeight.w700,
                                        decoration: TextDecoration.none)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Divider(height: 1, color: scheme.outlineVariant),
                        const SizedBox(height: 12),
                        Text('© ${DateTime.now().year} GoBarber · Tunis',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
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

class _HeroCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..lineTo(0, size.height * .86)
    ..quadraticBezierTo(
        size.width * .5, size.height, size.width, size.height * .86)
    ..lineTo(size.width, 0)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
