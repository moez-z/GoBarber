import 'dart:html' as html;

Future<bool> welcomeSeen() async {
  try {
    return html.window.localStorage['gobarber_welcome_seen'] == '1';
  } catch (_) {
    return false;
  }
}

Future<void> markWelcomeSeen() async {
  try {
    html.window.localStorage['gobarber_welcome_seen'] = '1';
  } catch (_) {
    // Continue this session when storage is unavailable.
  }
}
