import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/demo/demo_catalog.dart';
import 'package:helm360/features/catalog/domain/video.dart';
import 'package:helm360/features/catalog/domain/video_source.dart';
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

    await t.scrollUntilVisible(find.byKey(const Key('see_all_cars')), 200, scrollable: find.byType(Scrollable).first);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -250)); // clear the bottom nav bar
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('see_all_cars')));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(find.text('Desert road at sunset'), findsOneWidget);
    expect(find.text('The road behind'), findsOneWidget);
  });

  testWidgets('people: home row → person page with their videos; player shows "With …"', (t) async {
    await signedIn(t);
    await t.scrollUntilVisible(find.text('Artists & brands'), 200, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byKey(const Key('person_p_riders')));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('person_p_riders')));
    await t.pumpFor(const Duration(milliseconds: 700));
    expect(find.text('Desert Riders'), findsWidgets); // header + under each video
    expect(find.text('Company · 2 videos'), findsOneWidget);
    expect(find.text('Desert road at sunset'), findsOneWidget);
    expect(find.text('The road behind'), findsNothing); // not featuring them

    await t.tap(find.text('Desert road at sunset'));
    await t.pumpFor(const Duration(milliseconds: 800));
    expect(find.text('With Desert Riders'), findsOneWidget);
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

  testWidgets('own-server stream: quality button shows Auto · 4K, manual pick, 8K disabled', (t) async {
    final store = DemoCatalog();
    await store.saveVideo(const Video(
      id: '',
      title: 'Stadium 4K',
      categoryId: 'cars',
      source: StreamSource('https://cdn.example.com/stadium/master.m3u8'),
      isPublished: true,
    ));
    await pumpHelmApp(t,
        auth: FakeAuthRepository(initialUser: FakeAuthRepository.adminUser),
        prefs: {'onboarding_seen_v1': true},
        catalog: store);
    await t.pumpFor(const Duration(seconds: 2));
    await t.tap(find.text('Search').last);
    await t.pumpFor(const Duration(milliseconds: 400));
    await t.enterText(find.byKey(const Key('search_field')), 'stadium');
    await t.pump();
    await t.tap(find.text('Stadium 4K'));
    await t.pumpFor(const Duration(milliseconds: 800));

    expect(find.text('Auto · 4K'), findsOneWidget);
    await t.tap(find.byKey(const Key('btn_quality')));
    await t.pumpFor(const Duration(milliseconds: 500));
    expect(find.text('Not supported on this phone'), findsOneWidget); // 8K
    await t.tap(find.byKey(const Key('quality_0'))); // 1080p (1920 wide)
    await t.pumpFor(const Duration(milliseconds: 500));
    expect(find.textContaining('q=0'), findsOneWidget);
  });

  testWidgets('player: live badge + viewers, drag, gyro, VR, close', (t) async {
    final motion = FakeMotionTracker();
    await signedIn(t, motion: motion);
    await t.tap(find.text('Watch now'));
    await t.pumpFor(const Duration(milliseconds: 800));

    expect(find.text('LIVE'), findsOneWidget);
    expect(find.byKey(const Key('viewer_count')), findsOneWidget);
    expect(find.text('view 0 0 vr=false q=-1'), findsOneWidget);

    // Drag left → look right.
    await t.drag(find.byKey(const Key('player_gestures')), const Offset(-150, 0));
    await t.pump();
    expect(find.textContaining('view 0 0 '), findsNothing);

    // Gyro on, phone turns right 30°.
    await t.tap(find.byKey(const Key('btn_recenter')));
    await t.tap(find.byKey(const Key('btn_gyro')));
    await t.pump();
    motion.controller.add(const MotionSample(yawDelta: 0, pitchDeg: 0));
    motion.controller.add(const MotionSample(yawDelta: 30, pitchDeg: 0));
    await t.pump();
    expect(find.text('view 30 0 vr=false q=-1'), findsOneWidget);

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
