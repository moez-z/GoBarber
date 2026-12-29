import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart' as legacy;
import 'package:gobarber/l10n/app_localizations.dart';

export 'package:gobarber/l10n/app_localizations.dart';

const List<LocalizationsDelegate<dynamic>> goBarberLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...legacy.GlobalMaterialLocalizations.delegates,
];

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
