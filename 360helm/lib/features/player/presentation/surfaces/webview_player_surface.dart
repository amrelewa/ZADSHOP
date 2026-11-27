import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../../catalog/domain/video.dart';
import '../../../catalog/domain/video_source.dart';
import '../../domain/player_view_controller.dart';

/// Mobile player: assets/player/player.html in a WebView.
/// - YouTube → official IFrame player, steered with setSphericalProperties.
/// - HLS / MP4 / Mux → our WebGL renderer (supports VR split-screen).
class WebViewPlayerSurface extends StatefulWidget {
  const WebViewPlayerSurface({super.key, required this.video, required this.controller});

  final Video video;
  final PlayerViewController controller;

  /// The page origin. YouTube requires a real https origin for embeds.
  static const baseUrl = 'https://360helm.com/';

  @override
  State<WebViewPlayerSurface> createState() => _WebViewPlayerSurfaceState();
}

class _WebViewPlayerSurfaceState extends State<WebViewPlayerSurface> {
  late final WebViewController _web;
  bool _started = false;
  bool _pushScheduled = false;
  String _lastView = '';
  bool? _lastVr;
  bool? _lastPlaying;
  int _lastQuality = -1;

  PlayerViewController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    var params = const PlatformWebViewControllerCreationParams();
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    }
    _web = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel('HelmBridge', onMessageReceived: (m) => _onMessage(m.message))
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (r) {
          // Keep the player page; block navigations away from it (e.g. YouTube logo).
          final ok = !r.isMainFrame || r.url.startsWith(WebViewPlayerSurface.baseUrl) || r.url == 'about:blank';
          return ok ? NavigationDecision.navigate : NavigationDecision.prevent;
        },
      ));
    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      AndroidWebViewController.enableDebugging(kDebugMode);
      platform.setMediaPlaybackRequiresUserGesture(false);
    }
    _c.addListener(_schedulePush);
    _load();
  }

  Future<void> _load() async {
    final html = await rootBundle.loadString('assets/player/player.html');
    final hls = await rootBundle.loadString('assets/player/hls.min.js');
    await _web.loadHtmlString(html.replaceFirst('/*HLS_JS*/', hls), baseUrl: WebViewPlayerSurface.baseUrl);
  }

  void _start() {
    if (_started) return;
    _started = true;
    final v = widget.video;
    final call = switch (v.source) {
      YouTubeSource s => 'helm.loadYouTube(${jsonEncode(s.videoId)})',
      StreamSource s => 'helm.loadStream(${jsonEncode(s.url)}, ${jsonEncode(v.stereo.name)}, ${v.isLiveNow})',
      MuxSource s => 'helm.loadStream(${jsonEncode(s.url)}, ${jsonEncode(v.stereo.name)}, ${v.isLiveNow})',
      PanoramaImageSource s => 'helm.loadImage(${jsonEncode(s.url)}, ${jsonEncode(v.stereo.name)})',
    };
    _web.runJavaScript(call);
    _schedulePush();
  }

  void _onMessage(String raw) {
    final Map<String, dynamic> m;
    try {
      m = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    switch (m['type']) {
      case 'loaded':
        _start();
      case 'ready':
        _c.reportStatus(PlayerStatus.ready, playing: true, buffering: false);
      case 'state':
        final s = m['state'];
        _c.reportStatus(
          _c.status == PlayerStatus.error ? PlayerStatus.error : PlayerStatus.ready,
          error: _c.error,
          playing: s == 'playing' || s == 'buffering' || s == 'reconnecting',
          buffering: s == 'buffering' || s == 'loading' || s == 'reconnecting',
          reconnecting: s == 'reconnecting',
        );
        _lastPlaying = _c.playing;
      case 'levels':
        final levels = [
          for (final l in (m['levels'] as List).cast<Map<String, dynamic>>())
            QualityLevel(
              index: (l['index'] as num).toInt(),
              width: (l['width'] as num?)?.toInt() ?? 0,
              height: (l['height'] as num?)?.toInt() ?? 0,
              bitrate: (l['bitrate'] as num?)?.toInt() ?? 0,
              playable: l['playable'] != false,
            ),
        ];
        _c.reportQualities(levels, current: (m['current'] as num?)?.toInt() ?? -1, auto: m['auto'] == true);
      case 'error':
        debugPrint('player error: ${m['message']}');
        _c.reportStatus(PlayerStatus.error, error: '${m['message']}');
    }
  }

  /// Coalesce view updates to at most one JS call per frame.
  void _schedulePush() {
    if (_pushScheduled || !_started) return;
    _pushScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _pushScheduled = false;
      if (!mounted) return;
      final js = StringBuffer();
      final view = '${_c.yaw.toStringAsFixed(2)},${_c.pitch.toStringAsFixed(2)},${_c.fov.toStringAsFixed(1)}';
      if (view != _lastView) {
        js.write('helm.setView($view);');
        _lastView = view;
      }
      if (_c.vrEnabled != _lastVr) {
        js.write('helm.setVr(${_c.vrEnabled});');
        _lastVr = _c.vrEnabled;
      }
      if (_c.requestedQuality != _lastQuality) {
        js.write('helm.setQuality(${_c.requestedQuality});');
        _lastQuality = _c.requestedQuality;
      }
      if (_lastPlaying != null && _c.playing != _lastPlaying) {
        js.write(_c.playing ? 'helm.play();' : 'helm.pause();');
        _lastPlaying = _c.playing;
      }
      if (js.isNotEmpty) _web.runJavaScript(js.toString());
    });
    SchedulerBinding.instance.scheduleFrame();
  }

  @override
  void dispose() {
    _c.removeListener(_schedulePush);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _web);
}
