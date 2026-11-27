import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/features/player/domain/player_view_controller.dart';

void main() {
  const viewport = Size(400, 800);

  test('dragging left looks right; dragging down looks up', () {
    final c = PlayerViewController();
    c.drag(const Offset(-100, 0), viewport);
    expect(c.yaw, greaterThan(0));
    c.drag(const Offset(0, 100), viewport);
    expect(c.pitch, greaterThan(0));
  });

  test('yaw wraps, pitch clamps', () {
    final c = PlayerViewController();
    for (var i = 0; i < 50; i++) {
      c.drag(const Offset(-200, 400), viewport);
    }
    expect(c.yaw, inInclusiveRange(-180, 180));
    expect(c.pitch, 89);
  });

  test('pinch zoom stays within limits', () {
    final c = PlayerViewController()..pinchStart();
    c.pinch(10);
    expect(c.fov, PlayerViewController.minFov);
    c.pinch(0.1);
    expect(c.fov, PlayerViewController.maxFov);
  });

  test('gyro: first sample keeps the current view, then follows the phone', () {
    final c = PlayerViewController();
    c.drag(const Offset(0, 50), viewport); // looking a bit up
    final before = c.pitch;
    c.setGyro(true);
    c.applyMotion(yawDelta: 0, pitchDeg: -20); // phone held tilted down
    expect(c.pitch, closeTo(before, 1e-9)); // no jump
    c.applyMotion(yawDelta: 10, pitchDeg: -10); // tilt phone up 10°, turn right 10°
    expect(c.pitch, closeTo(before + 10, 1e-9));
    expect(c.yaw, closeTo(10, 1e-9));
  });

  test('motion is ignored when gyro is off; recenter resets', () {
    final c = PlayerViewController();
    c.applyMotion(yawDelta: 30, pitchDeg: 10);
    expect(c.yaw, 0);
    c.drag(const Offset(-300, 300), viewport);
    c.recenter();
    expect([c.yaw, c.pitch, c.fov], [0, 0, PlayerViewController.defaultFov]);
  });
}
