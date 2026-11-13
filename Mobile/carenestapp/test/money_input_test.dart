import 'package:carenestapp/shared/utils/money_input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats integer currency with dot group separators', () {
    expect(MoneyInput.format('10000'), '10.000');
    expect(MoneyInput.format('8.000.000'), '8.000.000');
    expect(MoneyInput.format(8000000.0), '8.000.000');
  });

  test('parses a formatted currency value back to its numeric value', () {
    expect(MoneyInput.parse('10.000'), 10000);
    expect(MoneyInput.parse('abc'), isNull);
  });
}
