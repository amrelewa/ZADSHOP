// Renders real screenshots of the Phase 1 screens (EN + AR) with real fonts.
// Run:  flutter test screenshots/screenshots_test.dart --update-goldens
// Output: screenshots/out/*.png  (not part of the normal `flutter test` run)
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/fake_auth_repository.dart';
import '../test/helpers/pump_app.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    final f = File(p);
    if (f.existsSync()) loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter';
    final mf = '$flutterRoot/bin/cache/artifacts/material_fonts';
    await _loadFont('Roboto', ['Light', 'Regular', 'Medium', 'Bold', 'Black'].map((w) => '$mf/Roboto-$w.ttf').toList());
    await _loadFont('MaterialIcons', ['$mf/MaterialIcons-Regular.otf']);
    await _loadFont('NotoSansArabic', ['assets/fonts/NotoSansArabic-Regular.ttf', 'assets/fonts/NotoSansArabic-Bold.ttf']);
  });

  Future<void> shot(WidgetTester t, String name) async {
    // Make sure logo images are decoded before capturing.
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await t.pump(const Duration(milliseconds: 50));
    await expectLater(find.byType(MaterialApp).first, matchesGoldenFile('out/$name.png'));
  }

  testWidgets('screenshots EN', (t) async {
    final auth = FakeAuthRepository();
    await pumpHelmApp(t, auth: auth);
    await t.pumpFor(const Duration(milliseconds: 1550));
    await shot(t, '01_splash');
    await t.pumpFor(const Duration(seconds: 1));
    await shot(t, '02_onboarding_1');
    await t.tap(find.text('Next'));
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.tap(find.text('Next'));
    await t.pumpFor(const Duration(milliseconds: 600));
    await shot(t, '03_onboarding_3');
    await t.tap(find.text('Get started'));
    await t.pumpFor(const Duration(milliseconds: 800));
    await shot(t, '04_login');
    await t.tap(find.text('Create account'));
    await t.pumpFor(const Duration(milliseconds: 600));
    await shot(t, '05_signup');
    await t.pageBack();
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.tap(find.text('Continue with phone'));
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.enterText(find.byKey(const Key('phone_input')), '+971 50 123 4567');
    await t.tap(find.text('Send code'));
    await t.pumpFor(const Duration(milliseconds: 600));
    await shot(t, '06_otp');
    await t.enterText(find.byKey(const Key('otp_input')), '123456');
    await t.pumpFor(const Duration(seconds: 1));
    await shot(t, '07_home');
  });

  testWidgets('screenshots phases 2-5', (t) async {
    final auth = FakeAuthRepository(initialUser: FakeAuthRepository.adminUser, admin: true);
    await pumpHelmApp(t, auth: auth, prefs: {'onboarding_seen_v1': true}, realPlayer: true);
    await t.pumpFor(const Duration(seconds: 2));
    await shot(t, '10_home_live');
    await t.drag(find.byType(Scrollable).first, const Offset(0, -520));
    await t.pumpFor(const Duration(milliseconds: 400));
    await shot(t, '11_home_rows');
    await t.tap(find.text('See all').first);
    await t.pumpFor(const Duration(milliseconds: 700));
    await shot(t, '12_category');
    await t.pageBack();
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.tap(find.text('Search').last);
    await t.pumpFor(const Duration(milliseconds: 500));
    await t.enterText(find.byKey(const Key('search_field')), 'desert');
    await t.pumpFor(const Duration(milliseconds: 300));
    await shot(t, '13_search');
    await t.tap(find.text('Home').last);
    await t.pumpFor(const Duration(milliseconds: 500));
    await t.drag(find.byType(Scrollable).first, const Offset(0, 800));
    await t.pumpFor(const Duration(milliseconds: 400));
    await t.tap(find.text('Watch now'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
    await t.pumpFor(const Duration(milliseconds: 600));
    await shot(t, '14_player');
    await t.tap(find.byKey(const Key('btn_vr')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pumpFor(const Duration(milliseconds: 300));
    await shot(t, '15_player_vr');
    await t.tap(find.byKey(const Key('player_close')), warnIfMissed: false);
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('player_gestures')));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('player_close')));
    await t.pumpFor(const Duration(milliseconds: 800));
    await t.tap(find.byTooltip('Admin panel'));
    await t.pumpFor(const Duration(milliseconds: 700));
    await shot(t, '16_admin_content');
    await t.tap(find.text('Live').last);
    await t.pumpFor(const Duration(milliseconds: 700));
    await shot(t, '17_admin_live');
    await t.tap(find.text('Categories'));
    await t.pumpFor(const Duration(milliseconds: 700));
    await shot(t, '18_admin_categories');
    await t.tap(find.text('Content'));
    await t.pumpFor(const Duration(milliseconds: 700));
    await t.tap(find.byKey(const Key('add_video')));
    await t.pumpFor(const Duration(milliseconds: 700));
    await shot(t, '19_admin_video_form');
  });

  testWidgets('screenshots AR (admin)', (t) async {
    final auth = FakeAuthRepository(initialUser: FakeAuthRepository.adminUser, admin: true);
    await pumpHelmApp(t, auth: auth, prefs: {'onboarding_seen_v1': true, 'app_locale': 'ar'});
    await t.pumpFor(const Duration(seconds: 2));
    await t.tap(find.text('حسابي').last);
    await t.pumpFor(const Duration(milliseconds: 600));
    await shot(t, '08_profile_ar_admin');
    await t.tap(find.text('تسجيل الخروج'));
    await t.pumpFor(const Duration(milliseconds: 400));
    await t.tap(find.text('تسجيل الخروج').last);
    await t.pumpFor(const Duration(seconds: 1));
    await shot(t, '09_login_ar');
  });
}
