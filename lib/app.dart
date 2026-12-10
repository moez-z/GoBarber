import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gobarber/core/config/app_config.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/data/auth/backend_auth_repository.dart';
import 'package:gobarber/data/auth/disabled_auth_repository.dart';
import 'package:gobarber/data/firebase/firebase_auth_backend.dart';
import 'package:gobarber/data/firebase/firestore_identity_store.dart';
import 'package:gobarber/data/firebase/firestore_invitation_repository.dart';
import 'package:gobarber/data/memory/memory_invitation_repository.dart';
import 'package:gobarber/providers/invitation_provider.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/data/identity/store_owner_application_repository.dart';
import 'package:gobarber/data/memory/memory_identity_store.dart';
import 'package:gobarber/data/memory/memory_repositories.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/features/auth/login_screen.dart';
import 'package:gobarber/features/auth/verification_banner.dart';
import 'package:gobarber/features/auth/owner_status_screen.dart';
import 'package:gobarber/features/customer/customer_shell.dart';
import 'package:gobarber/features/employee/employee_shell.dart';
import 'package:gobarber/features/owner/owner_shell.dart';
import 'package:gobarber/features/platform_admin/platform_admin_shell.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/catalog_provider.dart';
import 'package:gobarber/providers/locale_provider.dart';
import 'package:gobarber/providers/owner_application_provider.dart';

/// The repositories the app runs on. Swap this factory for Firebase repositories in Phase 3.
class AppDependencies {
  AppDependencies({
    required this.auth,
    required this.catalog,
    required this.appointments,
    required this.ownerApplications,
    required this.invitations,
  });
  final AuthRepository auth;
  final CatalogRepository catalog;
  final AppointmentRepository appointments;
  final OwnerApplicationRepository ownerApplications;
  final InvitationRepository invitations;

  /// In-memory catalog/appointments. Auth defaults to "disabled" (tests / unsupported platforms).
  /// [identity] backs owner applications; by default a private in-memory store.
  factory AppDependencies.memory({AuthRepository? auth, IdentityStore? identity, InvitationRepository? invitations}) {
    final db = MemoryDb();
    final store = identity ?? MemoryIdentityStore();
    return AppDependencies(
        auth: auth ?? const DisabledAuthRepository(),
        catalog: MemoryCatalogRepository(db),
        appointments: MemoryAppointmentRepository(db),
        ownerApplications: StoreOwnerApplicationRepository(store),
        invitations: invitations ??
            MemoryInvitationRepository(store is MemoryIdentityStore ? store : MemoryIdentityStore()));
  }

  /// Real Firebase authentication + Firestore identity data (profiles, roles, owner applications)
  /// when Firebase initialized; catalog and appointments are still in memory (Phase 3).
  factory AppDependencies.fromConfig({required bool firebaseReady}) {
    if (!AppConfig.useMockData) {
      throw StateError('Firestore repositories are not implemented yet (Phase 3). Use USE_MOCK_DATA=true.');
    }
    if (!firebaseReady) return AppDependencies.memory();
    final identity = FirestoreIdentityStore();
    return AppDependencies.memory(
        auth: BackendAuthRepository(FirebaseAuthBackend(), identity),
        identity: identity,
        invitations: FirestoreInvitationRepository());
  }
}

class GoBarberApp extends StatelessWidget {
  const GoBarberApp({super.key, required this.deps, this.useGoogleFonts = true, this.demoEnabled});
  final AppDependencies deps;
  final bool useGoogleFonts;

  /// Overrides AppConfig.demoEnabled (tests only). Null = use the build configuration.
  final bool? demoEnabled;

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider(deps.auth, demoEnabled: demoEnabled)),
          ChangeNotifierProvider(create: (_) => CatalogProvider(deps.catalog)..load()),
          ChangeNotifierProvider(create: (_) => AppointmentProvider(deps.appointments)..load()),
          ChangeNotifierProvider(create: (_) => OwnerApplicationProvider(deps.ownerApplications)),
          ChangeNotifierProvider(create: (_) => InvitationProvider(deps.invitations)),
        ],
        child: _AppView(useGoogleFonts: useGoogleFonts),
      );
}

class _AppView extends StatelessWidget {
  const _AppView({required this.useGoogleFonts});
  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context) {
    final chosen = context.watch<LocaleProvider>().locale;
    final code = chosen?.languageCode ?? WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final lang = code == 'ar' ? 'ar' : 'fr';
    return MaterialApp(
      title: 'GoBarber',
      debugShowCheckedModeBanner: false,
      theme: appTheme(lang, googleFonts: useGoogleFonts),
      locale: chosen,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      localeResolutionCallback: (locale, supported) {
        for (final s in supported) {
          if (s.languageCode == locale?.languageCode) return s;
        }
        return const Locale('fr');
      },
      builder: (context, child) {
        final u = context.watch<AuthProvider>().user;
        final banner = u != null && !u.isDemo && !u.emailVerified;
        // Same widget structure whether or not the banner shows, so navigation state survives.
        return Column(children: [
          const VerificationBanner(),
          Expanded(
              child: MediaQuery.removePadding(
                  context: context, removeTop: banner, child: child ?? const SizedBox.shrink())),
        ]);
      },
      home: const _Gate(),
    );
  }
}

/// Shows a loader while data loads, then routes by role (customer / employee / owner / platformAdmin).
/// Hiding screens is NOT security: real authorization is enforced by Firestore rules in Phase 3.
class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final cat = context.watch<CatalogProvider>();
    final ap = context.watch<AppointmentProvider>();
    if (auth.initializing || !(cat.loaded && ap.loaded)) {
      final err = cat.error ?? ap.error;
      return Scaffold(
        body: Center(
          child: err == null
              ? const CircularProgressIndicator()
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(errorText(context.l10n, err)),
                  const SizedBox(height: 12),
                  ElevatedButton(
                      onPressed: () {
                        cat.load();
                        ap.load();
                      },
                      child: Text(context.l10n.retry)),
                ]),
        ),
      );
    }
    if (user != null &&
        user.role == Role.customer &&
        !user.isDemo &&
        user.ownerApplication != null &&
        user.ownerApplication != ApplicationStatus.approved) {
      // Applied to open a shop, not approved yet (or rejected): show the status instead of the app.
      return const OwnerStatusScreen();
    }
    return switch (user?.role) {
      null => const LoginScreen(),
      Role.customer => const CustomerShell(),
      Role.employee => const EmployeeShell(),
      Role.owner => const OwnerShell(),
      Role.platformAdmin => const PlatformAdminShell(),
    };
  }
}
