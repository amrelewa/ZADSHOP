import 'app_user.dart';

/// Result of starting a phone verification.
sealed class PhoneVerificationResult {
  const PhoneVerificationResult();
}

/// An SMS was sent; ask the user for the code.
class PhoneCodeSent extends PhoneVerificationResult {
  const PhoneCodeSent({required this.verificationId, this.resendToken});
  final String verificationId;
  final int? resendToken;
}

/// Android instantly verified the number (auto-retrieval) and signed in.
class PhoneAutoVerified extends PhoneVerificationResult {
  const PhoneAutoVerified();
}

/// Questions the UI asks when Firebase needs a fresh sign-in before a
/// sensitive action (account deletion). Return null when the user cancels.
abstract interface class ReauthPrompts {
  Future<String?> askPassword();
  Future<String?> askSmsCode(String phoneNumber);
}

/// Contract for authentication. The presentation layer only knows this
/// interface, so the backend (Firebase today) can be swapped or mocked.
abstract interface class AuthRepository {
  Stream<AppUser?> authStateChanges();
  AppUser? get currentUser;

  Future<void> signInWithEmail({required String email, required String password});
  Future<void> signUpWithEmail({required String name, required String email, required String password});
  Future<void> sendPasswordReset(String email);

  Future<void> signInWithGoogle();
  Future<void> signInWithApple();

  Future<PhoneVerificationResult> startPhoneVerification(String phoneNumber, {int? resendToken});
  Future<void> confirmSmsCode({required String verificationId, required String smsCode});

  /// True when the user has the `admin` custom claim (or an admins/{uid} doc).
  Future<bool> isAdmin();

  /// Live version of [isAdmin]: updates when the owner grants/revokes the role.
  Stream<bool> watchIsAdmin();

  /// True for the app owner (admins/{uid}.owner == true).
  Stream<bool> watchIsOwner();

  /// [removePhoto] clears the profile photo.
  Future<void> updateProfile({String? displayName, String? photoUrl, bool removePhoto = false});

  /// Permanently deletes the signed-in account: re-authenticates (Firebase
  /// requires a recent sign-in), deletes the profile + photo, revokes Sign in
  /// with Apple (App Store rule), then deletes the sign-in account.
  Future<void> deleteAccount(ReauthPrompts prompts);
  Future<void> signOut();
}
