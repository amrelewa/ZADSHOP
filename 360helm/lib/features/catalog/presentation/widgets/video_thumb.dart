import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Image for thumbnails / covers. `asset:` prefix = bundled asset (demo),
/// otherwise a network URL. Falls back to a branded placeholder.
class VideoThumb extends StatelessWidget {
  const VideoThumb({super.key, required this.url, this.fit = BoxFit.cover});

  final String? url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final u = url;
    const placeholder = _Placeholder();
    if (u == null || u.isEmpty) return placeholder;
    if (u.startsWith('data:')) {
      return Image.memory(UriData.parse(u).contentAsBytes(), fit: fit, errorBuilder: (_, _, _) => placeholder);
    }
    if (u.startsWith('asset:')) {
      return Image.asset(u.substring(6), fit: fit, errorBuilder: (_, _, _) => placeholder);
    }
    return Image.network(
      u,
      fit: fit,
      errorBuilder: (_, _, _) => placeholder,
      frameBuilder: (context, child, frame, sync) => AnimatedOpacity(
        opacity: frame == null && !sync ? 0 : 1,
        duration: const Duration(milliseconds: 300),
        child: child,
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.surfaceHigh, AppColors.surface],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(child: Icon(Icons.threesixty_rounded, color: AppColors.textMuted, size: 36)),
      );
}
