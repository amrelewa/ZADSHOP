import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../auth/domain/app_user.dart';
import '../domain/user_profile.dart';

final userProfileRepositoryProvider = Provider<UserProfileRepository>(
  (ref) => UserProfileRepository(ref.watch(firestoreProvider), ref.watch(firebaseStorageProvider)),
);

class UserProfileRepository {
  UserProfileRepository(this._db, this._storage);

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection('users').doc(uid);

  Stream<UserProfile?> watch(String uid) =>
      _doc(uid).snapshots().map((s) => s.exists ? UserProfile.fromFirestore(s) : null);

  /// Creates `users/{uid}` on first sign-in, refreshes `lastLoginAt` after that.
  /// Never touches `isPremium` (security rules forbid it anyway).
  Future<void> ensureProfile(AppUser user) async {
    final ref = _doc(user.uid);
    final snap = await ref.get();
    final now = FieldValue.serverTimestamp();
    if (!snap.exists) {
      await ref.set({
        'displayName': user.displayName,
        'email': user.email,
        'phoneNumber': user.phoneNumber,
        'photoUrl': user.photoUrl,
        'providers': user.providerIds,
        'isPremium': false,
        'createdAt': now,
        'lastLoginAt': now,
      });
    } else {
      final data = snap.data() ?? const {};
      await ref.update({
        'lastLoginAt': now,
        // Fill gaps only (e.g. a phone user who later links an email).
        if (data['email'] == null && user.email != null) 'email': user.email,
        if (data['phoneNumber'] == null && user.phoneNumber != null) 'phoneNumber': user.phoneNumber,
        if (data['displayName'] == null && user.displayName != null) 'displayName': user.displayName,
        if (data['photoUrl'] == null && user.photoUrl != null) 'photoUrl': user.photoUrl,
      });
    }
  }

  Future<void> update(String uid, {String? displayName, String? photoUrl, String? locale}) {
    return _doc(uid).set({
      'displayName': ?displayName,
      'photoUrl': ?photoUrl,
      'locale': ?locale,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Removes everything this app stores about the user (profile + photo).
  Future<void> deleteAllData(String uid) async {
    try {
      await _storage.ref('users/$uid/avatar.jpg').delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
    await _doc(uid).delete();
  }

  /// Uploads to `users/{uid}/avatar.jpg` and returns the download URL.
  Future<String> uploadAvatar(String uid, File file) async {
    final ref = _storage.ref('users/$uid/avatar.jpg');
    await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }
}
