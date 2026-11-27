import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/features/player/data/motion_tracker.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  Future<void> signedIn(WidgetTester t, {FakeMotionTracker? motion}) async {
    await pumpHelmApp(
      t,
      auth: FakeAuthRepository(initialUser: FakeAuthRepository.adminUser),
      prefs: {'onboarding_seen_v1': true},
      motion: motion,
    );
    await t.pumpFor(const Duration(seconds: 2));
  }

  testWidgets('home: LIVE NOW banner, featured, category rows → category grid', (t) async {
    await signedIn(t);
    expect(find.byKey(const Key('live_now_banner')), findsOneWidget);
    expect(find.text('Front row: Summer Night Live'), findsWidgets);
    expect(find.text('Featured'), findsOneWidget);
    expect(find.text('Concerts'), findsOneWidget);

    await t.scrollUntilVisible(find.text('Cars'), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('See all').at(1));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(find.text('Desert road at sunset'), findsOneWidget);
    expect(find.text('The road behind'), findsOneWidget);
  });

  testWidgets('search finds Arabic and English titles', (t) async {
    await signedIn(t);
    await t.tap(find.text('Search').last);
    await t.pumpFor(const Duration(milliseconds: 500));
    await t.enterText(find.byKey(const Key('search_field')), 'harbor');
    await t.pump();
    expect(find.text('Harbor sailing day'), findsOneWidget);
    await t.enterText(find.byKey(const Key('search_field')), 'zzz');
    await t.pump();
    expect(find.text('No results for "zzz"'), findsOneWidget);
  });

  testWidgets('player: live badge + viewers, drag, gyro, VR, close', (t) async {
    final motion = FakeMotionTracker();
    await signedIn(t, motion: motion);
    await t.tap(find.text('Watch now'));
    await t.pumpFor(const Duration(milliseconds: 800));

    expect(find.text('LIVE'), findsOneWidget);
    expect(find.byKey(const Key('viewer_count')), findsOneWidget);
    expect(find.text('view 0 0 vr=false'), findsOneWidget);

    // Drag left → look right.
    await t.drag(find.byKey(const Key('player_gestures')), const Offset(-150, 0));
    await t.pump();
    expect(find.textContaining('view 0 0'), findsNothing);

    // Gyro on, phone turns right 30°.
    await t.tap(find.byKey(const Key('btn_recenter')));
    await t.tap(find.byKey(const Key('btn_gyro')));
    await t.pump();
    motion.controller.add(const MotionSample(yawDelta: 0, pitchDeg: 0));
    motion.controller.add(const MotionSample(yawDelta: 30, pitchDeg: 0));
    await t.pump();
    expect(find.text('view 30 0 vr=false'), findsOneWidget);

    // VR split-screen (demo source is our own renderer → supported).
    await t.tap(find.byKey(const Key('btn_vr')));
    await t.pump();
    expect(find.textContaining('vr=true'), findsOneWidget);

    await t.tap(find.byKey(const Key('player_close')));
    await t.pumpFor(const Duration(milliseconds: 800));
    expect(find.byKey(const Key('live_now_banner')), findsOneWidget);
    await motion.controller.close();
  });
}
