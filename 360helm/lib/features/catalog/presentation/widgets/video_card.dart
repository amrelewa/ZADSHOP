import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/video.dart';
import '../catalog_providers.dart';
import 'badges.dart';
import 'video_thumb.dart';

/// 16:9 thumbnail card with status badge, 360 tag, duration and title.
class VideoCard extends ConsumerWidget {
  const VideoCard({super.key, required this.video, this.width});

  final Video video;
  final double? width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    final people = [for (final id in video.peopleIds) ?ref.watch(personByIdProvider(id))];
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push(Routes.watch(video.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    VideoThumb(url: video.effectiveThumbnail),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.center,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0x99000000)],
                        ),
                      ),
                    ),
                    PositionedDirectional(top: 8, start: 8, child: VideoStatusBadge(video: video)),
                    const PositionedDirectional(top: 8, end: 8, child: ThreeSixtyTag()),
                    if (video.durationSec != null && !video.isLiveNow)
                      PositionedDirectional(
                        bottom: 8,
                        end: 8,
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            formatDuration(video.durationSec!),
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              video.localizedTitle(lang),
              // One line when the people line is shown, so every card keeps the same height.
              maxLines: people.isEmpty ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5, height: 1.3),
            ),
            if (people.isNotEmpty)
              Text(
                people.map((p) => p.localizedName(lang)).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}
