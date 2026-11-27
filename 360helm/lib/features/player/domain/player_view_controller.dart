import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

enum PlayerStatus { loading, ready, error }

/// One rendition of an adaptive (HLS) stream.
class QualityLevel {
  const QualityLevel({required this.index, required this.width, required this.height, required this.bitrate, this.playable = true});
  final int index;
  final int width;
  final int height;
  final int bitrate; // bits per second

  /// False when wider than this phone's GPU can draw.
  final bool playable;

  /// 360 videos are named by width: 3840 → 4K, 5760 → 6K…
  String get label {
    if (width >= 7680) return '8K';
    if (width >= 5760) return '6K';
    if (width >= 5120) return '5K';
    if (width >= 3840) return '4K';
    if (width >= 2880) return '3K';
    if (width >= 2048) return '2K';
    if (width >= 1920) return '1080p';
    if (width >= 1280) return '720p';
    return '${height}p';
  }

  String get mbps => '${(bitrate / 1e6).toStringAsFixed(bitrate < 1e7 ? 1 : 0)} Mbps';
}

/// Where the viewer is looking + player mode. Shared by every surface
/// (YouTube, own-server WebGL, Flutter shader) so the controls never care
/// which provider is playing.
class PlayerViewController extends ChangeNotifier {
  PlayerViewController({this.isLive = false});

  final bool isLive;

  static const minFov = 40.0, maxFov = 115.0, defaultFov = 95.0;

  double yaw = 0; // degrees, + = right
  double pitch = 0; // degrees, + = up
  double fov = defaultFov; // vertical degrees
  bool gyroEnabled = false;
  bool vrEnabled = false;
  bool playing = true;
  bool buffering = false;
  PlayerStatus status = PlayerStatus.loading;
  String? error;

  /// Connection dropped; the player is retrying on its own.
  bool reconnecting = false;

  /// Adaptive-stream renditions (empty for YouTube / native players, which
  /// choose quality automatically).
  List<QualityLevel> qualities = const [];

  /// Rendition playing now (-1 unknown).
  int currentQuality = -1;

  /// true = automatic (adaptive bitrate) — the default.
  bool autoQuality = true;

  /// Viewer picked a quality; the surface applies it.
  int requestedQuality = -1;

  QualityLevel? get currentLevel => qualities.where((q) => q.index == currentQuality).firstOrNull;

  void reportQualities(List<QualityLevel> levels, {required int current, required bool auto}) {
    qualities = levels;
    currentQuality = current;
    autoQuality = auto;
    notifyListeners();
  }

  /// -1 = Auto.
  void selectQuality(int index) {
    requestedQuality = index;
    autoQuality = index < 0;
    notifyListeners();
  }

  double? _sensorPitch;
  double _pitchOffset = 0;
  bool _calibrate = false;
  double _pinchStartFov = defaultFov;

  static double _wrap(double d) => ((d + 180) % 360 + 360) % 360 - 180;
  static double _clampPitch(double p) => p.clamp(-89.0, 89.0);

  /// Finger drag: content follows the finger.
  void drag(Offset delta, Size viewport) {
    if (viewport.height <= 0) return;
    final degPerPx = fov / viewport.height * (vrEnabled ? 2 : 1);
    yaw = _wrap(yaw - delta.dx * degPerPx);
    if (gyroEnabled && _sensorPitch != null) {
      _pitchOffset += delta.dy * degPerPx;
      pitch = _clampPitch(_sensorPitch! + _pitchOffset);
    } else {
      pitch = _clampPitch(pitch + delta.dy * degPerPx);
    }
    notifyListeners();
  }

  void pinchStart() => _pinchStartFov = fov;

  void pinch(double scale) {
    if (vrEnabled) return;
    fov = (_pinchStartFov / scale).clamp(minFov, maxFov);
    notifyListeners();
  }

  /// One gyroscope/accelerometer sample (see MotionTracker).
  void applyMotion({required double yawDelta, required double pitchDeg}) {
    if (!gyroEnabled) return;
    if (_calibrate) {
      _pitchOffset = pitch - pitchDeg;
      _calibrate = false;
    }
    _sensorPitch = pitchDeg;
    yaw = _wrap(yaw + yawDelta);
    pitch = _clampPitch(pitchDeg + _pitchOffset);
    notifyListeners();
  }

  void setGyro(bool on) {
    gyroEnabled = on;
    _calibrate = on;
    if (!on) _sensorPitch = null;
    notifyListeners();
  }

  void setVr(bool on) {
    vrEnabled = on;
    notifyListeners();
  }

  void recenter() {
    yaw = 0;
    pitch = 0;
    fov = defaultFov;
    if (gyroEnabled) _calibrate = true;
    notifyListeners();
  }

  void setPlaying(bool value) {
    if (playing == value) return;
    playing = value;
    notifyListeners();
  }

  void reportStatus(PlayerStatus s, {String? error, bool? playing, bool? buffering, bool reconnecting = false}) {
    status = s;
    this.error = error;
    this.reconnecting = reconnecting;
    if (playing != null) this.playing = playing;
    if (buffering != null) this.buffering = buffering;
    notifyListeners();
  }
}
