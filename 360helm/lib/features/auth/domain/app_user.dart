/// The signed-in user as the app sees it. Independent of Firebase types.
class AppUser {
  const AppUser({
    required this.uid,
    this.email,
    this.phoneNumber,
    this.displayName,
    this.photoUrl,
    this.providerIds = const [],
  });

  final String uid;
  final String? email;
  final String? phoneNumber;
  final String? displayName;
  final String? photoUrl;

  /// e.g. ['google.com'], ['apple.com'], ['password'], ['phone'].
  final List<String> providerIds;

  /// Best label to greet the user with.
  String get bestName {
    if (displayName?.trim().isNotEmpty ?? false) return displayName!.trim();
    if (email != null) return email!.split('@').first;
    return phoneNumber ?? '';
  }

  @override
  bool operator ==(Object other) =>
      other is AppUser &&
      other.uid == uid &&
      other.email == email &&
      other.phoneNumber == phoneNumber &&
      other.displayName == displayName &&
      other.photoUrl == photoUrl;

  @override
  int get hashCode => Object.hash(uid, email, phoneNumber, displayName, photoUrl);
}
