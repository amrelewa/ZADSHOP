import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../catalog/domain/video.dart';
import '../../catalog/presentation/widgets/async_states.dart';
import '../../catalog/presentation/widgets/badges.dart';
import '../../catalog/presentation/widgets/video_thumb.dart';
import '../../engagement/domain/engagement.dart';
import '../../engagement/presentation/engagement_providers.dart';
import 'admin_providers.dart';

/// Stats for every video (views, likes, comments, shares, live peak).
final _allStatsProvider = FutureProvider.autoDispose<(List<Video>, Map<String, VideoStats>)>((ref) async {
  final videos = await ref.watch(adminVideosProvider.future);
  final stats = await ref.read(engagementRepositoryProvider).statsFor([for (final v in videos) v.id]);
  return (videos, stats);
});

class StatsTab extends ConsumerWidget {
  const StatsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final users = ref.watch(managedUsersProvider).value?.length;
    return ref.watch(_allStatsProvider).when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (_, _) => ErrorState(onRetry: () => ref.invalidate(_allStatsProvider)),
          data: (data) {
            final (videos, stats) = data;
            int sum(int Function(VideoStats) f) => stats.values.fold(0, (a, s) => a + f(s));
            final peak = stats.values.fold(0, (a, s) => s.peakViewers > a ? s.peakViewers : a);
            final ranked = [...videos]..sort((a, b) => (stats[b.id]?.views ?? 0).compareTo(stats[a.id]?.views ?? 0));
            final tiles = <(IconData, String, int)>[
              (Icons.visibility_outlined, l.totalViews, sum((s) => s.views)),
              (Icons.favorite_border_rounded, l.totalLikes, sum((s) => s.likes)),
              (Icons.chat_bubble_outline_rounded, l.commentsLabel, sum((s) => s.comments)),
              (Icons.reply_rounded, l.totalShares, sum((s) => s.shares)),
              (Icons.sensors_rounded, l.peakViewers, peak),
              if (users != null) (Icons.group_outlined, l.users, users),
            ];
            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => ref.invalidate(_allStatsProvider),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.05,
                    children: [
                      for (final (icon, label, value) in tiles)
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(icon, color: AppColors.primary, size: 22),
                            const SizedBox(height: 6),
                            Text(compactCount(value),
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
                            Text(label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5)),
                          ]),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(l.topVideos, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final v in ranked.take(20))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(width: 72, height: 40, child: VideoThumb(url: v.effectiveThumbnail)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(v.localizedTitle(lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(
                                  '👁 ${compactCount(stats[v.id]?.views ?? 0)}   ♥ ${compactCount(stats[v.id]?.likes ?? 0)}   '
                                  '💬 ${compactCount(stats[v.id]?.comments ?? 0)}'
                                  '${(stats[v.id]?.peakViewers ?? 0) > 0 ? '   ${l.peakViewers}: ${compactCount(stats[v.id]!.peakViewers)}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                ),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
  }
}
