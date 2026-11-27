import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/features/auth/domain/app_user.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  const viewer = AppUser(uid: 'v1', email: 'viewer@example.com', displayName: 'Viewer', providerIds: ['password']);

  Future<void> openDelete(WidgetTester t, FakeAuthRepository auth, {bool blocked = false}) async {
    await pumpHelmApp(t, auth: auth, prefs: {'onboarding_seen_v1': true}, blocked: blocked);
    await t.pumpFor(const Duration(seconds: 2));
    if (blocked) {
      await t.tap(find.text('Delete account'));
    } else {
      await t.tap(find.text('Profile'));
      await t.pumpFor(const Duration(milliseconds: 500));
      await t.scrollUntilVisible(find.byKey(const Key('open_delete_account')), 120,
          scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(const Key('open_delete_account')));
      await t.pumpFor(const Duration(milliseconds: 300));
      await t.tap(find.byKey(const Key('open_delete_account')));
    }
    await t.pumpFor(const Duration(milliseconds: 700));
  }

  Future<void> confirmAndDelete(WidgetTester t, String password) async {
    await t.tap(find.byKey(const Key('delete_understood')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('delete_account_button')));
    await t.tap(find.byKey(const Key('delete_account_button')));
    await t.pumpFor(const Duration(milliseconds: 500));
    expect(find.text('Confirm your password'), findsOneWidget);
    await t.enterText(find.byKey(const Key('reauth_password')), password);
    await t.tap(find.byKey(const Key('reauth_confirm')));
    await t.pumpFor(const Duration(seconds: 1));
  }

  testWidgets('viewer deletes their account after confirming the password', (t) async {
    final auth = FakeAuthRepository(initialUser: viewer);
    await openDelete(t, auth);
    expect(find.text('Delete your account'), findsOneWidget);
    expect(find.text('Your profile photo'), findsOneWidget);

    // Button stays disabled until "I understand" is ticked.
    final button = find.byKey(const Key('delete_account_button'));
    expect(t.widget<FilledButton>(button).onPressed, isNull);

    await confirmAndDelete(t, FakeAuthRepository.validPassword);
    expect(auth.deleted, isTrue);
    expect(find.text('Welcome back'), findsOneWidget); // back on login
    expect(find.text('Your account was deleted'), findsOneWidget);
  });

  testWidgets('wrong password: nothing is deleted and an error is shown', (t) async {
    final auth = FakeAuthRepository(initialUser: viewer);
    await openDelete(t, auth);
    await confirmAndDelete(t, 'wrong-one');
    expect(auth.deleted, isFalse);
    expect(find.text('Incorrect email or password'), findsOneWidget);
    expect(find.text('Delete your account'), findsOneWidget);
  });

  testWidgets('owner account cannot be deleted from the app', (t) async {
    final auth = FakeAuthRepository(initialUser: FakeAuthRepository.adminUser, admin: true, owner: true);
    await openDelete(t, auth);
    expect(find.byKey(const Key('owner_cant_delete')), findsOneWidget);
    expect(find.byKey(const Key('delete_account_button')), findsNothing);
  });

  testWidgets('blocked users can still delete their account', (t) async {
    final auth = FakeAuthRepository(initialUser: viewer);
    await openDelete(t, auth, blocked: true);
    expect(find.text('Delete your account'), findsOneWidget);
    await confirmAndDelete(t, FakeAuthRepository.validPassword);
    expect(auth.deleted, isTrue);
  });
}
