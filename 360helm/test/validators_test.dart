import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/core/utils/validators.dart';

void main() {
  group('email', () {
    test('accepts valid', () => expect(Validators.email('me@360helm.com'), isNull));
    test('rejects invalid', () => expect(Validators.email('me@'), ValidationError.invalidEmail));
    test('requires value', () => expect(Validators.email('  '), ValidationError.required));
  });

  group('password', () {
    test('min 8 chars', () => expect(Validators.password('1234567'), ValidationError.passwordShort));
    test('ok', () => expect(Validators.password('12345678'), isNull));
    test('confirm mismatch', () => expect(Validators.confirmPassword('a', 'b'), ValidationError.passwordMismatch));
  });

  group('phone', () {
    test('normalizes spaces, dashes and 00 prefix', () {
      expect(Validators.normalizePhone('00971 50-123 (4567)'), '+971501234567');
    });
    test('converts Arabic-Indic digits', () {
      expect(Validators.normalizePhone('+٩٧١٥٠١٢٣٤٥٦٧'), '+971501234567');
    });
    test('requires country code', () => expect(Validators.phone('0501234567'), ValidationError.invalidPhone));
    test('accepts E.164', () => expect(Validators.phone('+971 50 123 4567'), isNull));
  });

  test('sms code must be 6 digits', () {
    expect(Validators.smsCode('12345'), ValidationError.invalidCode);
    expect(Validators.smsCode('١٢٣٤٥٦'), isNull);
  });
}
