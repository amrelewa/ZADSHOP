import 'dart:async';

import 'package:helm360/core/errors/app_failure.dart';
import 'package:helm360/features/auth/domain/app_user.dart';
import 'package:helm360/features/auth/domain/auth_repository.dart';

/// In-memory AuthRepository so UI flows can be tested without Firebase.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? initialUser, this.admin = false, this.owner = false}) : _user = initialUser;

  final bool owner;
  bool deleted = false;

  AppUser? _user;
  final bool admin;
  final _changes = StreamController<AppUser?>.broadcast();

  static const validPassword = 'correct-horse';
  static const adminUser = AppUser(uid: 'admin', email: 'captain@360helm.com', displayName: 'Captain');

  void _set(AppUser? u) {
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
    await Future<void>.delayed(const Duration(milliseconds: 10));
    if (password != validPassword) throw const AppFailure(FailureCode.wrongCredentials);
    _set(AppUser(uid: 'u1', email: email, displayName: 'Tester', providerIds: const ['password']));
  }

  @override
  Future<void> signUpWithEmail({required String name, required String email, required String password}) async =>
      _set(AppUser(uid: 'u2', email: email, displayName: name));

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signInWithGoogle() async => _set(const AppUser(uid: 'g1', email: 'g@example.com', displayName: 'G User'));

  @override
  Future<void> signInWithApple() async => throw const AppFailure(FailureCode.cancelled);

  @override
  Future<PhoneVerificationResult> startPhoneVerification(String phoneNumber, {int? resendToken}) async =>
      const PhoneCodeSent(verificationId: 'vid', resendToken: 1);

  @override
  Future<void> confirmSmsCode({required String verificationId, required String smsCode}) async {
    if (smsCode != '123456') throw const AppFailure(FailureCode.invalidCode);
    _set(const AppUser(uid: 'p1', phoneNumber: '+971501234567'));
  }

  @override
  Future<bool> isAdmin() async => admin;

  @override
  Stream<bool> watchIsAdmin() => Stream.value(admin);

  @override
  Stream<bool> watchIsOwner() => Stream.value(owner);

  @override
  Future<void> deleteAccount(ReauthPrompts prompts) async {
    final pw = await prompts.askPassword();
    if (pw == null) throw const AppFailure(FailureCode.cancelled);
    if (pw != validPassword) throw const AppFailure(FailureCode.wrongCredentials);
    deleted = true;
    _set(null);
  }

  @override
  Future<void> updateProfile({String? displayName, String? photoUrl, bool removePhoto = false}) async {
    final u = _user;
    if (u == null) return;
    _set(AppUser(
      uid: u.uid,
      email: u.email,
      phoneNumber: u.phoneNumber,
      displayName: displayName ?? u.displayName,
      photoUrl: removePhoto ? null : (photoUrl ?? u.photoUrl),
      providerIds: u.providerIds,
    ));
  }

  @override
  Future<void> signOut() async => _set(null);
}
