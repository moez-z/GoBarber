import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gobarber/app.dart';
import 'package:gobarber/core/firebase/firebase_bootstrap.dart';
import 'package:gobarber/core/settings/welcome_settings.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/gb_logo_trace_loader.dart';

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
  bool _logoDone = false;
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

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
        future: _firebaseReady,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return MaterialApp(
              home: Scaffold(
                body: Center(
                  child: Text('Startup failed: ${snapshot.error}'),
                ),
              ),
            );
          }
          final firebaseReady = snapshot.data;
          final ready = snapshot.connectionState == ConnectionState.done &&
              firebaseReady != null;
          if (!ready || !_logoDone) {
            return MaterialApp(
              theme: appTheme('fr', googleFonts: false),
              home: Scaffold(
                body: Center(
                  child: GbLogoTraceLoader(
                    size: 112,
                    loading: !ready,
                    onDone: () {
                      if (mounted) setState(() => _logoDone = true);
                    },
                  ),
                ),
              ),
            );
          }
          return GoBarberApp(
            deps: AppDependencies.fromConfig(firebaseReady: firebaseReady!),
            showWelcome: _showWelcome,
          );
        },
      );
}
