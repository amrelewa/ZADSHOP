import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../catalog/domain/category.dart';
import '../../catalog/domain/video.dart';
import '../data/firestore_admin_repository.dart';
import '../data/firestore_users_repository.dart';
import '../domain/admin_repository.dart';
import '../domain/managed_user.dart';
import '../domain/users_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => FirestoreAdminRepository(ref.watch(firestoreProvider), ref.watch(firebaseStorageProvider)),
);

final adminCategoriesProvider =
    StreamProvider.autoDispose<List<Category>>((ref) => ref.watch(adminRepositoryProvider).watchAllCategories());

final adminVideosProvider =
    StreamProvider.autoDispose<List<Video>>((ref) => ref.watch(adminRepositoryProvider).watchAllVideos());

final usersRepositoryProvider = Provider<UsersRepository>(
  (ref) => FirestoreUsersRepository(ref.watch(firestoreProvider), ref.watch(firebaseAuthProvider)),
);

final managedUsersProvider =
    StreamProvider.autoDispose<List<ManagedUser>>((ref) => ref.watch(usersRepositoryProvider).watchUsers());
