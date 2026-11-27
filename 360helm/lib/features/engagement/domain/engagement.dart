/// Counters shown on a video (likes, comments, shares, views, live peak).
class VideoStats {
  const VideoStats({this.views = 0, this.likes = 0, this.comments = 0, this.shares = 0, this.peakViewers = 0});
  final int views;
  final int likes;
  final int comments;
  final int shares;

  /// Highest concurrent viewers while live (recorded by the server).
  final int peakViewers;

  VideoStats copyWith({int? views, int? likes, int? comments, int? shares, int? peakViewers}) => VideoStats(
        views: views ?? this.views,
        likes: likes ?? this.likes,
        comments: comments ?? this.comments,
        shares: shares ?? this.shares,
        peakViewers: peakViewers ?? this.peakViewers,
      );
}

/// `videos/{id}/comments/{commentId}` — live chat during lives, comments on
/// recorded videos.
class Comment {
  const Comment({
    required this.id,
    required this.uid,
    required this.authorName,
    this.authorPhoto,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String uid;
  final String authorName;
  final String? authorPhoto;
  final String text;
  final DateTime createdAt;

  static const maxLength = 300;
}

abstract interface class EngagementRepository {
  Stream<VideoStats> watchStats(String videoId);

  Stream<bool> watchLiked({required String videoId, required String uid});
  Future<void> setLiked({required String videoId, required String uid, required bool liked});

  /// Newest last; at most [limit] (live chat shows the latest).
  Stream<List<Comment>> watchComments(String videoId, {int limit = 50});
  Future<void> addComment({
    required String videoId,
    required String uid,
    required String authorName,
    String? authorPhoto,
    required String text,
  });

  /// Own comments (or any, for admins — enforced by the rules).
  Future<void> deleteComment({required String videoId, required String commentId});

  /// +1 view (once per opening of the player).
  Future<void> recordView(String videoId);
  Future<void> recordShare(String videoId);

  /// Admin dashboard: stats for many videos at once.
  Future<Map<String, VideoStats>> statsFor(List<String> videoIds);
}
