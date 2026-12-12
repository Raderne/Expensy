import 'package:intl/intl.dart';

/// The app's own currency: every amount is in dirhams unless it says otherwise.
const kBaseCurrency = 'MAD';
const kCurrencySymbol = 'DH';

/// What every account can price bills in. Others are added in settings.
const kDefaultCurrencies = [kBaseCurrency, 'USD'];

/// Signs that can only mean one currency here; the rest show their code, since
/// "$" could also be a Canadian dollar.
const _signs = {
  kBaseCurrency: kCurrencySymbol,
  'USD': r'$',
  'EUR': '€',
  'GBP': '£',
};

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

/// An amount in its own [currency]: `$24`, `€9.99`, `20 CAD`, `1,234 DH`. Cents
/// only when there are some.
String formatIn(double value, String currency) {
  final digits = value == value.roundToDouble() ? 0 : 2;
  if (currency == kBaseCurrency) {
    return formatMoney(value, decimalDigits: digits);
  }
  final number = NumberFormat.decimalPatternDigits(
    locale: 'en_US',
    decimalDigits: digits,
  ).format(value);
  final sign = _signs[currency];
  return sign == null ? '$number\u00A0$currency' : '$sign$number';
}

/// The sign for a currency button or field: `DH`, `$`, `€`, `CAD`.
String currencySymbol(String currency) => _signs[currency] ?? currency;

String currencyName(String currency) => _names[currency] ?? currency;

const _names = {
  'MAD': 'Moroccan dirham',
  'USD': 'US dollar',
  'EUR': 'Euro',
  'GBP': 'British pound',
  'AED': 'UAE dirham',
  'AUD': 'Australian dollar',
  'BHD': 'Bahraini dinar',
  'BRL': 'Brazilian real',
  'CAD': 'Canadian dollar',
  'CHF': 'Swiss franc',
  'CNY': 'Chinese yuan',
  'DKK': 'Danish krone',
  'DZD': 'Algerian dinar',
  'EGP': 'Egyptian pound',
  'GIP': 'Gibraltar pound',
  'INR': 'Indian rupee',
  'JOD': 'Jordanian dinar',
  'JPY': 'Japanese yen',
  'KWD': 'Kuwaiti dinar',
  'LYD': 'Libyan dinar',
  'MRU': 'Mauritanian ouguiya',
  'NOK': 'Norwegian krone',
  'OMR': 'Omani rial',
  'QAR': 'Qatari riyal',
  'RUB': 'Russian ruble',
  'SAR': 'Saudi riyal',
  'SEK': 'Swedish krona',
  'TND': 'Tunisian dinar',
  'TRY': 'Turkish lira',
  'XOF': 'West African CFA franc',
  'ZAR': 'South African rand',
};
