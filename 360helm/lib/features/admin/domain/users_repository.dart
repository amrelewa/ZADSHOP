import 'managed_user.dart';

/// User & role management for the admin panel. Security rules enforce:
/// only admins may call these, nobody can demote/block the owner, and an
/// admin can't remove their own admin role (no accidental lock-out).
abstract interface class UsersRepository {
  /// All registered users with their role, newest first.
  Stream<List<ManagedUser>> watchUsers();

  /// Grants (creates `admins/{uid}`) or revokes the admin role.
  Future<void> setAdmin(String uid, {required bool admin});

  /// Blocks / unblocks a viewer (admins can't be blocked: demote first).
  Future<void> setBlocked(String uid, {required bool blocked});
}
