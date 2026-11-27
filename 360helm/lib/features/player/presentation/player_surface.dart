import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/l10n_ext.dart';
import '../../catalog/domain/video.dart';
import '../../catalog/domain/video_source.dart';
import '../data/motion_tracker.dart';
import '../domain/player_view_controller.dart';
import 'surfaces/panorama_shader_surface.dart';
import 'surfaces/webview_player_surface.dart';

typedef PlayerSurfaceBuilder = Widget Function(Video video, PlayerViewController controller);

/// Picks the renderer for a source. Override in tests.
final playerSurfaceBuilderProvider = Provider<PlayerSurfaceBuilder>((ref) => defaultPlayerSurface);

final motionTrackerProvider = Provider<MotionTracker>((ref) => SensorsMotionTracker());

Widget defaultPlayerSurface(Video video, PlayerViewController controller) => switch (video.source) {
      PanoramaImageSource s => PanoramaShaderSurface(imageUrl: s.url, stereo: video.stereo, controller: controller),
      _ when kIsWeb => const _WebUnsupported(),
      _ => WebViewPlayerSurface(video: video, controller: controller),
    };

class _WebUnsupported extends StatelessWidget {
  const _WebUnsupported();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(context.l10n.playerNotSupportedWeb,
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
          ),
        ),
      );
}
