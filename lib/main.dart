import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gobarber/app.dart';
import 'package:gobarber/core/firebase/firebase_bootstrap.dart';
import 'package:gobarber/core/settings/welcome_settings.dart';
import 'package:gobarber/features/intro/launch_intro.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark.copyWith(
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
  ));
  runApp(const _StartupApp());
}

class _StartupApp extends StatefulWidget {
  const _StartupApp();

  @override
  State<_StartupApp> createState() => _StartupAppState();
}

class _StartupAppState extends State<_StartupApp> {
  bool _showWelcome = false;
  // Welcome screen is off for now; set to true to bring it back.
  static const _welcomeEnabled = false;
  AppDependencies? _deps;
  bool _appReady = false;
  bool _opensOnLogin = false;
  bool _introDone = false;
  late final Future<bool> _firebaseReady = _initialize();

  Future<bool> _initialize() async {
    _showWelcome = !await welcomeSeen();
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await Future.wait([
      initializeDateFormatting('fr'),
      initializeDateFormatting('ar'),
    ]);
    return bootstrapFirebase();
  }

  // The intro sits above the app, so the app loads while the video plays.
  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(fit: StackFit.expand, children: [
          _app(),
          if (!_introDone)
            LaunchIntro(
              ready: _appReady,
              slideIntoLogin: _opensOnLogin,
              onDone: () {
                if (mounted) setState(() => _introDone = true);
              },
            ),
        ]),
      );

  Widget _app() => FutureBuilder<bool>(
        future: _firebaseReady,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_appReady) setState(() => _appReady = true);
            });
            return MaterialApp(
              home: Scaffold(
                body: Center(
                  child: Text('Startup failed: ${snapshot.error}'),
                ),
              ),
            );
          }
          final firebaseReady = snapshot.data;
          if (snapshot.connectionState != ConnectionState.done ||
              firebaseReady == null) {
            return const ColoredBox(color: introBackground);
          }
          return GoBarberApp(
            deps: _deps ??=
                AppDependencies.fromConfig(firebaseReady: firebaseReady),
            showWelcome: _welcomeEnabled && _showWelcome,
            onReady: (login) {
              if (!mounted) return;
              setState(() {
                _appReady = true;
                _opensOnLogin = login;
              });
            },
          );
        },
      );
}
