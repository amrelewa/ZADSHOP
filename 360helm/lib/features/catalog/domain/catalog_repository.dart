import 'category.dart';
import 'person.dart';
import 'video.dart';

/// Read side for viewers. The catalog is small (one publisher), so the app
/// streams all published videos once and derives rows, featured, live and
/// search client-side: one cheap query, no composite indexes.
abstract interface class CatalogRepository {
  /// All categories ordered by `order` (hidden ones included; UI filters).
  Stream<List<Category>> watchCategories();

  /// Every published video (recorded, live now, replays, upcoming).
  Stream<List<Video>> watchPublishedVideos();

  /// Artists, bands, people and companies (alphabetical).
  Stream<List<Person>> watchPeople();
}

/// Live presence: who is watching right now.
abstract interface class PresenceRepository {
  /// Call every ~30 s while a viewer watches a live video.
  Future<void> heartbeat({required String videoId, required String uid});
  Future<void> leave({required String videoId, required String uid});

  /// Approximate concurrent viewers (heartbeat in the last ~75 s), refreshed periodically.
  Stream<int> watchViewerCount(String videoId);
}
