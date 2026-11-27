/// Pure validation helpers. They return an error *key* (not text) so they stay
/// testable without a BuildContext; the UI maps keys to localized strings.
enum ValidationError { required, invalidEmail, passwordShort, passwordMismatch, invalidPhone, invalidCode }

abstract final class Validators {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final _e164 = RegExp(r'^\+[1-9]\d{6,14}$');

  static ValidationError? required(String? v) =>
      (v == null || v.trim().isEmpty) ? ValidationError.required : null;

  static ValidationError? email(String? v) {
    if (required(v) != null) return ValidationError.required;
    return _email.hasMatch(v!.trim()) ? null : ValidationError.invalidEmail;
  }

  static ValidationError? password(String? v) {
    if (required(v) != null) return ValidationError.required;
    return v!.length >= 8 ? null : ValidationError.passwordShort;
  }

  static ValidationError? confirmPassword(String? v, String original) {
    if (required(v) != null) return ValidationError.required;
    return v == original ? null : ValidationError.passwordMismatch;
  }

  /// Strips spaces, dashes and brackets, converts a leading 00 to +.
  static String normalizePhone(String input) {
    var s = input.replaceAll(RegExp(r'[\s\-()‎‏]'), '');
    s = _toWesternDigits(s);
    if (s.startsWith('00')) s = '+${s.substring(2)}';
    return s;
  }

  static ValidationError? phone(String? v) {
    if (required(v) != null) return ValidationError.required;
    return _e164.hasMatch(normalizePhone(v!)) ? null : ValidationError.invalidPhone;
  }

  static ValidationError? smsCode(String? v) {
    final s = _toWesternDigits(v?.trim() ?? '');
    return RegExp(r'^\d{6}$').hasMatch(s) ? null : ValidationError.invalidCode;
  }

  /// Arabic-Indic (٠-٩) and Persian (۰-۹) digits → 0-9, so Arabic keyboards work.
  static String _toWesternDigits(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r >= 0x0660 && r <= 0x0669) {
        b.writeCharCode(0x30 + r - 0x0660);
      } else if (r >= 0x06F0 && r <= 0x06F9) {
        b.writeCharCode(0x30 + r - 0x06F0);
      } else {
        b.writeCharCode(r);
      }
    }
    return b.toString();
  }

  static String westernDigits(String s) => _toWesternDigits(s);
}
