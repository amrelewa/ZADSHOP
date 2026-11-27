import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';

/// Whether the user has finished (or skipped) the 3 onboarding slides.
final onboardingSeenProvider = NotifierProvider<OnboardingSeenController, bool>(OnboardingSeenController.new);

class OnboardingSeenController extends Notifier<bool> {
  static const _key = 'onboarding_seen_v1';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(_key) ?? false;

  Future<void> markSeen() async {
    state = true;
    await ref.read(sharedPreferencesProvider).setBool(_key, true);
  }
}

/// Flips to true when the splash animation has played long enough.
final splashDoneProvider = NotifierProvider<SplashDoneController, bool>(SplashDoneController.new);

class SplashDoneController extends Notifier<bool> {
  @override
  bool build() => false;

  void done() => state = true;
}
