import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/demo/demo_catalog.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  Future<DemoCatalog> openAdmin(WidgetTester t, {bool admin = true}) async {
    final store = DemoCatalog();
    await pumpHelmApp(
      t,
      auth: FakeAuthRepository(initialUser: FakeAuthRepository.adminUser, admin: admin),
      prefs: {'onboarding_seen_v1': true},
      catalog: store,
    );
    await t.pumpFor(const Duration(seconds: 2));
    return store;
  }

  testWidgets('non-admins cannot see or open the admin panel', (t) async {
    await openAdmin(t, admin: false);
    expect(find.byTooltip('Admin panel'), findsNothing);
    await t.tap(find.text('Profile'));
    await t.pumpFor(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('open_admin')), findsNothing);
  });

  testWidgets('admin: create category, add YouTube live, go live, notify, end → replay', (t) async {
    final store = await openAdmin(t);
    await t.tap(find.byTooltip('Admin panel'));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(find.text('Content'), findsOneWidget);

    // Categories tab → new category.
    await t.tap(find.text('Categories'));
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.tap(find.byKey(const Key('add_category')));
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.enterText(find.byKey(const Key('cat_name_en')), 'Football');
    await t.enterText(find.byKey(const Key('cat_name_ar')), 'كرة القدم');
    await t.scrollUntilVisible(find.byKey(const Key('cat_save')), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const Key('cat_save')));
    await t.pumpFor(const Duration(seconds: 5)); // let the "Saved" snackbar go
    expect(find.text('Football'), findsOneWidget);

    // Content tab → new live video from a YouTube link.
    await t.tap(find.text('Content'));
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.tap(find.byKey(const Key('add_video')));
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.tap(find.text('Live').first);
    await t.enterText(find.byKey(const Key('video_title')), 'Derby night');
    await t.tap(find.byKey(const Key('video_category')));
    await t.pumpFor(const Duration(milliseconds: 400));
    await t.tap(find.text('Football').last);
    await t.pumpFor(const Duration(milliseconds: 400));
    // Optional "featuring": create a new artist right from the video form.
    await t.ensureVisible(find.byKey(const Key('add_people')));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('add_people')));
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.tap(find.byKey(const Key('people_new')));
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.tap(find.byKey(const Key('ptype_band')));
    await t.enterText(find.byKey(const Key('person_name')), 'The Derby Band');
    await t.tap(find.byKey(const Key('person_save')));
    await t.pumpFor(const Duration(seconds: 5)); // let the "Saved" snackbar go
    await t.tap(find.byKey(const Key('people_done')));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(find.text('The Derby Band'), findsOneWidget); // chip in the form

    await t.enterText(find.byKey(const Key('video_youtube')), 'not a link');
    final formList = find.descendant(of: find.byType(Form), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.byKey(const Key('video_save')), 300, scrollable: formList);
    await t.ensureVisible(find.byKey(const Key('video_save')));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('video_save')));
    await t.pump();
    expect(find.text('Paste a YouTube link or the 11-character video ID'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('video_youtube')));
    await t.enterText(find.byKey(const Key('video_youtube')), 'https://youtube.com/live/dQw4w9WgXcQ?si=1');
    await t.scrollUntilVisible(find.byKey(const Key('video_save')), 300, scrollable: formList);
    await t.ensureVisible(find.byKey(const Key('video_save')));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('video_save')));
    await t.pumpFor(const Duration(milliseconds: 600));
    final created = store.lastSaved!;
    expect(created.title, 'Derby night');
    expect(created.isUpcoming, isTrue);
    expect(created.peopleIds, hasLength(1));

    // Live tab: end the demo live first, then go live with ours.
    await t.tap(find.text('Live').last);
    await t.pumpFor(const Duration(milliseconds: 600));
    await store.endLive('live1');
    await t.pumpFor(const Duration(milliseconds: 300));
    // One tap: go live + notify everyone.
    await t.ensureVisible(find.byKey(Key('go_live_${created.id}')));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.byKey(Key('go_live_${created.id}')));
    await t.pumpFor(const Duration(milliseconds: 400));
    await t.tap(find.text('Go live & notify').last); // confirm dialog
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(find.text("You're live"), findsOneWidget);
    expect(store.sentNotifications.single.videoId, created.id);
    expect(store.sentNotifications.single.title, contains('live'));

    // Extra push with a custom message.
    await t.ensureVisible(find.byKey(const Key('send_notification')));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('send_notification')));
    await t.pumpFor(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('confirm_send')));
    await t.pumpFor(const Duration(milliseconds: 600));
    expect(store.sentNotifications, hasLength(2));

    // End live → replay.
    await t.ensureVisible(find.text('End live').first);
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.text('End live').first);
    await t.pumpFor(const Duration(milliseconds: 400));
    await t.tap(find.text('End live').last);
    await t.pumpFor(const Duration(milliseconds: 600));
    final liveList = find.ancestor(of: find.textContaining('1. Stream'), matching: find.byType(Scrollable)).first;
    await t.drag(liveList, const Offset(0, 800)); // back to the top of the Live tab
    await t.pumpFor(const Duration(milliseconds: 300));
    expect(find.text("You're not live"), findsOneWidget);
    expect(store.byId(created.id)!.isReplay, isTrue);
  });
}
