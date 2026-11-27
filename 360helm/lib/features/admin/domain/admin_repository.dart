import 'dart:typed_data';

import '../../catalog/domain/category.dart';
import '../../catalog/domain/person.dart';
import '../../catalog/domain/video.dart';

/// Write side, used only by the admin panel (security rules enforce it).
abstract interface class AdminRepository {
  Stream<List<Category>> watchAllCategories();

  /// Includes drafts, newest first.
  Stream<List<Video>> watchAllVideos();

  /// Creates when `category.id` is empty; returns the id.
  Future<String> saveCategory(Category category);
  Future<void> deleteCategory(String id);

  /// Persists the new order (index in list = `order`).
  Future<void> reorderCategories(List<String> orderedIds);

  /// Creates when `video.id` is empty; returns the id.
  Future<String> saveVideo(Video video);
  Future<void> deleteVideo(String id);

  /// status → live, startedAt = now, published.
  Future<void> goLive(String videoId);

  /// status → ended (it becomes a replay automatically).
  Future<void> endLive(String videoId);

  /// Creates when `person.id` is empty; returns the id.
  Future<String> savePerson(Person person);

  /// Deletes the person and removes them from every video.
  Future<void> deletePerson(String id);

  /// Uploads an image to Storage and returns its download URL.
  /// [folder] is `thumbnails`, `categories` or `people`.
  Future<String> uploadImage({required String folder, required String fileName, required Uint8List bytes});

  /// Queues a push to every user (FCM topic `live`); a Cloud Function sends it.
  Future<void> sendNotification({required String title, required String body, String? videoId});
}
