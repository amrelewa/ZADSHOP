import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore document `users/{uid}`. See docs/DATA_MODEL.md.
class UserProfile {
  const UserProfile({
    required this.uid,
    this.displayName,
    this.email,
    this.phoneNumber,
    this.photoUrl,
    this.locale,
    this.isPremium = false,
    this.blocked = false,
    this.createdAt,
    this.lastLoginAt,
  });

  final String uid;
  final String? displayName;
  final String? email;
  final String? phoneNumber;
  final String? photoUrl;
  final String? locale;

  /// Reserved for RevenueCat subscriptions later. Only the backend may set it.
  final bool isPremium;

  /// Set by an admin (Admin → Users). Blocked users see no content.
  final bool blocked;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;

  factory UserProfile.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return UserProfile(
      uid: doc.id,
      displayName: d['displayName'] as String?,
      email: d['email'] as String?,
      phoneNumber: d['phoneNumber'] as String?,
      photoUrl: d['photoUrl'] as String?,
      locale: d['locale'] as String?,
      isPremium: d['isPremium'] as bool? ?? false,
      blocked: d['blocked'] as bool? ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      lastLoginAt: (d['lastLoginAt'] as Timestamp?)?.toDate(),
    );
  }
}
