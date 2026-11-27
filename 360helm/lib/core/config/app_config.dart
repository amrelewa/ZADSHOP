import 'package:flutter/foundation.dart';

/// App-wide switches. Change here, no other code edits needed.
abstract final class AppConfig {
  /// Apple sign-in is native on iOS. On Android it uses a web flow that needs an
  /// Apple "Services ID" configured (docs/SETUP.md §6b). Flip to true once done.
  static const bool appleSignInOnAndroid = false;

  static bool get showAppleSignIn =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      (defaultTargetPlatform == TargetPlatform.android && appleSignInOnAndroid);

  /// Minimum time the splash animation stays on screen.
  static const splashMinDuration = Duration(milliseconds: 1600);

  /// Shared video links: https://360helm.com/watch/{id}. Set up a small page
  /// there (or App Links / Universal Links) to open the app — docs/SETUP.md §12.
  static const shareBaseUrl = 'https://360helm.com/watch';

  /// Legal pages (host them on your website — drafts in docs/legal/).
  static const privacyUrl = 'https://360helm.com/privacy';
  static const termsUrl = 'https://360helm.com/terms';

  /// FCM topic every user subscribes to — used in phase 5 for "We're live" pushes.
  static const liveTopic = 'live';
}
