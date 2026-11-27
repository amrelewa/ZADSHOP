import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../profile/data/user_profile_repository.dart';
import '../../profile/domain/user_profile.dart';
import '../data/firebase_auth_repository.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(
    ref.watch(firebaseAuthProvider),
    ref.watch(firestoreProvider),
    ref.watch(userProfileRepositoryProvider),
  ),
);

/// Emits on sign-in, sign-out and profile changes (name / photo).
final authStateProvider = StreamProvider<AppUser?>((ref) => ref.watch(authRepositoryProvider).authStateChanges());

/// Only the uid — lets providers react to *who* is signed in without
/// rebuilding when their display name changes.
final currentUidProvider = Provider<String?>((ref) => ref.watch(authStateProvider).value?.uid);

/// Whether the signed-in user is an admin. Live: flips as soon as the owner
/// grants or revokes the role in Admin → Users.
final isAdminProvider = StreamProvider<bool>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(false);
  return ref.watch(authRepositoryProvider).watchIsAdmin();
});

/// True for the app owner (can't be deleted from inside the app).
final isOwnerProvider = StreamProvider<bool>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(false);
  return ref.watch(authRepositoryProvider).watchIsOwner();
});

/// True when an admin has blocked this account.
final isBlockedProvider = Provider<bool>((ref) => ref.watch(userProfileProvider).value?.blocked ?? false);

final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(userProfileRepositoryProvider).watch(uid);
});
