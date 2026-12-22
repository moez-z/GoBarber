import 'dart:io';

// The parent of the app's temporary directory is the application sandbox on
// Android and iOS. Keep the flag outside the cache so it survives restarts.
File get _flag =>
    File('${Directory.systemTemp.parent.path}/gobarber_welcome_seen');

Future<bool> welcomeSeen() async {
  try {
    return await _flag.exists();
  } catch (_) {
    return false;
  }
}

Future<void> markWelcomeSeen() async {
  try {
    await _flag.writeAsString('1', flush: true);
  } catch (_) {
    // Continue this session if the platform cannot write local settings.
  }
}
