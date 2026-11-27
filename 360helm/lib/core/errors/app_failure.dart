/// Domain-level failure codes. Data sources translate SDK exceptions into these
/// so the presentation layer never depends on Firebase types.
enum FailureCode {
  wrongCredentials,
  emailInUse,
  weakPassword,
  invalidEmail,
  tooManyRequests,
  network,
  userDisabled,
  invalidCode,
  accountExistsWithDifferentCredential,
  cancelled,
  unknown,
}

class AppFailure implements Exception {
  const AppFailure(this.code, [this.debugMessage]);

  final FailureCode code;
  final String? debugMessage;

  @override
  String toString() => 'AppFailure($code${debugMessage == null ? '' : ': $debugMessage'})';
}
