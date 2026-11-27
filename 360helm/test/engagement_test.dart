import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/demo/demo_catalog.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  Future<DemoCatalog> home(WidgetTester t, {DemoCatalog? store}) async {
    final s = store ?? DemoCatalog();
    await pumpHelmApp(
      t,
      auth: FakeAuthRepository(initialUser: FakeAuthRepository.adminUser, admin: true),
      prefs: {'onboarding_seen_v1': true},
      catalog: s,
    );
    await t.pumpFor(const Duration(seconds: 2));
    return s;
  }

  Future<void> openVideo(WidgetTester t, String title) async {
    await t.tap(find.text('Search').last);
    await t.pumpFor(const Duration(milliseconds: 400));
    await t.enterText(find.byKey(const Key('search_field')), title);
    await t.pump();
    await t.tap(find.text(title).first);
    await t.pumpFor(const Duration(milliseconds: 800));
  }

  testWidgets('live: chat overlay, send a comment, like with hearts', (t) async {
    final store = await home(t);
    await t.tap(find.text('Watch now'));
    await t.pumpFor(const Duration(milliseconds: 800));

    expect(find.byKey(const Key('live_chat')), findsOneWidget);
    expect(find.textContaining('Turn around and look at the crowd!'), findsOneWidget);

    await t.enterText(find.byKey(const Key('comment_input')), 'Hello from the test 👋');
    await t.tap(find.byKey(const Key('comment_send')));
    await t.pumpFor(const Duration(milliseconds: 400));
    expect(find.textContaining('Hello from the test 👋'), findsOneWidget);
    expect((await store.watchComments('live1').first).last.uid, 'admin');

    final likesBefore = (await store.watchStats('live1').first).likes;
    await t.tap(find.byKey(const Key('btn_like')));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect((await store.watchStats('live1').first).likes, likesBefore + 1);
    expect(find.byIcon(Icons.favorite_rounded), findsWidgets); // filled heart + floating hearts
    await t.pumpFor(const Duration(seconds: 3)); // let hearts finish
    expect((await store.watchStats('live1').first).views, greaterThan(0));
  });

  testWidgets('recorded video: comments sheet, add and delete own comment', (t) async {
    final store = await home(t);
    await openVideo(t, 'Harbor sailing day');
    await t.tap(find.byKey(const Key('btn_comments')));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(find.text('No comments yet. Be the first!'), findsOneWidget);

    await t.enterText(find.byKey(const Key('comment_input')), 'Beautiful 🌊');
    await t.tap(find.byKey(const Key('comment_send')));
    await t.pumpFor(const Duration(milliseconds: 400));
    expect(find.textContaining('Beautiful 🌊'), findsOneWidget);

    await t.longPress(find.textContaining('Beautiful 🌊'));
    await t.pumpFor(const Duration(milliseconds: 400));
    await t.tap(find.text('Delete').last);
    await t.pumpFor(const Duration(milliseconds: 400));
    expect(await store.watchComments('t1').first, isEmpty);
  });

  testWidgets('comments turned off by the admin', (t) async {
    final store = DemoCatalog();
    await store.saveVideo(store.byId('t1')!.copyWith(commentsEnabled: false));
    await home(t, store: store);
    await openVideo(t, 'Harbor sailing day');
    await t.tap(find.byKey(const Key('btn_comments')));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(find.text('Comments are turned off'), findsOneWidget);
    expect(find.byKey(const Key('comment_input')), findsNothing);
  });

  testWidgets('home shows the next scheduled live with a countdown', (t) async {
    await home(t);
    expect(find.byKey(const Key('upcoming_banner')), findsOneWidget);
    expect(find.text('Nova Band: New Year Live'), findsWidgets);
    expect(find.textContaining(RegExp(r'Starts in \dh \d+m')), findsOneWidget);
  });

  testWidgets('admin stats tab shows totals and top videos', (t) async {
    await home(t);
    await t.tap(find.byTooltip('Admin panel'));
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.ensureVisible(find.text('Stats'));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.text('Stats'));
    await t.pumpFor(const Duration(seconds: 1));
    expect(find.text('Views'), findsOneWidget);
    expect(find.text('Peak live viewers'), findsOneWidget);
    expect(find.text('25K'), findsOneWidget); // 2140+5320+8710+4410+3030+980 = 24,590
    expect(find.text('Top videos'), findsOneWidget);
    expect(find.text('Inside the crowd (replay)'), findsOneWidget); // most viewed
  });

  // The phone's share sheet, simulated: returns [result] (null = unavailable).
  void mockShareSheet(WidgetTester t, String? result, {void Function(Map<Object?, Object?>)? onShare}) {
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      onShare?.call(call.arguments as Map<Object?, Object?>);
      return result;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
  }

  testWidgets('share: the share sheet opens with the title and link', (t) async {
    Map<Object?, Object?>? shared;
    mockShareSheet(t, 'dev.fluttercommunity.plus/share/success', onShare: (a) => shared = a);
    final store = await home(t);
    await openVideo(t, 'Harbor sailing day');
    final before = (await store.watchStats('t1').first).shares;
    await t.tap(find.byKey(const Key('btn_share')));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(shared?['text'], contains('https://watch.360helm.com/v/t1'));
    expect(shared?['text'], contains('Harbor sailing day'));
    expect((await store.watchStats('t1').first).shares, before + 1);
  });

  testWidgets('share: no share sheet → link is copied and counted', (t) async {
    String? copied;
    mockShareSheet(t, null);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    final store = await home(t);
    await openVideo(t, 'Harbor sailing day');
    final before = (await store.watchStats('t1').first).shares;
    await t.tap(find.byKey(const Key('btn_share')));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(copied, 'https://watch.360helm.com/v/t1');
    expect(find.text('Link copied. Paste it anywhere to share'), findsOneWidget);
    expect((await store.watchStats('t1').first).shares, before + 1);
  });

  testWidgets('share: clipboard blocked too → the link is shown to copy by hand', (t) async {
    mockShareSheet(t, null);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') throw PlatformException(code: 'denied');
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await home(t);
    await openVideo(t, 'Harbor sailing day');
    await t.tap(find.byKey(const Key('btn_share')));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(find.text('Share this video'), findsOneWidget);
    expect(find.text('https://watch.360helm.com/v/t1'), findsOneWidget);
  });

  testWidgets('sign-in screen shows terms & privacy links', (t) async {
    await pumpHelmApp(t, auth: FakeAuthRepository(), prefs: {'onboarding_seen_v1': true});
    await t.pumpFor(const Duration(seconds: 2));
    await t.scrollUntilVisible(find.text('Privacy policy'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Terms of use'), findsOneWidget);
    expect(find.textContaining('By continuing, you agree'), findsOneWidget);
  });
}
