import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;

  String localizedError(String? details, {String? fallback}) =>
      l10n.localeName == 'fr' && details != null && details.isNotEmpty
      ? details
      : fallback ?? l10n.commonRequestFailed;
}
