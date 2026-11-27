import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/managed_user.dart';
import '../domain/users_repository.dart';

class FirestoreUsersRepository implements UsersRepository {
  FirestoreUsersRepository(this._db, this._auth);
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  @override
  Stream<List<ManagedUser>> watchUsers() {
    // Join users/* with admins/* client-side; re-emit when either changes.
    late StreamController<List<ManagedUser>> out;
    QuerySnapshot<Map<String, dynamic>>? users, admins;
    final subs = <StreamSubscription<Object?>>[];

    void emit() {
      if (users == null || admins == null) return;
      final adminDocs = {for (final d in admins!.docs) d.id: d.data()};
      final list = users!.docs.map((doc) {
        final d = doc.data();
        DateTime? date(String k) => (d[k] as Timestamp?)?.toDate();
        final adminDoc = adminDocs[doc.id];
        return ManagedUser(
          uid: doc.id,
          displayName: d['displayName'] as String?,
          email: d['email'] as String?,
          phoneNumber: d['phoneNumber'] as String?,
          photoUrl: d['photoUrl'] as String?,
          providers: (d['providers'] as List?)?.cast<String>() ?? const [],
          createdAt: date('createdAt'),
          lastLoginAt: date('lastLoginAt'),
          isAdmin: adminDoc != null,
          isOwner: adminDoc?['owner'] == true,
          blocked: d['blocked'] == true,
        );
      }).toList()
        ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      out.add(list);
    }

    out = StreamController<List<ManagedUser>>(
      onListen: () {
        subs
          ..add(_db.collection('users').snapshots().listen((s) {
            users = s;
            emit();
          }, onError: out.addError))
          ..add(_db.collection('admins').snapshots().listen((s) {
            admins = s;
            emit();
          }, onError: out.addError));
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return out.stream;
  }

  @override
  Future<void> setAdmin(String uid, {required bool admin}) {
    final ref = _db.collection('admins').doc(uid);
    if (!admin) return ref.delete();
    return ref.set({'grantedBy': _auth.currentUser?.uid, 'grantedAt': FieldValue.serverTimestamp()});
  }

  @override
  Future<void> setBlocked(String uid, {required bool blocked}) => _db.collection('users').doc(uid).update({
        'blocked': blocked,
        'blockedAt': blocked ? FieldValue.serverTimestamp() : null,
      });
}
