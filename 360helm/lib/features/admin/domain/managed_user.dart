/// A registered user as the admin sees them in the Users tab.
class ManagedUser {
  const ManagedUser({
    required this.uid,
    this.displayName,
    this.email,
    this.phoneNumber,
    this.photoUrl,
    this.providers = const [],
    this.createdAt,
    this.lastLoginAt,
    this.isAdmin = false,
    this.isOwner = false,
    this.blocked = false,
  });

  final String uid;
  final String? displayName;
  final String? email;
  final String? phoneNumber;
  final String? photoUrl;
  final List<String> providers;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;

  /// Has an `admins/{uid}` document (or the admin custom claim).
  final bool isAdmin;

  /// The app owner (`admins/{uid}.owner == true`): can't be demoted or blocked.
  final bool isOwner;

  /// Blocked users can sign in but can't see any content.
  final bool blocked;

  String get label {
    if (displayName?.trim().isNotEmpty ?? false) return displayName!.trim();
    return email ?? phoneNumber ?? uid;
  }

  String get contact => email ?? phoneNumber ?? '';

  ManagedUser copyWith({bool? isAdmin, bool? blocked}) => ManagedUser(
        uid: uid,
        displayName: displayName,
        email: email,
        phoneNumber: phoneNumber,
        photoUrl: photoUrl,
        providers: providers,
        createdAt: createdAt,
        lastLoginAt: lastLoginAt,
        isAdmin: isAdmin ?? this.isAdmin,
        isOwner: isOwner,
        blocked: blocked ?? this.blocked,
      );
}
