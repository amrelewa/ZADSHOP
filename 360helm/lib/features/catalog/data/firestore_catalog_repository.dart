import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/catalog_repository.dart';
import '../domain/category.dart';
import '../domain/person.dart';
import '../domain/video.dart';
import 'catalog_mappers.dart';

class FirestoreCatalogRepository implements CatalogRepository {
  FirestoreCatalogRepository(this._db);
  final FirebaseFirestore _db;

  @override
  Stream<List<Category>> watchCategories() => _db
      .collection('categories')
      .orderBy('order')
      .snapshots()
      .map((s) => s.docs.map(categoryFromDoc).toList());

  @override
  Stream<List<Video>> watchPublishedVideos() => _db
      .collection('videos')
      .where('isPublished', isEqualTo: true) // required by the security rules
      .snapshots()
      .map((s) => s.docs.map(videoFromDoc).whereType<Video>().toList()
        ..sort((a, b) => b.sortDate.compareTo(a.sortDate)));

  @override
  Stream<List<Person>> watchPeople() =>
      _db.collection('people').orderBy('name').snapshots().map((s) => s.docs.map(personFromDoc).toList());
}

class FirestorePresenceRepository implements PresenceRepository {
  FirestorePresenceRepository(this._db);
  final FirebaseFirestore _db;

  static const _window = Duration(seconds: 75);

  CollectionReference<Map<String, dynamic>> _viewers(String videoId) =>
      _db.collection('videos').doc(videoId).collection('viewers');

  @override
  Future<void> heartbeat({required String videoId, required String uid}) =>
      _viewers(videoId).doc(uid).set({'lastSeen': FieldValue.serverTimestamp()});

  @override
  Future<void> leave({required String videoId, required String uid}) => _viewers(videoId).doc(uid).delete();

  @override
  Stream<int> watchViewerCount(String videoId) async* {
    Future<int> count() async {
      final since = Timestamp.fromDate(DateTime.now().subtract(_window));
      final agg = await _viewers(videoId).where('lastSeen', isGreaterThan: since).count().get();
      return agg.count ?? 0;
    }

    while (true) {
      try {
        yield await count();
      } catch (_) {/* offline / permission: keep last value */}
      await Future<void>.delayed(const Duration(seconds: 20));
    }
  }
}
