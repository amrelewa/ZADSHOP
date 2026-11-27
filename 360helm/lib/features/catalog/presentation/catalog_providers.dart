import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/firestore_catalog_repository.dart';
import '../domain/catalog_repository.dart';
import '../domain/category.dart';
import '../domain/video.dart';

final catalogRepositoryProvider =
    Provider<CatalogRepository>((ref) => FirestoreCatalogRepository(ref.watch(firestoreProvider)));

final presenceRepositoryProvider =
    Provider<PresenceRepository>((ref) => FirestorePresenceRepository(ref.watch(firestoreProvider)));

/// Visible categories in admin order.
final categoriesProvider = StreamProvider<List<Category>>((ref) => ref
    .watch(catalogRepositoryProvider)
    .watchCategories()
    .map((all) => all.where((c) => c.isVisible).toList()..sort((a, b) => a.order.compareTo(b.order))));

/// All published videos, newest first.
final publishedVideosProvider =
    StreamProvider<List<Video>>((ref) => ref.watch(catalogRepositoryProvider).watchPublishedVideos());

/// The video that is live right now (the most recently started), if any.
final liveNowProvider = Provider<Video?>((ref) {
  final live = (ref.watch(publishedVideosProvider).value ?? const <Video>[]).where((v) => v.isLiveNow).toList()
    ..sort((a, b) => (b.startedAt ?? b.sortDate).compareTo(a.startedAt ?? a.sortDate));
  return live.isEmpty ? null : live.first;
});

final featuredVideosProvider = Provider<List<Video>>((ref) => (ref.watch(publishedVideosProvider).value ?? const [])
    .where((v) => v.isFeatured && !v.isLiveNow && !v.isUpcoming)
    .take(6)
    .toList());

/// Videos of one category: live first, then newest.
final videosByCategoryProvider = Provider.family<List<Video>, String>((ref, categoryId) {
  final list = (ref.watch(publishedVideosProvider).value ?? const <Video>[])
      .where((v) => v.categoryId == categoryId)
      .toList();
  list.sort((a, b) {
    if (a.isLiveNow != b.isLiveNow) return a.isLiveNow ? -1 : 1;
    return b.sortDate.compareTo(a.sortDate);
  });
  return list;
});

final categoryByIdProvider = Provider.family<Category?, String>((ref, id) {
  for (final c in ref.watch(categoriesProvider).value ?? const <Category>[]) {
    if (c.id == id) return c;
  }
  return null;
});

final videoByIdProvider = Provider.family<Video?, String>((ref, id) {
  for (final v in ref.watch(publishedVideosProvider).value ?? const <Video>[]) {
    if (v.id == id) return v;
  }
  return null;
});

/// Concurrent viewers of a live video.
final viewerCountProvider = StreamProvider.autoDispose.family<int, String>(
  (ref, videoId) => ref.watch(presenceRepositoryProvider).watchViewerCount(videoId),
);

/// Normalizes text for search: lowercase, Arabic letter variants unified,
/// diacritics removed — so "احلام" finds "أحلام".
String normalizeForSearch(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[ً-ْـ]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

/// Pure search over the catalog (titles, descriptions, category names).
List<Video> searchVideos(List<Video> videos, List<Category> categories, String query) {
  final terms = normalizeForSearch(query).split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  if (terms.isEmpty) return const [];
  final catNames = {for (final c in categories) c.id: '${c.nameEn} ${c.nameAr ?? ''}'};
  return videos.where((v) {
    final hay = normalizeForSearch(
      '${v.title} ${v.titleAr ?? ''} ${v.description} ${v.descriptionAr ?? ''} ${catNames[v.categoryId] ?? ''}',
    );
    return terms.every(hay.contains);
  }).toList();
}
