import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/l10n_ext.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../engagement/presentation/engagement_widgets.dart';
import '../../domain/video.dart';
import 'video_thumb.dart';

/// "2d 5h", "5h 42m", "12m 30s" — the two most significant units.
String formatCountdown(AppLocalizations l, Duration d) {
  if (d.isNegative || d.inSeconds < 60) return l.startingSoon;
  final days = d.inDays, hours = d.inHours % 24, minutes = d.inMinutes % 60, seconds = d.inSeconds % 60;
  if (days > 0) return '${l.daysShort(days)} ${l.hoursShort(hours)}';
  if (d.inHours > 0) return '${l.hoursShort(hours)} ${l.minutesShort(minutes)}';
  return '${l.minutesShort(minutes)} ${l.secondsShort(seconds)}';
}

/// Countdown card for the next scheduled live.
class UpcomingBanner extends StatelessWidget {
  const UpcomingBanner({super.key, required this.video});
  final Video video;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: InkWell(
        key: const Key('upcoming_banner'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(Routes.watch(video.id)),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.6)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(children: [
            SizedBox(width: 128, height: 86, child: VideoThumb(url: video.effectiveThumbnail)),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.upcomingLive,
                      style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                  const SizedBox(height: 4),
                  Text(video.localizedTitle(lang),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Ticker(
                    builder: (_) => Text(
                      l.startsIn(formatCountdown(l, video.scheduledAt!.difference(DateTime.now()))),
                      key: const Key('countdown'),
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ),
                ]),
              ),
            ),
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 12),
              child: Icon(Icons.notifications_active_outlined, color: AppColors.primary),
            ),
          ]),
        ),
      ),
    );
  }
}
