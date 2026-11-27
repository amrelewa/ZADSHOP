import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/video.dart';
import 'badges.dart';
import 'video_thumb.dart';

/// 16:9 thumbnail card with status badge, 360 tag, duration and title.
class VideoCard extends StatelessWidget {
  const VideoCard({super.key, required this.video, this.width});

  final Video video;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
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
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}
