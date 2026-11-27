import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/category.dart';
import '../domain/person.dart';
import '../domain/video.dart';
import '../domain/video_source.dart';

DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;
Timestamp? _ts(DateTime? d) => d == null ? null : Timestamp.fromDate(d);

T _enum<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.firstWhere((e) => e.name == name, orElse: () => fallback);

Category categoryFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final d = doc.data() ?? const {};
  return Category(
    id: doc.id,
    nameEn: d['nameEn'] as String? ?? '',
    nameAr: d['nameAr'] as String?,
    icon: d['icon'] as String? ?? 'category',
    coverUrl: d['coverUrl'] as String?,
    order: (d['order'] as num?)?.toInt() ?? 0,
    isVisible: d['isVisible'] as bool? ?? true,
  );
}

Map<String, dynamic> categoryToMap(Category c) => {
      'nameEn': c.nameEn.trim(),
      'nameAr': c.nameAr?.trim(),
      'icon': c.icon,
      'coverUrl': c.coverUrl,
      'order': c.order,
      'isVisible': c.isVisible,
      'updatedAt': FieldValue.serverTimestamp(),
    };

/// Returns null for malformed documents (e.g. missing source) so one bad
/// document never breaks the whole catalog.
Video? videoFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final d = doc.data();
  if (d == null) return null;
  final source = VideoSource.fromMap((d['source'] as Map?)?.cast<String, dynamic>());
  if (source == null) return null;
  return Video(
    id: doc.id,
    title: d['title'] as String? ?? '',
    titleAr: d['titleAr'] as String?,
    description: d['description'] as String? ?? '',
    descriptionAr: d['descriptionAr'] as String?,
    categoryId: d['categoryId'] as String? ?? '',
    thumbnailUrl: d['thumbnailUrl'] as String?,
    type: _enum(VideoType.values, d['type'], VideoType.recorded),
    status: _enum(VideoStatus.values, d['status'], VideoStatus.ready),
    isPublished: d['isPublished'] as bool? ?? false,
    isFeatured: d['isFeatured'] as bool? ?? false,
    source: source,
    stereo: _enum(StereoMode.values, d['stereo'], StereoMode.mono),
    durationSec: (d['durationSec'] as num?)?.toInt(),
    scheduledAt: _date(d['scheduledAt']),
    startedAt: _date(d['startedAt']),
    endedAt: _date(d['endedAt']),
    publishedAt: _date(d['publishedAt']),
    createdAt: _date(d['createdAt']),
    access: _enum(VideoAccess.values, d['access'], VideoAccess.free),
    peopleIds: (d['peopleIds'] as List?)?.whereType<String>().toList() ?? const [],
    commentsEnabled: d['commentsEnabled'] as bool? ?? true,
  );
}

Person personFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final d = doc.data() ?? const {};
  return Person(
    id: doc.id,
    name: d['name'] as String? ?? '',
    nameAr: d['nameAr'] as String?,
    type: _enum(PersonType.values, d['type'], PersonType.artist),
    photoUrl: d['photoUrl'] as String?,
  );
}

Map<String, dynamic> personToMap(Person p) => {
      'name': p.name.trim(),
      'nameAr': p.nameAr?.trim(),
      'type': p.type.name,
      'photoUrl': p.photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };

/// Lowercased words of both titles, kept for future server-side search.
List<String> searchKeywords(Video v) => {
      ...'${v.title} ${v.titleAr ?? ''}'.toLowerCase().split(RegExp(r'\s+')).where((w) => w.length > 1),
    }.toList();

Map<String, dynamic> videoToMap(Video v) => {
      'title': v.title.trim(),
      'titleAr': v.titleAr?.trim(),
      'description': v.description.trim(),
      'descriptionAr': v.descriptionAr?.trim(),
      'categoryId': v.categoryId,
      'thumbnailUrl': v.thumbnailUrl,
      'type': v.type.name,
      'status': v.status.name,
      'isPublished': v.isPublished,
      'isFeatured': v.isFeatured,
      'source': v.source.toMap(),
      'projection': 'equirectangular',
      'stereo': v.stereo.name,
      'durationSec': v.durationSec,
      'scheduledAt': _ts(v.scheduledAt),
      'startedAt': _ts(v.startedAt),
      'endedAt': _ts(v.endedAt),
      'publishedAt': _ts(v.publishedAt),
      'access': v.access.name,
      'peopleIds': v.peopleIds,
      'commentsEnabled': v.commentsEnabled,
      // Re-arm the "starting in 15 minutes" reminder when (re)scheduling ahead.
      if (v.scheduledAt != null && v.scheduledAt!.isAfter(DateTime.now().add(const Duration(minutes: 16))))
        'reminderSent': false,
      'searchKeywords': searchKeywords(v),
      'updatedAt': FieldValue.serverTimestamp(),
    };
