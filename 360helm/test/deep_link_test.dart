import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/core/router/app_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  void openLink(WidgetTester t, String location) {
    final container = ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
    container.read(routerProvider).go(location);
  }

  testWidgets('share link /v/{id} opens the player', (t) async {
    await pumpHelmApp(t,
        auth: FakeAuthRepository(initialUser: FakeAuthRepository.adminUser), prefs: {'onboarding_seen_v1': true});
    await t.pumpFor(const Duration(seconds: 2));
    openLink(t, '/v/t1');
    await t.pumpFor(const Duration(milliseconds: 800));
    expect(find.text('Harbor sailing day'), findsWidgets);
    expect(find.byKey(const Key('player_gestures')), findsOneWidget);
  });

  testWidgets('link opened while signed out → sign in → lands on that video', (t) async {
    final auth = FakeAuthRepository();
    await pumpHelmApp(t, auth: auth, prefs: {'onboarding_seen_v1': true});
    await t.pumpFor(const Duration(seconds: 2));
    openLink(t, '/v/t1');
    await t.pumpFor(const Duration(milliseconds: 800));
    expect(find.text('Welcome back'), findsOneWidget); // must sign in first

    await t.enterText(find.byKey(const Key('login_email')), 'me@360helm.com');
    await t.enterText(find.byKey(const Key('login_password')), FakeAuthRepository.validPassword);
    await t.tap(find.text('Sign in').first);
    await t.pumpFor(const Duration(seconds: 1));
    expect(find.byKey(const Key('player_gestures')), findsOneWidget);
    expect(find.text('Harbor sailing day'), findsWidgets);

    // Closing the player goes Home (no loop back to the link).
    await t.tap(find.byKey(const Key('player_close')));
    await t.pumpFor(const Duration(seconds: 1));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byKey(const Key('player_gestures')), findsNothing);
  });
}
