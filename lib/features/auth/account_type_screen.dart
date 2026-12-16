import 'package:flutter/material.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/features/auth/owner_register_screen.dart';
import 'package:gobarber/features/auth/register_screen.dart';

/// First step of sign-up: the person says who they are. This only picks the form; it grants no
/// role. A barber becomes an employee by accepting an invitation, an owner after admin approval.
class AccountTypeScreen extends StatelessWidget {
  const AccountTypeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget option(
            IconData icon, String title, String subtitle, Widget screen) =>
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Icon(icon, color: C.amber, size: 32),
            title: Text(title,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(subtitle, style: muted),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => screen)),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.createAccount)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l.accountTypeQuestion, style: muted),
                    const SizedBox(height: 16),
                    option(Icons.search, l.roleCustomer,
                        l.accountTypeCustomerHint, const RegisterScreen()),
                    option(
                        Icons.content_cut,
                        l.accountTypeEmployee,
                        l.accountTypeBarberHint,
                        const RegisterScreen(barber: true)),
                    option(Icons.storefront, l.accountTypeOwner,
                        l.accountTypeOwnerHint, const OwnerRegisterScreen()),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}
