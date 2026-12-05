import 'package:expensy/features/add_expense/domain/amount_input.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs one edit through the field's formatter: what the field shows after the
/// user changes [from] to [to].
String _type(String from, String to) => AmountInput.formatter
    .formatEditUpdate(TextEditingValue(text: from), TextEditingValue(text: to))
    .text;

void main() {
  group('AmountInput.formatter', () {
    test('accepts digits and one decimal separator', () {
      expect(_type('12', '12.5'), '12.5');
      expect(_type('12', '12,5'), '12,5');
    });

    test('rejects a second separator', () {
      expect(_type('12.5', '12.5.'), '12.5');
    });

    test('caps decimals at 2 places', () {
      expect(_type('1.23', '1.234'), '1.23');
    });

    test('caps whole digits at 7', () {
      expect(_type('1234567', '12345678'), '1234567');
    });

    test('rejects letters and minus signs', () {
      expect(_type('', '-5'), '');
      expect(_type('4', '4a'), '4');
    });

    test('allows clearing the field', () {
      expect(_type('9', ''), '');
    });
  });

  group('AmountInput.normalize', () {
    test('empty means zero', () => expect(AmountInput.normalize(''), '0'));
    test(
      'comma becomes a dot',
      () => expect(AmountInput.normalize('3,50'), '3.50'),
    );
  });

  group('AmountInput.isValid', () {
    test('zero is invalid', () => expect(AmountInput.isValid('0'), false));
    test('positive is valid', () => expect(AmountInput.isValid('1.99'), true));
    test(
      'trailing dot still parses',
      () => expect(AmountInput.isValid('5.'), true),
    );
    test('a lone dot is not an amount', () {
      expect(AmountInput.isValid(AmountInput.normalize('.')), false);
    });
  });
}
