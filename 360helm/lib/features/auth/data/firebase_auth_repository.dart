import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide PhoneCodeSent;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/errors/app_failure.dart';
import '../../profile/data/user_profile_repository.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._db, this._profiles);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final UserProfileRepository _profiles;

  static bool _googleInitialized = false;

  // ---------------------------------------------------------------- state

  @override
  Stream<AppUser?> authStateChanges() => _auth.userChanges().map(_map);

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  AppUser? _map(User? u) => u == null
      ? null
      : AppUser(
          uid: u.uid,
          email: u.email,
          phoneNumber: u.phoneNumber,
          displayName: u.displayName,
          photoUrl: u.photoURL,
          providerIds: u.providerData.map((p) => p.providerId).toList(),
        );

  Future<void> _afterSignIn(UserCredential cred) async {
    final user = _map(cred.user);
    if (user == null) return;
    try {
      await _profiles.ensureProfile(user);
    } catch (e) {
      // Never block sign-in because the profile write failed (e.g. offline);
      // it will be retried on the next sign-in.
      debugPrint('ensureProfile failed: $e');
    }
  }

  // ---------------------------------------------------------------- email

  @override
  Future<void> signInWithEmail({required String email, required String password}) => _guard(() async {
        await _afterSignIn(await _auth.signInWithEmailAndPassword(email: email.trim(), password: password));
      });

  @override
  Future<void> signUpWithEmail({required String name, required String email, required String password}) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
        await cred.user?.updateDisplayName(name.trim());
        await cred.user?.reload();
        await _afterSignIn(cred);
        // Optional: nudge the user to confirm their address.
        unawaited(cred.user?.sendEmailVerification().catchError((_) {}));
      });

  @override
  Future<void> sendPasswordReset(String email) => _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  // ---------------------------------------------------------------- google

  @override
  Future<void> signInWithGoogle() => _guard(() async {
        final google = GoogleSignIn.instance;
        if (!_googleInitialized) {
          // iOS: the OAuth client ID comes from firebase_options.dart
          // (`iosClientId`, filled in by `flutterfire configure` once Google
          // sign-in is enabled). Android reads `default_web_client_id`, which the
          // google-services Gradle plugin generates from google-services.json.
          final iosClientId =
              defaultTargetPlatform == TargetPlatform.iOS ? Firebase.app().options.iosClientId : null;
          await google.initialize(clientId: iosClientId);
          _googleInitialized = true;
        }
        final account = await google.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null) throw const AppFailure(FailureCode.unknown, 'Google returned no idToken');
        await _afterSignIn(await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken)));
      });

  // ---------------------------------------------------------------- apple

  @override
  Future<void> signInWithApple() => _guard(() async {
        // Native Sign in with Apple on iOS; web flow on Android (needs the
        // Service ID configured in Firebase — see docs/SETUP.md).
        final provider = AppleAuthProvider()
          ..addScope('email')
          ..addScope('name');
        final cred = await _auth.signInWithProvider(provider);
        await _afterSignIn(cred);
      });

  // ---------------------------------------------------------------- phone

  @override
  Future<PhoneVerificationResult> startPhoneVerification(String phoneNumber, {int? resendToken}) {
    final completer = Completer<PhoneVerificationResult>();
    _auth
        .verifyPhoneNumber(
          phoneNumber: phoneNumber,
          forceResendingToken: resendToken,
          timeout: const Duration(seconds: 60),
          verificationCompleted: (credential) async {
            // Android only: SMS auto-retrieved or instant verification.
            try {
              await _afterSignIn(await _auth.signInWithCredential(credential));
              if (!completer.isCompleted) completer.complete(const PhoneAutoVerified());
            } on FirebaseAuthException catch (e) {
              if (!completer.isCompleted) completer.completeError(_mapError(e));
            }
          },
          verificationFailed: (e) {
            if (!completer.isCompleted) completer.completeError(_mapError(e));
          },
          codeSent: (verificationId, token) {
            if (!completer.isCompleted) {
              completer.complete(PhoneCodeSent(verificationId: verificationId, resendToken: token));
            }
          },
          codeAutoRetrievalTimeout: (_) {},
        )
        .catchError((Object e) {
          if (!completer.isCompleted) {
            completer.completeError(e is FirebaseAuthException ? _mapError(e) : const AppFailure(FailureCode.unknown));
          }
        });
    return completer.future;
  }

  @override
  Future<void> confirmSmsCode({required String verificationId, required String smsCode}) => _guard(() async {
        final credential = PhoneAuthProvider.credential(verificationId: verificationId, smsCode: smsCode);
        await _afterSignIn(await _auth.signInWithCredential(credential));
      });

  // ---------------------------------------------------------------- admin

  @override
  Future<bool> isAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    try {
      final token = await user.getIdTokenResult();
      if (token.claims?['admin'] == true) return true;
    } catch (_) {/* fall through to the Firestore check */}
    try {
      // Fallback for when you haven't set a custom claim: a doc at admins/{uid}.
      final doc = await _db.collection('admins').doc(user.uid).get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<bool> watchIsAdmin() async* {
    final user = _auth.currentUser;
    if (user == null) {
      yield false;
      return;
    }
    try {
      final token = await user.getIdTokenResult();
      if (token.claims?['admin'] == true) {
        yield true;
        return;
      }
    } catch (_) {}
    try {
      yield* _db.collection('admins').doc(user.uid).snapshots().map((d) => d.exists);
    } catch (_) {
      yield false;
    }
  }

  @override
  Stream<bool> watchIsOwner() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(false);
    return _db
        .collection('admins')
        .doc(user.uid)
        .snapshots()
        .map((d) => d.data()?['owner'] == true)
        .handleError((Object _) => false);
  }

  // ---------------------------------------------------------------- delete

  @override
  Future<void> deleteAccount(ReauthPrompts prompts) => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) return;
        final appleCode = await _reauthenticate(user, prompts);
        await _profiles.deleteAllData(user.uid);
        if (appleCode != null) {
          try {
            await _auth.revokeTokenWithAuthorizationCode(appleCode);
          } catch (e) {
            debugPrint('apple revoke failed: $e');
          }
        }
        await user.delete();
        if (_googleInitialized) {
          try {
            await GoogleSignIn.instance.disconnect();
          } catch (_) {}
        }
      });

  /// Fresh sign-in with the account's own method. Returns Apple's
  /// authorization code (needed to revoke Sign in with Apple), if any.
  Future<String?> _reauthenticate(User user, ReauthPrompts prompts) async {
    final providers = user.providerData.map((p) => p.providerId).toSet();
    if (providers.contains('password') && user.email != null) {
      final password = await prompts.askPassword();
      if (password == null) throw const AppFailure(FailureCode.cancelled);
      await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: user.email!, password: password));
      return null;
    }
    if (providers.contains('google.com')) {
      final google = GoogleSignIn.instance;
      if (!_googleInitialized) {
        final iosClientId = defaultTargetPlatform == TargetPlatform.iOS ? Firebase.app().options.iosClientId : null;
        await google.initialize(clientId: iosClientId);
        _googleInitialized = true;
      }
      final account = await google.authenticate();
      await user.reauthenticateWithCredential(GoogleAuthProvider.credential(idToken: account.authentication.idToken));
      return null;
    }
    if (providers.contains('apple.com')) {
      final cred = await user.reauthenticateWithProvider(AppleAuthProvider());
      return cred.additionalUserInfo?.authorizationCode;
    }
    if (providers.contains('phone') && user.phoneNumber != null) {
      final credential = await _phoneCredential(user.phoneNumber!, prompts);
      await user.reauthenticateWithCredential(credential);
      return null;
    }
    throw const AppFailure(FailureCode.unknown, 'no supported provider to re-authenticate');
  }

  Future<PhoneAuthCredential> _phoneCredential(String phone, ReauthPrompts prompts) {
    final completer = Completer<PhoneAuthCredential>();
    _auth.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (c) {
        if (!completer.isCompleted) completer.complete(c); // Android auto-retrieval
      },
      verificationFailed: (e) {
        if (!completer.isCompleted) completer.completeError(_mapError(e));
      },
      codeSent: (verificationId, _) async {
        final code = await prompts.askSmsCode(phone);
        if (completer.isCompleted) return;
        if (code == null) {
          completer.completeError(const AppFailure(FailureCode.cancelled));
        } else {
          completer.complete(PhoneAuthProvider.credential(verificationId: verificationId, smsCode: code));
        }
      },
      codeAutoRetrievalTimeout: (_) {},
    );
    return completer.future;
  }

  // ---------------------------------------------------------------- profile

  @override
  Future<void> updateProfile({String? displayName, String? photoUrl, bool removePhoto = false}) => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) return;
        if (displayName != null) await user.updateDisplayName(displayName.trim());
        if (removePhoto) {
          await user.updatePhotoURL(null);
        } else if (photoUrl != null) {
          await user.updatePhotoURL(photoUrl);
        }
        await user.reload();
        await _profiles.update(user.uid, displayName: displayName?.trim(), photoUrl: photoUrl, clearPhoto: removePhoto);
      });

  @override
  Future<void> signOut() async {
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  // ---------------------------------------------------------------- errors

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on AppFailure {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw _mapError(e);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) throw const AppFailure(FailureCode.cancelled);
      throw AppFailure(FailureCode.unknown, e.toString());
    }
  }

  AppFailure _mapError(FirebaseAuthException e) {
    final code = switch (e.code) {
      'invalid-credential' || 'wrong-password' || 'user-not-found' || 'INVALID_LOGIN_CREDENTIALS' =>
        FailureCode.wrongCredentials,
      'email-already-in-use' || 'credential-already-in-use' => FailureCode.emailInUse,
      'weak-password' => FailureCode.weakPassword,
      'invalid-email' => FailureCode.invalidEmail,
      'too-many-requests' || 'quota-exceeded' => FailureCode.tooManyRequests,
      'network-request-failed' => FailureCode.network,
      'user-disabled' => FailureCode.userDisabled,
      'invalid-verification-code' || 'invalid-verification-id' || 'session-expired' => FailureCode.invalidCode,
      'account-exists-with-different-credential' => FailureCode.accountExistsWithDifferentCredential,
      'canceled' || 'web-context-canceled' || 'user-cancelled' || 'popup-closed-by-user' => FailureCode.cancelled,
      _ => FailureCode.unknown,
    };
    // AuthorizationErrorCode.canceled from Apple surfaces as an unknown code
    // with "1001" in the message.
    if (code == FailureCode.unknown && (e.message?.contains('1001') ?? false)) {
      return AppFailure(FailureCode.cancelled, e.code);
    }
    return AppFailure(code, '${e.code}: ${e.message}');
  }
}
