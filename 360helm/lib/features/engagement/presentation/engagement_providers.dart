import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/firestore_engagement_repository.dart';
import '../domain/engagement.dart';

final engagementRepositoryProvider =
    Provider<EngagementRepository>((ref) => FirestoreEngagementRepository(ref.watch(firestoreProvider)));

final videoStatsProvider = StreamProvider.autoDispose.family<VideoStats, String>(
  (ref, videoId) => ref.watch(engagementRepositoryProvider).watchStats(videoId),
);

final likedProvider = StreamProvider.autoDispose.family<bool, String>((ref, videoId) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(false);
  return ref.watch(engagementRepositoryProvider).watchLiked(videoId: videoId, uid: uid);
});

final commentsProvider = StreamProvider.autoDispose.family<List<Comment>, String>(
  (ref, videoId) => ref.watch(engagementRepositoryProvider).watchComments(videoId),
);
