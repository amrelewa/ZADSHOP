import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/l10n_ext.dart';
import '../../domain/video.dart';

/// Red LIVE pill with a pulsing dot.
class LiveBadge extends StatefulWidget {
  const LiveBadge({super.key, this.large = false, this.label});
  final bool large;
  final String? label;

  @override
  State<LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<LiveBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.large ? 13.0 : 10.5;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: widget.large ? 10 : 7, vertical: widget.large ? 5 : 3),
      decoration: BoxDecoration(color: AppColors.live, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: Tween(begin: 0.35, end: 1.0).animate(_c),
            child: Container(
              width: size * 0.6,
              height: size * 0.6,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            ),
          ),
          SizedBox(width: size * 0.45),
          Text(
            widget.label ?? context.l10n.live,
            style: TextStyle(color: Colors.white, fontSize: size, fontWeight: FontWeight.w800, letterSpacing: 0.8),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.color = const Color(0xCC000000), this.fg = Colors.white});
  final String text;
  final Color color;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
      );
}

/// The right status badge for a video (LIVE / REPLAY / SOON), or nothing.
class VideoStatusBadge extends StatelessWidget {
  const VideoStatusBadge({super.key, required this.video});
  final Video video;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (video.isLiveNow) return const LiveBadge();
    if (video.isReplay) return _Pill(l.replay);
    if (video.isUpcoming) return _Pill(l.upcoming, color: AppColors.primary, fg: Colors.black);
    return const SizedBox.shrink();
  }
}

/// "360°" corner tag.
class ThreeSixtyTag extends StatelessWidget {
  const ThreeSixtyTag({super.key});

  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: _Pill('360°', color: Color(0x99000000)),
      );
}

String formatDuration(int seconds) {
  final h = seconds ~/ 3600, m = (seconds % 3600) ~/ 60, s = seconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}

/// Compact numbers: 950 → 950, 1234 → 1.2K.
String compactCount(int n) => n < 1000 ? '$n' : '${(n / 1000).toStringAsFixed(n < 10000 ? 1 : 0)}K';
