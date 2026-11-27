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

  /// Shared video links: https://watch.360helm.com/v/{id} — a page with a
  /// rich preview that opens the app (functions/watch_page.js, SETUP §14).
  static const shareBaseUrl = 'https://watch.360helm.com/v';

  /// Legal pages (host them on your website — drafts in docs/legal/).
  static const privacyUrl = 'https://360helm.com/privacy';
  static const termsUrl = 'https://360helm.com/terms';

  /// FCM topic every user subscribes to — used in phase 5 for "We're live" pushes.
  static const liveTopic = 'live';
}
