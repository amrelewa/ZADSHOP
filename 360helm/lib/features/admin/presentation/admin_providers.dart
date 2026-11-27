import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../catalog/domain/category.dart';
import '../../catalog/domain/video.dart';
import '../data/firestore_admin_repository.dart';
import '../domain/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => FirestoreAdminRepository(ref.watch(firestoreProvider), ref.watch(firebaseStorageProvider)),
);

final adminCategoriesProvider =
    StreamProvider.autoDispose<List<Category>>((ref) => ref.watch(adminRepositoryProvider).watchAllCategories());

final adminVideosProvider =
    StreamProvider.autoDispose<List<Video>>((ref) => ref.watch(adminRepositoryProvider).watchAllVideos());
