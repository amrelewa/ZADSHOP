// PLACEHOLDER — this file is overwritten when you run:
//
//     flutterfire configure --project=<your-firebase-project-id>
//
// (see docs/SETUP.md, step 2). Until then the app starts on a
// "Firebase is not configured yet" screen instead of crashing.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
        'Firebase is not configured. Run `flutterfire configure` in the project root.',
      );
}
