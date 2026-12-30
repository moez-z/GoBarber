import 'dart:async';
import 'package:gobarber/core/settings/welcome_settings.dart';
import 'package:gobarber/features/auth/welcome_screen.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';
import 'package:gobarber/core/config/app_config.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/notifications/app_notifier.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/gb_logo_trace_loader.dart';
import 'package:gobarber/data/auth/backend_auth_repository.dart';
import 'package:gobarber/data/auth/disabled_auth_repository.dart';
import 'package:gobarber/data/firebase/firebase_auth_backend.dart';
import 'package:gobarber/data/firebase/firestore_identity_store.dart';
import 'package:gobarber/data/firebase/firestore_appointment_repository.dart';
import 'package:gobarber/data/firebase/firestore_catalog_repository.dart';
import 'package:gobarber/data/firebase/firestore_invitation_repository.dart';
import 'package:gobarber/data/firebase/firestore_shop_repository.dart';
import 'package:gobarber/data/firebase/firestore_portfolio_repository.dart';
import 'package:gobarber/data/memory/memory_portfolio_repository.dart';
import 'package:gobarber/data/memory/memory_invitation_repository.dart';
import 'package:gobarber/providers/invitation_provider.dart';
import 'package:gobarber/data/identity/identity_store.dart';
import 'package:gobarber/data/identity/store_owner_application_repository.dart';
import 'package:gobarber/data/identity/store_user_profile_repository.dart';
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
import 'package:gobarber/providers/shop_provider.dart';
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
    UserProfileRepository? profiles,
    PortfolioRepository? portfolio,
  })  : profiles = profiles ?? const UnavailableUserProfileRepository(),
        portfolio = portfolio ?? const UnavailablePortfolioRepository();
  final AuthRepository auth;
  final CatalogRepository catalog;
  final AppointmentRepository appointments;
  final OwnerApplicationRepository ownerApplications;
  final InvitationRepository invitations;
  final ShopRepository shops;
  final UserProfileRepository profiles;
  final PortfolioRepository portfolio;

  /// In-memory catalog/appointments. Auth defaults to "disabled" (tests / unsupported platforms).
  /// [identity] backs owner applications; by default a private in-memory store.
  factory AppDependencies.memory(
      {AuthRepository? auth,
      IdentityStore? identity,
      InvitationRepository? invitations,
      ShopRepository? shops}) {
    final db = MemoryDb();
    final store = identity ?? MemoryIdentityStore();
    final catalog = MemoryCatalogRepository(db);
    return AppDependencies(
        auth: auth ?? const DisabledAuthRepository(),
        catalog: catalog,
        portfolio: MemoryPortfolioRepository(catalog),
        appointments: MemoryAppointmentRepository(db),
        ownerApplications: StoreOwnerApplicationRepository(store),
        profiles: StoreUserProfileRepository(store),
        invitations: invitations ??
            MemoryInvitationRepository(
                store is MemoryIdentityStore ? store : MemoryIdentityStore()),
        shops: shops ?? MemoryShopRepository(db));
  }

  /// Selects memory repositories for mock mode and Firestore-backed repositories otherwise.
  factory AppDependencies.fromConfig({required bool firebaseReady}) {
    if (AppConfig.useMockData && !firebaseReady) {
      return AppDependencies.memory();
    }
    if (!firebaseReady) return AppDependencies.unavailable();
    final identity = FirestoreIdentityStore();
    final shops = FirestoreShopRepository();
    final auth = BackendAuthRepository(FirebaseAuthBackend(), identity);
    if (AppConfig.useMockData) {
      return AppDependencies.memory(
          auth: auth,
          identity: identity,
          invitations: FirestoreInvitationRepository(),
          shops: shops);
    }
    return AppDependencies(
      auth: auth,
      catalog: FirestoreCatalogRepository(shops),
      appointments: FirestoreAppointmentRepository(),
      ownerApplications: StoreOwnerApplicationRepository(identity),
      profiles: StoreUserProfileRepository(identity),
      portfolio: FirestorePortfolioRepository(),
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
  const GoBarberApp(
      {super.key,
      required this.deps,
      this.useGoogleFonts = true,
      this.showWelcome = false,
      this.onWelcomeSeen,
      this.onReady,
      this.demoEnabled});
  final AppDependencies deps;
  final bool useGoogleFonts;
  final bool showWelcome;
  final Future<void> Function()? onWelcomeSeen;

  /// Called once the first real screen can be shown; true if it is the login screen.
  final ValueChanged<bool>? onReady;

  /// Overrides AppConfig.demoEnabled (tests only). Null = use the build configuration.
  final bool? demoEnabled;

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider(
              create: (_) => AuthProvider(deps.auth, demoEnabled: demoEnabled)),
          ChangeNotifierProvider(create: (_) => CatalogProvider(deps.catalog)),
          ChangeNotifierProvider(create: (_) => ShopProvider(deps.shops)),
          ChangeNotifierProvider(
              create: (_) => AppointmentProvider(deps.appointments)),
          ChangeNotifierProvider(
              create: (_) => OwnerApplicationProvider(deps.ownerApplications)),
          ChangeNotifierProvider(
              create: (_) => InvitationProvider(deps.invitations)),
          Provider<UserProfileRepository>.value(value: deps.profiles),
          Provider<PortfolioRepository>.value(value: deps.portfolio),
          Provider<CatalogRepository>.value(value: deps.catalog),
        ],
        child: _PushTokenRegistration(
            child: _AppView(
                useGoogleFonts: useGoogleFonts,
                showWelcome: showWelcome,
                onWelcomeSeen: onWelcomeSeen,
                onReady: onReady)),
      );
}

class _PushTokenRegistration extends StatefulWidget {
  const _PushTokenRegistration({required this.child});
  final Widget child;

  @override
  State<_PushTokenRegistration> createState() => _PushTokenRegistrationState();
}

class _PushTokenRegistrationState extends State<_PushTokenRegistration> {
  String? _activeUid;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final uid = user != null && user.role == Role.customer && !user.isDemo
        ? user.id
        : null;
    if (uid != _activeUid) {
      _activeUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) => _register(uid));
    }
    return widget.child;
  }

  Future<void> _register(String? uid) async {
    await _tokenSubscription?.cancel();
    await _messageSubscription?.cancel();
    _tokenSubscription = null;
    _messageSubscription = null;
    if (uid == null || !mounted || Firebase.apps.isEmpty) return;
    if (kIsWeb && AppConfig.firebaseWebVapidKey.isEmpty) {
      debugPrint(
          'Push notifications disabled on web: configure FIREBASE_WEB_VAPID_KEY.');
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission();
      if (permission.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('Push notification permission was denied.');
        return;
      }
      _tokenSubscription = messaging.onRegistered.listen((fid) {
        unawaited(_saveToken(uid, fid).catchError((Object error) {
          debugPrint('Could not update push token: $error');
        }));
      });
      _messageSubscription = FirebaseMessaging.onMessage.listen((message) {
        final body = message.notification?.body;
        if (body != null) {
          AppNotifier.info(body, title: message.notification?.title);
        }
      });
      await messaging.register(
          vapidKey: kIsWeb ? AppConfig.firebaseWebVapidKey : null);
    } catch (error) {
      debugPrint('Push notification setup failed: $error');
    }
  }

  Future<void> _saveToken(String uid, String token) async {
    final platform = kIsWeb
        ? 'web'
        : switch (defaultTargetPlatform) {
            TargetPlatform.android => 'android',
            TargetPlatform.iOS => 'ios',
            _ => 'web',
          };
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notificationTokens')
        .doc(token)
        .set({
      'token': token,
      'platform': platform,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  void dispose() {
    _tokenSubscription?.cancel();
    _messageSubscription?.cancel();
    super.dispose();
  }
}

class _AppView extends StatelessWidget {
  const _AppView(
      {required this.useGoogleFonts,
      required this.showWelcome,
      this.onWelcomeSeen,
      this.onReady});
  final bool useGoogleFonts;
  final bool showWelcome;
  final Future<void> Function()? onWelcomeSeen;
  final ValueChanged<bool>? onReady;

  @override
  Widget build(BuildContext context) {
    final chosen = context.watch<LocaleProvider>().locale;
    final preferredLanguage = context.watch<AuthProvider>().user?.languageCode;
    final locale = chosen ??
        (preferredLanguage == null ? null : Locale(preferredLanguage));
    final code = locale?.languageCode ??
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final lang = code == 'ar' ? 'ar' : 'fr';
    return MaterialApp(
      title: 'GoBarber',
      debugShowCheckedModeBanner: false,
      navigatorKey: AppNotifier.navigatorKey,
      theme: appTheme(lang, googleFonts: useGoogleFonts),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: goBarberLocalizationsDelegates,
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
        return ToastificationConfigProvider(
          config: const ToastificationConfig(maxToastLimit: 3),
          child: Column(children: [
            const VerificationBanner(),
            Expanded(
                child: MediaQuery.removePadding(
                    context: context,
                    removeTop: banner,
                    child: child ?? const SizedBox.shrink())),
          ]),
        );
      },
      home: _Gate(
          showWelcome: showWelcome,
          onWelcomeSeen: onWelcomeSeen,
          onReady: onReady),
    );
  }
}

/// Waits for auth, loads only the role's repositories, then routes to that role's shell.
/// Hiding screens is not security: real authorization is enforced by Firestore rules.
class _Gate extends StatefulWidget {
  const _Gate({required this.showWelcome, this.onWelcomeSeen, this.onReady});
  final ValueChanged<bool>? onReady;
  final bool showWelcome;
  final Future<void> Function()? onWelcomeSeen;

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  late bool _showWelcome = widget.showWelcome;
  String? _dataLoadedFor;
  String? _dataReadyFor;
  bool _reportedReady = false;

  void _reportReady({bool login = false}) {
    if (_reportedReady || widget.onReady == null) return;
    _reportedReady = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onReady!(login));
  }

  String _ensureRoleData(AppUser user, CatalogProvider catalog,
      ShopProvider shops, AppointmentProvider appointments) {
    final hasPendingOwnerApplication = user.role == Role.customer &&
        user.ownerApplication != null &&
        user.ownerApplication != ApplicationStatus.approved;
    final needsCatalog = !hasPendingOwnerApplication && user.role == Role.owner;
    final needsShops =
        !hasPendingOwnerApplication && user.role == Role.customer;
    final needsAppointments = !hasPendingOwnerApplication &&
        (user.role == Role.customer ||
            user.role == Role.employee ||
            user.role == Role.owner);
    final key =
        '${user.id}|${user.role.name}|${user.shopId}|${user.ownerApplication}|$needsCatalog|$needsShops|$needsAppointments';
    if (_dataLoadedFor == key) return key;
    _dataLoadedFor = key;
    _dataReadyFor = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final activeUser = context.read<AuthProvider>().user;
      if (activeUser == null ||
          activeUser.id != user.id ||
          activeUser.role != user.role ||
          activeUser.shopId != user.shopId ||
          activeUser.ownerApplication != user.ownerApplication) {
        return;
      }
      await Future.wait([
        if (needsCatalog)
          catalog.load(shopId: user.role == Role.owner ? user.shopId : null)
        else
          Future<void>.sync(catalog.clear),
        if (needsShops) shops.load() else Future<void>.sync(shops.clear),
        if (needsAppointments)
          appointments.load(user)
        else
          Future<void>.sync(appointments.clear),
      ]).timeout(
        const Duration(seconds: 12),
        onTimeout: () {
          // Keep startup usable when an optional network-backed repository stalls.
          // Providers retain their own loading/error state and can retry in-screen.
          return <void>[];
        },
      );
      if (mounted) setState(() => _dataReadyFor = key);
    });
    return key;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final cat = context.watch<CatalogProvider>();
    final shops = context.watch<ShopProvider>();
    final ap = context.watch<AppointmentProvider>();
    if (auth.initializing) {
      return const Scaffold(body: Center(child: GbLogoTraceLoader(size: 96)));
    }
    if (user != null && _showWelcome) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await (widget.onWelcomeSeen ?? markWelcomeSeen)();
        if (mounted) setState(() => _showWelcome = false);
      });
    }
    if (user == null) {
      if (_dataLoadedFor != null) {
        _dataLoadedFor = null;
        _dataReadyFor = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.read<AppointmentProvider>().clear();
        });
      }
      _reportReady(login: !_showWelcome);
      if (_showWelcome) {
        return WelcomeScreen(onContinue: () async {
          await (widget.onWelcomeSeen ?? markWelcomeSeen)();
          if (mounted) setState(() => _showWelcome = false);
        });
      }
      return const LoginScreen();
    }
    final pendingOwnerApplication = user.role == Role.customer &&
        user.ownerApplication != null &&
        user.ownerApplication != ApplicationStatus.approved;
    if (pendingOwnerApplication) {
      _reportReady();
      return const OwnerStatusScreen();
    }
    final dataKey = _ensureRoleData(user, cat, shops, ap);

    // Repository providers catch and retain their own errors. Once the role-scoped load
    // attempts finish, route to the role shell so an optional data failure cannot lock the app.
    // Each screen displays and can retry the error for the data it owns.
    if (_dataReadyFor != dataKey) {
      return const Scaffold(body: Center(child: GbLogoTraceLoader(size: 96)));
    }
    _reportReady();
    return switch (user.role) {
      Role.customer => const CustomerShell(),
      Role.employee => const EmployeeShell(),
      Role.owner => const OwnerShell(),
      Role.platformAdmin => const PlatformAdminShell(),
    };
  }
}
