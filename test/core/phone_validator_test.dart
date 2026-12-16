import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/validation/validators.dart';

void main() {
  test('accepts common Tunisian phone formats', () {
    for (final ok in [
      '20123456',
      '+216 20 123 456',
      '20-123-456',
      '+21620123456',
      '٢٠١٢٣٤٥٦'
    ]) {
      expect(validatePhone(ok), isNull, reason: ok);
    }
  });
  test('rejects empty, short, long and non-numeric values', () {
    expect(validatePhone('  '), FieldError.required);
    for (final bad in [
      '1234567',
      '1234567890123456',
      'abcdefgh',
      '20 12 34 5x'
    ]) {
      expect(validatePhone(bad), FieldError.invalidPhone, reason: bad);
    }
  });
}
