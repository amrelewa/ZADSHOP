import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/auth_repository.dart';
import 'auth_providers.dart';

/// Runs one auth action at a time and exposes loading / error state to the UI.
/// `state` is AsyncData(null) when idle, AsyncLoading while working and
/// AsyncError (with an AppFailure) when the last action failed.
final authControllerProvider = AsyncNotifierProvider.autoDispose<AuthController, void>(AuthController.new);

class AuthController extends AsyncNotifier<void> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  // Synchronous on purpose: an `async` build would start the controller in
  // AsyncLoading, and the first action (e.g. logout from a dialog, where
  // nothing was watching yet) would be ignored as "busy".
  @override
  FutureOr<void> build() {}

  Future<bool> _run(Future<void> Function() action) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(action);
    if (!ref.mounted) return !result.hasError;
    state = result;
    return !result.hasError;
  }

  Future<bool> signInWithEmail(String email, String password) =>
      _run(() => _repo.signInWithEmail(email: email, password: password));

  Future<bool> signUpWithEmail(String name, String email, String password) =>
      _run(() => _repo.signUpWithEmail(name: name, email: email, password: password));

  Future<bool> sendPasswordReset(String email) => _run(() => _repo.sendPasswordReset(email));

  Future<bool> signInWithGoogle() => _run(_repo.signInWithGoogle);

  Future<bool> signInWithApple() => _run(_repo.signInWithApple);

  Future<bool> signOut() => _run(_repo.signOut);

  Future<bool> deleteAccount(ReauthPrompts prompts) => _run(() => _repo.deleteAccount(prompts));
}
