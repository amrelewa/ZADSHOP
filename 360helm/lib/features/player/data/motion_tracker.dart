import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

class MotionSample {
  const MotionSample({required this.yawDelta, required this.pitchDeg});

  /// Degrees turned since the previous sample (+ = right).
  final double yawDelta;

  /// Absolute pitch from gravity (+ = looking up), degrees.
  final double pitchDeg;
}

abstract interface class MotionTracker {
  /// Emits samples while listened to; errors if sensors are unavailable.
  Stream<MotionSample> samples();
}

/// Gyroscope + accelerometer fusion that works in any phone orientation:
/// - pitch comes from the (low-pass filtered) gravity vector → no drift;
/// - yaw integrates the rotation rate *around gravity*, so it doesn't matter
///   whether the phone is held in portrait, landscape or inside a headset.
class SensorsMotionTracker implements MotionTracker {
  @override
  Stream<MotionSample> samples() {
    late StreamController<MotionSample> out;
    StreamSubscription<AccelerometerEvent>? accSub;
    StreamSubscription<GyroscopeEvent>? gyroSub;
    Timer? watchdog;
    var gx = 0.0, gy = 0.0, gz = 9.81;
    var hasGravity = false;
    DateTime? lastGyro;

    out = StreamController<MotionSample>(
      onListen: () {
        watchdog = Timer(const Duration(seconds: 2), () {
          if (!hasGravity && !out.isClosed) out.addError(StateError('motion sensors unavailable'));
        });
        accSub = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen((e) {
          const a = 0.85; // low-pass: keep gravity, drop hand shake
          if (!hasGravity) {
            gx = e.x;
            gy = e.y;
            gz = e.z;
            hasGravity = true;
          } else {
            gx = a * gx + (1 - a) * e.x;
            gy = a * gy + (1 - a) * e.y;
            gz = a * gz + (1 - a) * e.z;
          }
        }, onError: out.addError);
        gyroSub = gyroscopeEventStream(samplingPeriod: SensorInterval.gameInterval).listen((e) {
          final now = e.timestamp;
          final prev = lastGyro;
          lastGyro = now;
          if (prev == null || !hasGravity) return;
          final dt = now.difference(prev).inMicroseconds / 1e6;
          if (dt <= 0 || dt > 0.25) return;
          final g = math.sqrt(gx * gx + gy * gy + gz * gz);
          if (g < 1e-3) return;
          // Angular rate around "up" (+ = turning left) → yaw + = right.
          final upRate = (gx * e.x + gy * e.y + gz * e.z) / g;
          final yawDelta = -upRate * dt * 180 / math.pi;
          // Screen normal (device z) vs gravity → looking up when the back of the phone points up.
          final pitch = math.asin((-gz / g).clamp(-1.0, 1.0)) * 180 / math.pi;
          out.add(MotionSample(yawDelta: yawDelta, pitchDeg: pitch));
        }, onError: out.addError);
      },
      onCancel: () async {
        watchdog?.cancel();
        await accSub?.cancel();
        await gyroSub?.cancel();
      },
    );
    return out.stream;
  }
}
