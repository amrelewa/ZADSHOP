import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../errors/app_failure.dart';
import 'validators.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension ValidationErrorText on ValidationError {
  String text(AppLocalizations l) => switch (this) {
        ValidationError.required => l.errorRequired,
        ValidationError.invalidEmail => l.errorInvalidEmail,
        ValidationError.passwordShort => l.errorPasswordShort,
        ValidationError.passwordMismatch => l.errorPasswordMismatch,
        ValidationError.invalidPhone => l.errorInvalidPhone,
        ValidationError.invalidCode => l.errorInvalidCode,
      };
}

/// Maps any error thrown by a controller to a user-facing, localized message.
String errorText(AppLocalizations l, Object error) {
  if (error is! AppFailure) return l.errorGeneric;
  return switch (error.code) {
    FailureCode.wrongCredentials => l.errorWrongCredentials,
    FailureCode.emailInUse => l.errorEmailInUse,
    FailureCode.weakPassword => l.errorWeakPassword,
    FailureCode.invalidEmail => l.errorInvalidEmail,
    FailureCode.tooManyRequests => l.errorTooManyRequests,
    FailureCode.network => l.errorNetwork,
    FailureCode.userDisabled => l.errorUserDisabled,
    FailureCode.invalidCode => l.errorInvalidCode,
    FailureCode.accountExistsWithDifferentCredential => l.errorAccountExists,
    FailureCode.cancelled => l.errorCancelled,
    FailureCode.unknown => l.errorGeneric,
  };
}

extension SnackX on BuildContext {
  void showSnack(String message, {bool error = false}) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? const Color(0xFF3A0F18) : null,
        ),
      );
  }
}
