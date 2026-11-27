import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/core/router/app_router.dart';
import 'package:helm360/core/router/routes.dart';

void main() {
  String? go(String loc, {bool splash = true, bool loading = false, bool signedIn = false, bool seen = true}) =>
      resolveRedirect(
        location: loc,
        splashDone: splash,
        authLoading: loading,
        signedIn: signedIn,
        onboardingSeen: seen,
      );

  test('stays on splash until animation done', () => expect(go(Routes.home, splash: false), Routes.splash));
  test('stays on splash while auth loads', () => expect(go(Routes.splash, loading: true), isNull));
  test('first launch → onboarding', () => expect(go(Routes.splash, seen: false), Routes.onboarding));
  test('signed out → login', () => expect(go(Routes.home), Routes.login));
  test('signed out can open sign-up / phone', () {
    expect(go(Routes.signUp), isNull);
    expect(go(Routes.phone), isNull);
  });
  test('signed in leaves auth flow', () {
    expect(go(Routes.login, signedIn: true), Routes.home);
    expect(go(Routes.splash, signedIn: true, seen: false), Routes.home);
  });
  test('signed in can browse', () => expect(go(Routes.profile, signedIn: true), isNull));
  test('admin panel only for admins', () {
    expect(resolveRedirect(location: Routes.admin, splashDone: true, authLoading: false, signedIn: true, onboardingSeen: true), Routes.home);
    expect(resolveRedirect(location: Routes.admin, splashDone: true, authLoading: false, signedIn: true, onboardingSeen: true, isAdmin: true), isNull);
  });
  test('blocked users only see the suspended screen', () {
    String? r(String loc, bool b) => resolveRedirect(location: loc, splashDone: true, authLoading: false, signedIn: true, onboardingSeen: true, blocked: b);
    expect(r(Routes.home, true), Routes.blocked);
    expect(r(Routes.blocked, true), isNull);
    expect(r(Routes.blocked, false), Routes.home);
  });
}
