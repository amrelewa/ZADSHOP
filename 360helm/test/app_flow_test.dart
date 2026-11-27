import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  testWidgets('first launch: splash → onboarding → login → wrong pw → sign in → home', (tester) async {
    final auth = FakeAuthRepository();
    await pumpHelmApp(tester, auth: auth);

    // Splash (official logo artwork).
    expect(find.byType(Image), findsNWidgets(2));
    await tester.pumpFor(const Duration(seconds: 2));

    // Onboarding: 3 slides.
    expect(find.text('Look all around'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpFor(const Duration(milliseconds: 600));
    expect(find.text('Live, as it happens'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpFor(const Duration(milliseconds: 600));
    expect(find.text('Put on your headset'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpFor(const Duration(milliseconds: 800));

    // Login.
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with phone'), findsOneWidget);

    // Validation.
    await tester.tap(find.text('Sign in').first);
    await tester.pump();
    expect(find.text('This field is required'), findsNWidgets(2));

    // Wrong password → localized error snackbar.
    await tester.enterText(find.byKey(const Key('login_email')), 'me@360helm.com');
    await tester.enterText(find.byKey(const Key('login_password')), 'nope-nope');
    await tester.tap(find.text('Sign in').first);
    await tester.pumpFor(const Duration(milliseconds: 300));
    expect(find.text('Incorrect email or password'), findsOneWidget);

    // Correct password → Home.
    await tester.enterText(find.byKey(const Key('login_password')), FakeAuthRepository.validPassword);
    await tester.tap(find.text('Sign in').first);
    await tester.pumpFor(const Duration(seconds: 1));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('LIVE NOW'), findsOneWidget);
  });

  testWidgets('returning admin: profile shows admin badge, Arabic switches to RTL, logout', (tester) async {
    final auth = FakeAuthRepository(
      initialUser: FakeAuthRepository.adminUser,
      admin: true,
    );
    await pumpHelmApp(tester, auth: auth, prefs: {'onboarding_seen_v1': true});
    await tester.pumpFor(const Duration(seconds: 2));
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpFor(const Duration(milliseconds: 500));
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Admin panel'), findsOneWidget);

    // Switch to Arabic.
    await tester.tap(find.text('العربية'));
    await tester.pumpFor(const Duration(milliseconds: 500));
    expect(find.text('حسابي'), findsWidgets);
    final dir = Directionality.of(tester.element(find.text('الإعدادات')));
    expect(dir, TextDirection.rtl);

    // Logout (Arabic labels now).
    await tester.scrollUntilVisible(find.text('تسجيل الخروج'), 100, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('تسجيل الخروج'));
    await tester.pumpFor(const Duration(milliseconds: 300));
    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpFor(const Duration(milliseconds: 400));
    await tester.tap(find.text('تسجيل الخروج').last);
    await tester.pumpFor(const Duration(seconds: 1));
    expect(find.text('مرحباً بعودتك'), findsOneWidget); // Login screen, in Arabic
  });

  testWidgets('phone sign-in: send code → wrong code → right code → home', (tester) async {
    final auth = FakeAuthRepository();
    await pumpHelmApp(tester, auth: auth, prefs: {'onboarding_seen_v1': true});
    await tester.pumpFor(const Duration(seconds: 2));

    await tester.tap(find.text('Continue with phone'));
    await tester.pumpFor(const Duration(milliseconds: 600));
    await tester.enterText(find.byKey(const Key('phone_input')), '0501234567');
    await tester.tap(find.text('Send code'));
    await tester.pump();
    expect(find.text('Enter a valid phone number with country code'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('phone_input')), '+971 50 123 4567');
    await tester.tap(find.text('Send code'));
    await tester.pumpFor(const Duration(milliseconds: 600));
    expect(find.text('We sent a code to +971501234567'), findsOneWidget);
    expect(find.textContaining('Resend in'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('otp_input')), '000000');
    await tester.pumpFor(const Duration(milliseconds: 300));
    expect(find.text('The code is invalid or expired'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('otp_input')), '123456');
    await tester.pumpFor(const Duration(seconds: 1));
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
