import 'package:intl/intl.dart';

/// The app's own currency: every amount is in dirhams unless it says otherwise.
const kBaseCurrency = 'MAD';
const kCurrencySymbol = 'DH';

/// Currencies a bill can be priced in, dirhams first.
const kBillCurrencies = [kBaseCurrency, 'USD', 'EUR'];

/// True minus sign (U+2212). Same width as "+", unlike the hyphen.
const String kMinus = '−';

/// Dirhams, `1,234.50 DH`. The space doesn't break across lines.
NumberFormat moneyFormat({int decimalDigits = 2}) => NumberFormat.currency(
  locale: 'en_US',
  symbol: kCurrencySymbol,
  decimalDigits: decimalDigits,
  customPattern: '#,##0.00\u00A0\u00A4',
);

/// [value] in dirhams with a true minus sign for negatives, e.g. `−350.59 DH`.
/// Pass [signed] to also prefix positives with `+`.
String formatMoney(double value, {bool signed = false, int decimalDigits = 2}) {
  final body = moneyFormat(decimalDigits: decimalDigits).format(value.abs());
  if (value < 0) return '$kMinus$body';
  return signed ? '+$body' : body;
}

/// An amount in its own [currency]: `$24`, `€9.99`, `1,234 DH`. Cents only when
/// there are some.
String formatIn(double value, String currency) {
  final digits = value == value.roundToDouble() ? 0 : 2;
  if (currency == kBaseCurrency) {
    return formatMoney(value, decimalDigits: digits);
  }
  return NumberFormat.simpleCurrency(
    locale: 'en_US',
    name: currency,
    decimalDigits: digits,
  ).format(value);
}

/// The sign for a currency button or field: `DH`, `$`, `€`.
String currencySymbol(String currency) => currency == kBaseCurrency
    ? kCurrencySymbol
    : NumberFormat.simpleCurrency(
        locale: 'en_US',
        name: currency,
      ).currencySymbol;
