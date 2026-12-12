import 'package:expensy/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dirhams come after the number', () {
    expect(formatMoney(1234.5), '1,234.50\u00A0DH');
    expect(formatMoney(1234.5, decimalDigits: 0), '1,235\u00A0DH');
    expect(formatMoney(-350.59), '−350.59\u00A0DH');
    expect(formatMoney(20, signed: true), '+20.00\u00A0DH');
  });

  test('other currencies keep their own sign', () {
    expect(formatIn(24, 'USD'), '\$24');
    expect(formatIn(9.99, 'EUR'), '€9.99');
    // Not "$20": that would read as US dollars.
    expect(formatIn(20, 'CAD'), '20\u00A0CAD');
    expect(formatIn(249, 'MAD'), '249\u00A0DH');
  });
}
