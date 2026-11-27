import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/engagement.dart';

/// Layout:
/// - `video_stats/{videoId}`: {views, shares, peakViewers} counters
///   (+1 increments only — see the rules; peakViewers is written by the server)
/// - `videos/{id}/likes/{uid}`: one doc per like → counted with count()
/// - `videos/{id}/comments/{commentId}` → counted with count()
class FirestoreEngagementRepository implements EngagementRepository {
  FirestoreEngagementRepository(this._db);
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _stats(String id) => _db.collection('video_stats').doc(id);
  CollectionReference<Map<String, dynamic>> _likes(String id) => _db.collection('videos').doc(id).collection('likes');
  CollectionReference<Map<String, dynamic>> _comments(String id) =>
      _db.collection('videos').doc(id).collection('comments');

  Future<int> _count(Query<Map<String, dynamic>> q) async => (await q.count().get()).count ?? 0;

  @override
  Stream<VideoStats> watchStats(String videoId) {
    late StreamController<VideoStats> out;
    var current = const VideoStats();
    StreamSubscription<Object?>? statsSub, likesSub, commentsSub;
    out = StreamController<VideoStats>(
      onListen: () {
        statsSub = _stats(videoId).snapshots().listen((s) {
          final d = s.data() ?? const {};
          current = current.copyWith(
            views: (d['views'] as num?)?.toInt() ?? 0,
            shares: (d['shares'] as num?)?.toInt() ?? 0,
            peakViewers: (d['peakViewers'] as num?)?.toInt() ?? 0,
          );
          out.add(current);
        }, onError: (_) {});
        // Re-count likes/comments when they change (count() = 1 read per 1000 docs).
        likesSub = _likes(videoId).snapshots().listen((_) async {
          current = current.copyWith(likes: await _count(_likes(videoId)));
          if (!out.isClosed) out.add(current);
        }, onError: (_) {});
        commentsSub = _comments(videoId).orderBy('createdAt', descending: true).limit(1).snapshots().listen((_) async {
          current = current.copyWith(comments: await _count(_comments(videoId)));
          if (!out.isClosed) out.add(current);
        }, onError: (_) {});
      },
      onCancel: () async {
        await statsSub?.cancel();
        await likesSub?.cancel();
        await commentsSub?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Stream<bool> watchLiked({required String videoId, required String uid}) =>
      _likes(videoId).doc(uid).snapshots().map((d) => d.exists);

  @override
  Future<void> setLiked({required String videoId, required String uid, required bool liked}) => liked
      ? _likes(videoId).doc(uid).set({'uid': uid, 'createdAt': FieldValue.serverTimestamp()})
      : _likes(videoId).doc(uid).delete();

  @override
  Stream<List<Comment>> watchComments(String videoId, {int limit = 50}) => _comments(videoId)
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs
          .map((d) {
            final m = d.data();
            return Comment(
              id: d.id,
              uid: m['uid'] as String? ?? '',
              authorName: m['authorName'] as String? ?? '',
              authorPhoto: m['authorPhoto'] as String?,
              text: m['text'] as String? ?? '',
              // Pending server timestamp → now (local echo).
              createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
            );
          })
          .toList()
          .reversed
          .toList());

  @override
  Future<void> addComment({
    required String videoId,
    required String uid,
    required String authorName,
    String? authorPhoto,
    required String text,
  }) =>
      _comments(videoId).add({
        'uid': uid,
        'authorName': authorName,
        'authorPhoto': authorPhoto,
        'text': text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> deleteComment({required String videoId, required String commentId}) =>
      _comments(videoId).doc(commentId).delete();

  @override
  Future<void> recordView(String videoId) =>
      _stats(videoId).set({'views': FieldValue.increment(1)}, SetOptions(merge: true));

  @override
  Future<void> recordShare(String videoId) =>
      _stats(videoId).set({'shares': FieldValue.increment(1)}, SetOptions(merge: true));

  @override
  Future<Map<String, VideoStats>> statsFor(List<String> videoIds) async {
    final result = <String, VideoStats>{};
    await Future.wait(videoIds.map((id) async {
      final s = (await _stats(id).get()).data() ?? const {};
      final likes = await _count(_likes(id));
      final comments = await _count(_comments(id));
      result[id] = VideoStats(
        views: (s['views'] as num?)?.toInt() ?? 0,
        shares: (s['shares'] as num?)?.toInt() ?? 0,
        peakViewers: (s['peakViewers'] as num?)?.toInt() ?? 0,
        likes: likes,
        comments: comments,
      );
    }));
    return result;
  }
}
