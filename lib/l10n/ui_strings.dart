import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'generated/ui_strings.dart';

export 'generated/ui_strings.dart' show UiStrings;

Locale resolveUiLocale(
  List<Locale>? preferredLocales,
  Iterable<Locale> supportedLocales,
) {
  return basicLocaleListResolution(preferredLocales, supportedLocales);
}

Locale get deviceUiLocale => resolveUiLocale(
  WidgetsBinding.instance.platformDispatcher.locales,
  UiStrings.supportedLocales,
);

// Repositories and models have no BuildContext. Widgets use UiStrings.of.
UiStrings get uiStrings => lookupUiStrings(deviceUiLocale);

String get intlUiLocale => deviceUiLocale.languageCode == 'zh'
    ? 'zh_CN'
    : Intl.canonicalizedLocale(
        WidgetsBinding.instance.platformDispatcher.locales
                .where((locale) => locale.languageCode == 'en')
                .firstOrNull
                ?.toLanguageTag() ??
            'en',
      );

// Demo catalog amounts continue to use CNY in either language.
NumberFormat get _catalogCurrency =>
    NumberFormat.simpleCurrency(locale: intlUiLocale, name: 'CNY');

String get catalogCurrencySymbol => _catalogCurrency.currencySymbol;

String formatCatalogPrice(num price) => _catalogCurrency.format(price);
