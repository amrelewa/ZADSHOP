import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/app.dart';
import 'package:helm360/core/providers/core_providers.dart';
import 'package:helm360/features/auth/presentation/auth_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';

Future<void> pumpHelmApp(
  WidgetTester tester, {
  required FakeAuthRepository auth,
  Map<String, Object> prefs = const {},
}) async {
  // Phone-sized screen (iPhone 14: 390x844 logical px).
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        authRepositoryProvider.overrideWithValue(auth),
        // Firestore is not available in tests.
        userProfileProvider.overrideWith((ref) => Stream.value(null)),
      ],
      child: const Helm360App(),
    ),
  );
}

/// pumpAndSettle never settles because of looping animations (onboarding
/// globe), so advance time in fixed steps instead.
extension PumpFor on WidgetTester {
  Future<void> pumpFor(Duration d) async {
    const step = Duration(milliseconds: 100);
    for (var t = Duration.zero; t < d; t += step) {
      await pump(step);
    }
  }
}
