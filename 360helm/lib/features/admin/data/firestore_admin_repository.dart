import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../catalog/data/catalog_mappers.dart';
import '../../catalog/domain/category.dart';
import '../../catalog/domain/person.dart';
import '../../catalog/domain/video.dart';
import '../domain/admin_repository.dart';

class FirestoreAdminRepository implements AdminRepository {
  FirestoreAdminRepository(this._db, this._storage);
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  CollectionReference<Map<String, dynamic>> get _categories => _db.collection('categories');
  CollectionReference<Map<String, dynamic>> get _videos => _db.collection('videos');

  @override
  Stream<List<Category>> watchAllCategories() =>
      _categories.orderBy('order').snapshots().map((s) => s.docs.map(categoryFromDoc).toList());

  @override
  Stream<List<Video>> watchAllVideos() => _videos.snapshots().map((s) {
        final list = s.docs.map(videoFromDoc).whereType<Video>().toList();
        list.sort((a, b) => (b.createdAt ?? b.sortDate).compareTo(a.createdAt ?? a.sortDate));
        return list;
      });

  @override
  Future<String> saveCategory(Category c) async {
    if (c.id.isEmpty) {
      final count = (await _categories.count().get()).count ?? 0;
      final ref = await _categories.add({
        ...categoryToMap(c.copyWith(order: count)),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    }
    await _categories.doc(c.id).set(categoryToMap(c), SetOptions(merge: true));
    return c.id;
  }

  @override
  Future<void> deleteCategory(String id) => _categories.doc(id).delete();

  @override
  Future<void> reorderCategories(List<String> orderedIds) {
    final batch = _db.batch();
    for (var i = 0; i < orderedIds.length; i++) {
      batch.update(_categories.doc(orderedIds[i]), {'order': i});
    }
    return batch.commit();
  }

  @override
  Future<String> saveVideo(Video v) async {
    final now = DateTime.now();
    // First publish stamps publishedAt so "newest" ordering works.
    final video = v.isPublished && v.publishedAt == null ? v.copyWith(publishedAt: now) : v;
    if (video.id.isEmpty) {
      final ref = await _videos.add({...videoToMap(video), 'createdAt': FieldValue.serverTimestamp()});
      return ref.id;
    }
    await _videos.doc(video.id).set(videoToMap(video), SetOptions(merge: true));
    return video.id;
  }

  @override
  Future<void> deleteVideo(String id) => _videos.doc(id).delete();

  @override
  Future<void> goLive(String videoId) => _videos.doc(videoId).update({
        'type': VideoType.live.name,
        'status': VideoStatus.live.name,
        'isPublished': true,
        'startedAt': FieldValue.serverTimestamp(),
        'publishedAt': FieldValue.serverTimestamp(),
        'endedAt': null,
      });

  @override
  Future<void> endLive(String videoId) => _videos.doc(videoId).update({
        'status': VideoStatus.ended.name,
        'endedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<String> savePerson(Person p) async {
    final people = _db.collection('people');
    if (p.id.isEmpty) {
      final ref = await people.add({...personToMap(p), 'createdAt': FieldValue.serverTimestamp()});
      return ref.id;
    }
    await people.doc(p.id).set(personToMap(p), SetOptions(merge: true));
    return p.id;
  }

  @override
  Future<void> deletePerson(String id) async {
    final batch = _db.batch();
    final linked = await _videos.where('peopleIds', arrayContains: id).get();
    for (final v in linked.docs) {
      batch.update(v.reference, {'peopleIds': FieldValue.arrayRemove([id])});
    }
    batch.delete(_db.collection('people').doc(id));
    await batch.commit();
  }

  @override
  Future<String> uploadImage({required String folder, required String fileName, required Uint8List bytes}) async {
    final ref = _storage.ref('$folder/$fileName');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }

  @override
  Future<void> sendNotification({required String title, required String body, String? videoId}) =>
      _db.collection('notifications').add({
        'title': title,
        'body': body,
        'videoId': videoId,
        'topic': 'live',
        'createdAt': FieldValue.serverTimestamp(),
      });
}
