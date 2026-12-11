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
import 'package:gobarber/data/firebase/firestore_appointment_repository.dart';
import 'package:gobarber/data/firebase/firestore_catalog_repository.dart';
import 'package:gobarber/data/firebase/firestore_invitation_repository.dart';
import 'package:gobarber/data/firebase/firestore_shop_repository.dart';
import 'package:gobarber/data/memory/memory_invitation_repository.dart';
import 'package:gobarber/providers/invitation_provider.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/data/identity/store_owner_application_repository.dart';
import 'package:gobarber/data/memory/memory_identity_store.dart';
import 'package:gobarber/data/memory/memory_repositories.dart';
import 'package:gobarber/data/unavailable_repositories.dart';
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

/// Role-independent repository wiring. Data loads begin only after auth restoration completes.
class AppDependencies {
  AppDependencies({
    required this.auth,
    required this.catalog,
    required this.appointments,
    required this.ownerApplications,
    required this.invitations,
    required this.shops,
  });
  final AuthRepository auth;
  final CatalogRepository catalog;
  final AppointmentRepository appointments;
  final OwnerApplicationRepository ownerApplications;
  final InvitationRepository invitations;
  final ShopRepository shops;

  /// In-memory catalog/appointments. Auth defaults to "disabled" (tests / unsupported platforms).
  /// [identity] backs owner applications; by default a private in-memory store.
  factory AppDependencies.memory({AuthRepository? auth, IdentityStore? identity, InvitationRepository? invitations, ShopRepository? shops}) {
    final db = MemoryDb();
    final store = identity ?? MemoryIdentityStore();
    return AppDependencies(
        auth: auth ?? const DisabledAuthRepository(),
        catalog: MemoryCatalogRepository(db),
        appointments: MemoryAppointmentRepository(db),
        ownerApplications: StoreOwnerApplicationRepository(store),
        invitations: invitations ??
            MemoryInvitationRepository(store is MemoryIdentityStore ? store : MemoryIdentityStore()),
        shops: shops ?? const MemoryShopRepository());
  }

  /// Selects memory repositories for mock mode and Firestore-backed repositories otherwise.
  factory AppDependencies.fromConfig({required bool firebaseReady}) {
    if (AppConfig.useMockData && !firebaseReady) return AppDependencies.memory();
    if (!firebaseReady) return AppDependencies.unavailable();
    final identity = FirestoreIdentityStore();
    final shops = FirestoreShopRepository();
    final auth = BackendAuthRepository(FirebaseAuthBackend(), identity);
    if (AppConfig.useMockData) {
      return AppDependencies.memory(
          auth: auth, identity: identity, invitations: FirestoreInvitationRepository(), shops: shops);
    }
    return AppDependencies(
      auth: auth,
      catalog: FirestoreCatalogRepository(shops),
      appointments: FirestoreAppointmentRepository(),
      ownerApplications: StoreOwnerApplicationRepository(identity),
      invitations: FirestoreInvitationRepository(),
      shops: shops,
    );
  }

  factory AppDependencies.unavailable() => AppDependencies(
        auth: const UnavailableAuthRepository(),
        catalog: const UnavailableCatalogRepository(),
        appointments: const UnavailableAppointmentRepository(),
        ownerApplications: const UnavailableOwnerApplicationRepository(),
        invitations: const UnavailableInvitationRepository(),
        shops: const UnavailableShopRepository(),
      );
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
          ChangeNotifierProvider(create: (_) => CatalogProvider(deps.catalog)),
          ChangeNotifierProvider(create: (_) => AppointmentProvider(deps.appointments)),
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

/// Waits for auth, loads only the role's repositories, then routes to that role's shell.
/// Hiding screens is not security: real authorization is enforced by Firestore rules.
class _Gate extends StatefulWidget {
  const _Gate();

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  String? _dataLoadedFor;
  String? _dataReadyFor;

  String _ensureRoleData(AppUser user, CatalogProvider catalog, AppointmentProvider appointments) {
    final hasPendingOwnerApplication = user.role == Role.customer &&
        user.ownerApplication != null && user.ownerApplication != ApplicationStatus.approved;
    final needsCatalog = !hasPendingOwnerApplication &&
        (user.role == Role.customer || user.role == Role.owner);
    final needsAppointments = !hasPendingOwnerApplication &&
        (user.role == Role.customer || user.role == Role.employee || user.role == Role.owner);
    final key = '${user.id}|${user.role.name}|${user.shopId}|${user.ownerApplication}|$needsCatalog|$needsAppointments';
    if (_dataLoadedFor == key) return key;
    _dataLoadedFor = key;
    _dataReadyFor = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final activeUser = context.read<AuthProvider>().user;
      if (activeUser == null || activeUser.id != user.id || activeUser.role != user.role ||
          activeUser.shopId != user.shopId || activeUser.ownerApplication != user.ownerApplication) {
        return;
      }
      await Future.wait([
        if (needsCatalog)
          catalog.load(shopId: user.role == Role.owner ? user.shopId : null)
        else
          Future<void>.sync(catalog.clear),
        if (needsAppointments)
          appointments.load(user)
        else
          Future<void>.sync(appointments.clear),
      ]);
      if (mounted) setState(() => _dataReadyFor = key);
    });
    return key;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final cat = context.watch<CatalogProvider>();
    final ap = context.watch<AppointmentProvider>();
    if (auth.initializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (user == null) {
      return const LoginScreen();
    }
    final pendingOwnerApplication = user.role == Role.customer &&
        user.ownerApplication != null && user.ownerApplication != ApplicationStatus.approved;
    if (pendingOwnerApplication) {
      return const OwnerStatusScreen();
    }
    final dataKey = _ensureRoleData(user, cat, ap);

    final needsCatalog = user.role == Role.customer || user.role == Role.owner;
    final needsAppointments = user.role == Role.customer || user.role == Role.owner || user.role == Role.employee;
    final requiredDataLoaded = (!needsCatalog || cat.loaded) && (!needsAppointments || ap.loaded);
    if (_dataReadyFor != dataKey || !requiredDataLoaded) {
      final err = cat.error ?? ap.error;
      return Scaffold(
        body: Center(
          child: err == null
              ? const CircularProgressIndicator()
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(errorText(context.l10n, err)),
                  const SizedBox(height: 12),
                  ElevatedButton(
                      onPressed: () => setState(() {
                        _dataLoadedFor = null;
                        _dataReadyFor = null;
                      }),
                      child: Text(context.l10n.retry)),
                ]),
        ),
      );
    }
    return switch (user.role) {
      Role.customer => const CustomerShell(),
      Role.employee => const EmployeeShell(),
      Role.owner => const OwnerShell(),
      Role.platformAdmin => const PlatformAdminShell(),
    };
  }
}
