import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/demo/demo_catalog.dart';
import 'package:helm360/features/auth/domain/app_user.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  Future<DemoCatalog> openUsers(WidgetTester t, {required String uid}) async {
    final store = DemoCatalog();
    await pumpHelmApp(
      t,
      auth: FakeAuthRepository(initialUser: AppUser(uid: uid, email: '$uid@360helm.com'), admin: true),
      prefs: {'onboarding_seen_v1': true},
      catalog: store,
    );
    await t.pumpFor(const Duration(seconds: 2));
    await t.tap(find.byTooltip('Admin panel'));
    await t.pumpFor(const Duration(milliseconds: 600));
    await t.ensureVisible(find.text('Users'));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.text('Users'));
    await t.pumpFor(const Duration(milliseconds: 600));
    return store;
  }

  testWidgets('owner sees all users, promotes a viewer and blocks another', (t) async {
    final store = await openUsers(t, uid: DemoCatalog.ownerUid);
    expect(find.text('7 users'), findsOneWidget);

    // Filter: blocked.
    await t.scrollUntilVisible(find.textContaining('Blocked ·'), 100,
        scrollable: find.descendant(of: find.byKey(const Key('user_filters')), matching: find.byType(Scrollable)));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.textContaining('Blocked ·'));
    await t.pump();
    expect(find.text('Nour E.'), findsOneWidget);
    expect(find.text('Sara M.'), findsNothing);
    await t.scrollUntilVisible(find.textContaining('All ·'), -100,
        scrollable: find.descendant(of: find.byKey(const Key('user_filters')), matching: find.byType(Scrollable)));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.textContaining('All ·'));
    await t.pump();

    // Search + promote Sara.
    await t.enterText(find.byKey(const Key('users_search')), 'sara');
    await t.pump();
    await t.tap(find.text('Sara M.'));
    await t.pumpFor(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('toggle_admin')));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.text('Make admin').last); // confirm
    await t.pumpFor(const Duration(milliseconds: 500));
    expect((await store.watchUsers().first).firstWhere((u) => u.uid == 'u_sara').isAdmin, isTrue);
    expect(find.text('Make them a viewer first to block them.'), findsOneWidget);
    await t.tapAt(const Offset(20, 20)); // close sheet
    await t.pumpFor(const Duration(milliseconds: 500));

    // Block Omar.
    await t.enterText(find.byKey(const Key('users_search')), 'omar');
    await t.pump();
    await t.tap(find.text('Omar K.'));
    await t.pumpFor(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('toggle_block')));
    await t.pumpFor(const Duration(milliseconds: 300));
    await t.tap(find.text('Block').last);
    await t.pumpFor(const Duration(milliseconds: 500));
    expect((await store.watchUsers().first).firstWhere((u) => u.uid == 'u_omar').blocked, isTrue);
  });

  testWidgets('the owner is protected from other admins', (t) async {
    await openUsers(t, uid: 'u_karim'); // a regular admin
    await t.enterText(find.byKey(const Key('users_search')), 'owner');
    await t.pump();
    await t.tap(find.text('Owner').first);
    await t.pumpFor(const Duration(milliseconds: 500));
    expect(find.text("The owner's access can't be changed."), findsOneWidget);
    expect(find.byKey(const Key('toggle_admin')), findsNothing);
  });

  testWidgets('blocked viewers only see the suspended screen', (t) async {
    await pumpHelmApp(
      t,
      auth: FakeAuthRepository(initialUser: const AppUser(uid: 'u_nour', email: 'n@example.com')),
      prefs: {'onboarding_seen_v1': true},
      blocked: true,
    );
    await t.pumpFor(const Duration(seconds: 2));
    expect(find.text('Account suspended'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await t.tap(find.byKey(const Key('blocked_logout')));
    await t.pumpFor(const Duration(seconds: 1));
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
