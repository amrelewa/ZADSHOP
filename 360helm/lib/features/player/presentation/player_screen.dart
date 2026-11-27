import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../../catalog/domain/video.dart';
import '../../catalog/domain/video_source.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../../catalog/presentation/widgets/badges.dart';
import '../../catalog/presentation/widgets/video_thumb.dart';
import '../../engagement/presentation/engagement_providers.dart';
import '../../engagement/presentation/engagement_widgets.dart';
import '../domain/player_view_controller.dart';
import 'player_surface.dart';

/// Full-screen 360° player: drag / pinch, gyroscope, VR Cardboard,
/// LIVE badge with viewer count.
class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key, required this.videoId});
  final String videoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final video = ref.watch(videoByIdProvider(videoId));
    final loading = !ref.watch(publishedVideosProvider).hasValue;
    if (video == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: Center(
          child: loading
              ? const CircularProgressIndicator(color: AppColors.primary)
              : Text(context.l10n.videoUnavailable, style: const TextStyle(color: Colors.white70)),
        ),
      );
    }
    return _Player(key: ValueKey(video.id), video: video);
  }
}

class _Player extends ConsumerStatefulWidget {
  const _Player({super.key, required this.video});
  final Video video;

  @override
  ConsumerState<_Player> createState() => _PlayerState();
}

class _PlayerState extends ConsumerState<_Player> {
  late final PlayerViewController _c = PlayerViewController(isLive: widget.video.isLiveNow);
  StreamSubscription<Object?>? _motion;
  Timer? _hideTimer, _presenceTimer, _hintTimer;
  bool _controlsVisible = true;
  bool _hintVisible = true;
  bool _chatVisible = true;
  late final String? _uid = ref.read(currentUidProvider);
  // Captured up front: `ref` must not be used in dispose().
  late final PresenceRepository _presence = ref.read(presenceRepositoryProvider);

  Video get _v => widget.video;

  @override
  void initState() {
    super.initState();
    _presence; // resolve while mounted
    ref.read(engagementRepositoryProvider).recordView(_v.id).catchError((_) {});
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _c.addListener(_onController);
    _scheduleHide();
    _hintTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _hintVisible = false);
    });
    if (_v.isLiveNow && _uid != null) {
      _heartbeat();
      _presenceTimer = Timer.periodic(const Duration(seconds: 30), (_) => _heartbeat());
    }
  }

  void _heartbeat() {
    _presence.heartbeat(videoId: _v.id, uid: _uid!).catchError((_) {});
  }

  void _onController() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _motion?.cancel();
    _hideTimer?.cancel();
    _presenceTimer?.cancel();
    _hintTimer?.cancel();
    if (_v.isLiveNow && _uid != null) {
      _presence.leave(videoId: _v.id, uid: _uid).catchError((_) {});
    }
    _c.removeListener(_onController);
    _c.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _c.status == PlayerStatus.ready) setState(() => _controlsVisible = false);
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHide();
  }

  void _toggleGyro() {
    _scheduleHide();
    if (_c.gyroEnabled) {
      _motion?.cancel();
      _motion = null;
      _c.setGyro(false);
      context.showSnack(context.l10n.gyroOff);
      return;
    }
    _c.setGyro(true);
    _motion = ref.read(motionTrackerProvider).samples().listen(
      (s) => _c.applyMotion(yawDelta: s.yawDelta, pitchDeg: s.pitchDeg),
      onError: (Object _) {
        _motion?.cancel();
        _motion = null;
        _c.setGyro(false);
        if (mounted) context.showSnack(context.l10n.gyroUnavailable, error: true);
      },
    );
    context.showSnack(context.l10n.gyroOn);
  }

  void _toggleVr() {
    _scheduleHide();
    if (!_v.source.supportsVr) {
      context.showSnack(context.l10n.vrUnsupportedYoutube);
      return;
    }
    final on = !_c.vrEnabled;
    _c.setVr(on);
    SystemChrome.setPreferredOrientations(
      on ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight] : DeviceOrientation.values,
    );
    if (on && !_c.gyroEnabled) _toggleGyro();
    if (on) context.showSnack(context.l10n.vrHint);
  }

  void _showQuality() {
    final l = context.l10n;
    if (_v.source is YouTubeSource || _c.qualities.isEmpty) {
      context.showSnack(l.qualityYoutube);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (sheet) => ListenableBuilder(
        listenable: _c,
        builder: (_, _) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(l.quality, style: Theme.of(context).textTheme.titleMedium),
              ),
              RadioGroup<int>(
                groupValue: _c.autoQuality ? -1 : _c.requestedQuality,
                onChanged: (v) {
                  _c.selectQuality(v ?? -1);
                  Navigator.pop(sheet);
                },
                child: Column(children: [
                  RadioListTile<int>(
                    key: const Key('quality_auto'),
                    value: -1,
                    title: Text(_c.currentLevel == null ? l.qualityAuto : '${l.qualityAuto} · ${_c.currentLevel!.label}'),
                    subtitle: Text(l.qualityAutoHint),
                  ),
                  for (final q in _c.qualities.reversed)
                    RadioListTile<int>(
                      key: Key('quality_${q.index}'),
                      value: q.index,
                      enabled: q.playable,
                      title: Text(q.label),
                      subtitle: Text(q.playable ? q.mbps : l.qualityTooHigh),
                    ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final viewers = _v.isLiveNow ? ref.watch(viewerCountProvider(_v.id)).value : null;
    final surface = ref.watch(playerSurfaceBuilderProvider)(_v, _c);
    final canPause = _v.source is! PanoramaImageSource;
    final people = ref.watch(peopleOfVideoProvider(_v.id));

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          surface,

          // Poster while loading.
          if (_c.status == PlayerStatus.loading)
            Stack(fit: StackFit.expand, children: [
              Opacity(opacity: 0.35, child: VideoThumb(url: _v.effectiveThumbnail)),
              const Center(child: CircularProgressIndicator(color: AppColors.primary)),
            ]),

          // Gesture layer: drag to look, pinch to zoom, tap for controls.
          LayoutBuilder(
            builder: (context, box) => GestureDetector(
              key: const Key('player_gestures'),
              behavior: HitTestBehavior.translucent,
              onTap: _toggleControls,
              onScaleStart: (_) => _c.pinchStart(),
              onScaleUpdate: (d) {
                // Zoom only on a clear two-finger pinch; anything else turns the view.
                if (d.pointerCount > 1 && (d.scale - 1).abs() > 0.04) {
                  _c.pinch(d.scale);
                } else {
                  _c.drag(d.focalPointDelta, box.biggest);
                }
              },
            ),
          ),

          // Cardboard centre divider.
          if (_c.vrEnabled)
            const IgnorePointer(
              child: Center(child: SizedBox(width: 2, height: double.infinity, child: ColoredBox(color: Colors.white24))),
            ),

          if (_c.status == PlayerStatus.error)
            Center(
              child: Container(
                margin: const EdgeInsets.all(32),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: const Color(0xCC000000), borderRadius: BorderRadius.circular(16)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.live, size: 40),
                  const SizedBox(height: 12),
                  Text(l.playerError, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                ]),
              ),
            ),

          if (_c.buffering && _c.status == PlayerStatus.ready)
            IgnorePointer(
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircularProgressIndicator(color: Colors.white70),
                  if (_c.reconnecting) ...[
                    const SizedBox(height: 12),
                    Text(l.reconnecting, key: const Key('reconnecting'), style: const TextStyle(color: Colors.white)),
                  ],
                ]),
              ),
            ),

          // First-seconds hint.
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _hintVisible && _c.status == PlayerStatus.ready && !_c.vrEnabled ? 1 : 0,
              duration: const Duration(milliseconds: 400),
              child: Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(24)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.threesixty_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    Flexible(child: Text(l.dragToLook, style: const TextStyle(color: Colors.white))),
                  ]),
                ),
              ),
            ),
          ),

          // Likes / comments / share + live chat (hidden in VR: it would sit in front of your eyes).
          if (!_c.vrEnabled) ...[
            PositionedDirectional(
              end: 12,
              bottom: 100,
              child: SafeArea(
                child: EngagementBar(
                  video: _v,
                  onComments: () => _v.isLiveNow ? setState(() => _chatVisible = !_chatVisible) : showCommentsSheet(context, _v),
                ),
              ),
            ),
            if (_v.isLiveNow && _chatVisible)
              PositionedDirectional(
                start: 12,
                bottom: 76,
                child: SafeArea(
                  child: SizedBox(
                    width: math.min(MediaQuery.sizeOf(context).width * 0.68, 380),
                    child: LiveChatOverlay(video: _v),
                  ),
                ),
              ),
          ],

          // Controls.
          IgnorePointer(
            ignoring: !_controlsVisible,
            child: AnimatedOpacity(
              opacity: _controlsVisible ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: SafeArea(
                child: Stack(
                  children: [
                    // Top bar.
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(4, 4, 12, 24),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xB3000000), Colors.transparent],
                          ),
                        ),
                        child: Row(children: [
                          IconButton(
                            key: const Key('player_close'),
                            onPressed: _close,
                            icon: const Icon(Icons.close_rounded, color: Colors.white),
                          ),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              Text(_v.localizedTitle(lang),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                              if (people.isNotEmpty)
                                GestureDetector(
                                  key: const Key('player_people'),
                                  onTap: () => context.push(Routes.person(people.first.id)),
                                  child: Text(
                                    l.featuringWith(people.map((p) => p.localizedName(lang)).join(' · ')),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                                  ),
                                ),
                            ]),
                          ),
                          if (_v.isLiveNow) ...[
                            const SizedBox(width: 8),
                            const LiveBadge(large: true),
                            if (viewers != null && viewers > 0) ...[
                              const SizedBox(width: 8),
                              const Icon(Icons.visibility_rounded, size: 16, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(compactCount(viewers),
                                  key: const Key('viewer_count'),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            ],
                          ],
                        ]),
                      ),
                    ),
                    // Centre play/pause.
                    if (canPause && _c.status == PlayerStatus.ready && !_c.vrEnabled)
                      Center(
                        child: IconButton.filled(
                          style: IconButton.styleFrom(backgroundColor: const Color(0x80000000), iconSize: 40),
                          onPressed: () {
                            _c.setPlaying(!_c.playing);
                            _scheduleHide();
                          },
                          icon: Icon(_c.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // Bottom-end tools (quality, recenter, gyro, VR): always visible so VR is
          // one tap away. In VR mode they follow the tap-to-show controls.
          IgnorePointer(
            ignoring: _c.vrEnabled && !_controlsVisible,
            child: AnimatedOpacity(
              opacity: !_c.vrEnabled || _controlsVisible ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: SafeArea(
                child: Stack(
                  children: [
                    PositionedDirectional(
                      end: 12,
                      bottom: 12,
                      child: Row(children: [
                        if (_v.source is! PanoramaImageSource) ...[
                          _QualityButton(
                            controller: _c,
                            youtube: _v.source is YouTubeSource,
                            onTap: () {
                              _scheduleHide();
                              _showQuality();
                            },
                          ),
                          const SizedBox(width: 10),
                        ],
                        _Tool(
                          key: const Key('btn_recenter'),
                          icon: Icons.center_focus_strong_rounded,
                          tooltip: l.recenter,
                          onTap: () {
                            _c.recenter();
                            _scheduleHide();
                          },
                        ),
                        const SizedBox(width: 10),
                        _Tool(
                          key: const Key('btn_gyro'),
                          icon: Icons.screen_rotation_alt_rounded,
                          tooltip: _c.gyroEnabled ? l.gyroOn : l.gyroOff,
                          active: _c.gyroEnabled,
                          onTap: _toggleGyro,
                        ),
                        const SizedBox(width: 10),
                        _Tool(
                          key: const Key('btn_vr'),
                          icon: Icons.vrpano_rounded,
                          tooltip: l.vrMode,
                          active: _c.vrEnabled,
                          dimmed: !_v.source.supportsVr,
                          onTap: _toggleVr,
                        ),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Auto · 4K" style pill that opens the quality sheet.
class _QualityButton extends StatelessWidget {
  const _QualityButton({required this.controller, required this.youtube, required this.onTap});
  final PlayerViewController controller;
  final bool youtube;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final level = controller.currentLevel?.label;
    final text = controller.autoQuality ? (level == null ? l.qualityAuto : '${l.qualityAuto} · $level') : (level ?? l.quality);
    return Material(
      color: const Color(0x99000000),
      shape: const StadiumBorder(),
      child: InkWell(
        key: const Key('btn_quality'),
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.high_quality_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 6),
            Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({super.key, required this.icon, required this.tooltip, required this.onTap, this.active = false, this.dimmed = false});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;
  final bool dimmed;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: active ? AppColors.primary : const Color(0x99000000),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(icon, color: active ? Colors.black : (dimmed ? Colors.white38 : Colors.white), size: 24),
            ),
          ),
        ),
      );
}
