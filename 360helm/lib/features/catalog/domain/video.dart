import 'video_source.dart';

enum VideoType { live, recorded }

/// Lives go scheduled → live → ended (= replay). Recorded videos are `ready`.
enum VideoStatus { scheduled, live, ended, ready }

/// How the two eyes are packed in a stereoscopic 360 video.
enum StereoMode { mono, topBottom, leftRight }

enum VideoAccess { free, premium }

/// Firestore `videos/{id}`. See docs/DATA_MODEL.md.
class Video {
  const Video({
    required this.id,
    required this.title,
    this.titleAr,
    this.description = '',
    this.descriptionAr,
    required this.categoryId,
    this.thumbnailUrl,
    this.type = VideoType.recorded,
    this.status = VideoStatus.ready,
    this.isPublished = false,
    this.isFeatured = false,
    required this.source,
    this.stereo = StereoMode.mono,
    this.durationSec,
    this.scheduledAt,
    this.startedAt,
    this.endedAt,
    this.publishedAt,
    this.createdAt,
    this.access = VideoAccess.free,
    this.peopleIds = const [],
    this.commentsEnabled = true,
  });

  final String id;
  final String title;
  final String? titleAr;
  final String description;
  final String? descriptionAr;
  final String categoryId;
  final String? thumbnailUrl;
  final VideoType type;
  final VideoStatus status;
  final bool isPublished;
  final bool isFeatured;
  final VideoSource source;
  final StereoMode stereo;
  final int? durationSec;
  final DateTime? scheduledAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final DateTime? publishedAt;
  final DateTime? createdAt;

  /// Reserved for RevenueCat (not enforced yet).
  final VideoAccess access;

  /// Optional: artists / bands / people / companies in this video.
  final List<String> peopleIds;

  /// Admin can turn comments / live chat off per video.
  final bool commentsEnabled;

  /// Scheduled in the future (shows a countdown on Home).
  bool get isScheduledAhead => isUpcoming && scheduledAt != null && scheduledAt!.isAfter(DateTime.now());

  bool get isLiveNow => type == VideoType.live && status == VideoStatus.live;
  bool get isReplay => type == VideoType.live && status == VideoStatus.ended;
  bool get isUpcoming => type == VideoType.live && status == VideoStatus.scheduled;

  String localizedTitle(String languageCode) =>
      languageCode == 'ar' && (titleAr?.trim().isNotEmpty ?? false) ? titleAr! : title;

  String localizedDescription(String languageCode) =>
      languageCode == 'ar' && (descriptionAr?.trim().isNotEmpty ?? false) ? descriptionAr! : description;

  /// Explicit thumbnail, else YouTube's own thumbnail.
  String? get effectiveThumbnail =>
      thumbnailUrl ?? switch (source) { YouTubeSource s => s.thumbnailUrl, _ => null };

  /// Newest first: live now, then by published/started date.
  DateTime get sortDate => publishedAt ?? startedAt ?? createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  Video copyWith({
    String? id,
    String? title,
    String? titleAr,
    String? description,
    String? descriptionAr,
    String? categoryId,
    String? thumbnailUrl,
    VideoType? type,
    VideoStatus? status,
    bool? isPublished,
    bool? isFeatured,
    VideoSource? source,
    StereoMode? stereo,
    int? durationSec,
    DateTime? scheduledAt,
    DateTime? startedAt,
    DateTime? endedAt,
    DateTime? publishedAt,
    DateTime? createdAt,
    VideoAccess? access,
    List<String>? peopleIds,
    bool? commentsEnabled,
    bool clearSchedule = false,
  }) =>
      Video(
        id: id ?? this.id,
        title: title ?? this.title,
        titleAr: titleAr ?? this.titleAr,
        description: description ?? this.description,
        descriptionAr: descriptionAr ?? this.descriptionAr,
        categoryId: categoryId ?? this.categoryId,
        thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
        type: type ?? this.type,
        status: status ?? this.status,
        isPublished: isPublished ?? this.isPublished,
        isFeatured: isFeatured ?? this.isFeatured,
        source: source ?? this.source,
        stereo: stereo ?? this.stereo,
        durationSec: durationSec ?? this.durationSec,
        scheduledAt: clearSchedule ? null : (scheduledAt ?? this.scheduledAt),
        startedAt: startedAt ?? this.startedAt,
        endedAt: endedAt ?? this.endedAt,
        publishedAt: publishedAt ?? this.publishedAt,
        createdAt: createdAt ?? this.createdAt,
        access: access ?? this.access,
        peopleIds: peopleIds ?? this.peopleIds,
        commentsEnabled: commentsEnabled ?? this.commentsEnabled,
      );
}
