import 'dart:async';

import '../core/errors/app_failure.dart';
import '../features/auth/domain/app_user.dart';
import '../features/auth/domain/auth_repository.dart';

/// In-memory auth used by the web preview (lib/main_demo.dart). No Firebase,
/// nothing leaves the browser. Every signed-in demo user is the admin so all
/// screens are visible.
class DemoAuthRepository implements AuthRepository {
  AppUser? _user;
  final _changes = StreamController<AppUser?>.broadcast();

  static const demoCode = '123456';

  Future<void> _set(AppUser? u) async {
    await Future<void>.delayed(const Duration(milliseconds: 600)); // feel real
    _user = u;
    _changes.add(u);
  }

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _user;
    yield* _changes.stream;
  }

  @override
  AppUser? get currentUser => _user;

  @override
  Future<void> signInWithEmail({required String email, required String password}) async {
    if (password.length < 6) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      throw const AppFailure(FailureCode.wrongCredentials);
    }
    final name = email.split('@').first;
    await _set(AppUser(uid: 'demo', email: email, displayName: name, providerIds: const ['password']));
  }

  @override
  Future<void> signUpWithEmail({required String name, required String email, required String password}) =>
      _set(AppUser(uid: 'demo', email: email, displayName: name, providerIds: const ['password']));

  @override
  Future<void> sendPasswordReset(String email) => Future<void>.delayed(const Duration(milliseconds: 500));

  @override
  Future<void> signInWithGoogle() =>
      _set(const AppUser(uid: 'demo', email: 'demo@gmail.com', displayName: 'Google User', providerIds: ['google.com']));

  @override
  Future<void> signInWithApple() =>
      _set(const AppUser(uid: 'demo', email: 'demo@icloud.com', displayName: 'Apple User', providerIds: ['apple.com']));

  @override
  Future<PhoneVerificationResult> startPhoneVerification(String phoneNumber, {int? resendToken}) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return PhoneCodeSent(verificationId: phoneNumber, resendToken: 1);
  }

  @override
  Future<void> confirmSmsCode({required String verificationId, required String smsCode}) async {
    if (smsCode != demoCode) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      throw const AppFailure(FailureCode.invalidCode);
    }
    await _set(AppUser(uid: 'demo', phoneNumber: verificationId, providerIds: const ['phone']));
  }

  @override
  Future<bool> isAdmin() async => true;

  @override
  Future<void> updateProfile({String? displayName, String? photoUrl}) async {
    final u = _user;
    if (u == null) return;
    await _set(AppUser(
      uid: u.uid,
      email: u.email,
      phoneNumber: u.phoneNumber,
      displayName: displayName?.trim() ?? u.displayName,
      photoUrl: photoUrl ?? u.photoUrl,
      providerIds: u.providerIds,
    ));
  }

  @override
  Future<void> signOut() => _set(null);
}
