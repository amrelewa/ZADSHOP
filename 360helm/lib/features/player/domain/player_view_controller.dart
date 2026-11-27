import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

enum PlayerStatus { loading, ready, error }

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

  void reportStatus(PlayerStatus s, {String? error, bool? playing, bool? buffering}) {
    status = s;
    this.error = error;
    if (playing != null) this.playing = playing;
    if (buffering != null) this.buffering = buffering;
    notifyListeners();
  }
}
