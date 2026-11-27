import 'dart:async';

import '../core/errors/app_failure.dart';
import '../features/auth/domain/app_user.dart';
import '../features/admin/domain/managed_user.dart';
import '../features/auth/domain/auth_repository.dart';
import 'demo_catalog.dart';

/// In-memory auth used by the web preview (lib/main_demo.dart). No Firebase,
/// nothing leaves the browser. Like the real app, new accounts are viewers.
/// "Continue with Google" signs in as the demo **owner** so you can try the
/// admin panel and promote other users.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this._directory);
  final DemoCatalog _directory;
  AppUser? _user;
  final _changes = StreamController<AppUser?>.broadcast();

  static const demoCode = '123456';

  Future<void> _set(AppUser? u) async {
    await Future<void>.delayed(const Duration(milliseconds: 600)); // feel real
    if (u != null) {
      _directory.registerUser(ManagedUser(
        uid: u.uid,
        displayName: u.displayName,
        email: u.email,
        phoneNumber: u.phoneNumber,
        providers: u.providerIds,
        createdAt: DateTime.now(),
        lastLoginAt: DateTime.now(),
      ));
    }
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
    await _set(AppUser(uid: 'e_${email.toLowerCase()}', email: email, displayName: name, providerIds: const ['password']));
  }

  @override
  Future<void> signUpWithEmail({required String name, required String email, required String password}) =>
      _set(AppUser(uid: 'e_${email.toLowerCase()}', email: email, displayName: name, providerIds: const ['password']));

  @override
  Future<void> sendPasswordReset(String email) => Future<void>.delayed(const Duration(milliseconds: 500));

  @override
  Future<void> signInWithGoogle() =>
      _set(const AppUser(
          uid: DemoCatalog.ownerUid, email: 'owner@360helm.com', displayName: 'Owner', providerIds: ['google.com']));

  @override
  Future<void> signInWithApple() =>
      _set(const AppUser(uid: 'a_demo', email: 'demo@icloud.com', displayName: 'Apple User', providerIds: ['apple.com']));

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
    await _set(AppUser(uid: 'p_$verificationId', phoneNumber: verificationId, providerIds: const ['phone']));
  }

  @override
  Future<bool> isAdmin() async => _user != null && (await watchIsAdmin().first);

  @override
  Stream<bool> watchIsAdmin() => _user == null ? Stream.value(false) : _directory.watchIsAdmin(_user!.uid);

  @override
  Future<void> updateProfile({String? displayName, String? photoUrl, bool removePhoto = false}) async {
    final u = _user;
    if (u == null) return;
    await _set(AppUser(
      uid: u.uid,
      email: u.email,
      phoneNumber: u.phoneNumber,
      displayName: displayName?.trim() ?? u.displayName,
      photoUrl: removePhoto ? null : (photoUrl ?? u.photoUrl),
      providerIds: u.providerIds,
    ));
  }

  @override
  Stream<bool> watchIsOwner() => _user == null ? Stream.value(false) : _directory.watchIsOwner(_user!.uid);

  @override
  Future<void> deleteAccount(ReauthPrompts prompts) async {
    final u = _user;
    if (u == null) return;
    // Same re-authentication step as the real app.
    if (u.providerIds.contains('password')) {
      final pw = await prompts.askPassword();
      if (pw == null) throw const AppFailure(FailureCode.cancelled);
      if (pw.length < 6) throw const AppFailure(FailureCode.wrongCredentials);
    } else if (u.providerIds.contains('phone')) {
      final code = await prompts.askSmsCode(u.phoneNumber ?? '');
      if (code == null) throw const AppFailure(FailureCode.cancelled);
      if (code != demoCode) throw const AppFailure(FailureCode.invalidCode);
    }
    _directory.removeUser(u.uid);
    _user = null;
    _changes.add(null);
  }

  @override
  Future<void> signOut() => _set(null);
}
