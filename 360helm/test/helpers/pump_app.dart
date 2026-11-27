import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/app.dart';
import 'dart:async';

import 'package:helm360/core/providers/core_providers.dart';
import 'package:helm360/demo/demo_catalog.dart';
import 'package:helm360/features/admin/presentation/admin_providers.dart';
import 'package:helm360/features/auth/presentation/auth_providers.dart';
import 'package:helm360/features/catalog/domain/video.dart';
import 'package:helm360/features/catalog/domain/video_source.dart';
import 'package:helm360/features/catalog/presentation/catalog_providers.dart';
import 'package:helm360/features/engagement/presentation/engagement_providers.dart';
import 'package:helm360/features/live/data/push_notifications.dart';
import 'package:helm360/features/live/presentation/push_binder.dart';
import 'package:helm360/features/player/data/motion_tracker.dart';
import 'package:helm360/features/player/domain/player_view_controller.dart';
import 'package:helm360/features/player/presentation/player_surface.dart';
import 'package:helm360/features/profile/data/avatar_storage.dart';
import 'package:helm360/features/profile/domain/user_profile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';

/// Stand-in renderer: reports "ready" and shows where the viewer looks.
Widget fakeSurface(Video video, PlayerViewController c) => _FakeSurface(c, adaptive: video.source is StreamSource);

class _FakeSurface extends StatefulWidget {
  const _FakeSurface(this.c, {this.adaptive = false});
  final PlayerViewController c;
  final bool adaptive;
  @override
  State<_FakeSurface> createState() => _FakeSurfaceState();
}

class _FakeSurfaceState extends State<_FakeSurface> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.c.reportStatus(PlayerStatus.ready, playing: true);
      if (widget.adaptive) {
        // Like hls.js: lowest → highest; 8K too big for this "phone".
        widget.c.reportQualities(const [
          QualityLevel(index: 0, width: 1920, height: 960, bitrate: 6000000),
          QualityLevel(index: 1, width: 3840, height: 1920, bitrate: 20000000),
          QualityLevel(index: 2, width: 7680, height: 3840, bitrate: 60000000, playable: false),
        ], current: 1, auto: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.c,
        builder: (_, _) => ColoredBox(
          color: Colors.black,
          child: Center(
            child: Text(
                'view ${widget.c.yaw.round()} ${widget.c.pitch.round()} vr=${widget.c.vrEnabled} q=${widget.c.requestedQuality}',
                key: const Key('fake_view')),
          ),
        ),
      );
}

/// Motion source the test drives by hand.
class FakeMotionTracker implements MotionTracker {
  final controller = StreamController<MotionSample>.broadcast();
  @override
  Stream<MotionSample> samples() => controller.stream;
}

Future<void> pumpHelmApp(
  WidgetTester tester, {
  required FakeAuthRepository auth,
  Map<String, Object> prefs = const {},
  DemoCatalog? catalog,
  MotionTracker? motion,
  bool realPlayer = false,
  bool blocked = false,
  PhotoPicker? photoPicker,
}) async {
  final store = catalog ?? DemoCatalog();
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
        userProfileProvider.overrideWith(
          (ref) => Stream.value(blocked ? UserProfile(uid: auth.currentUser?.uid ?? 'x', blocked: true) : null),
        ),
        catalogRepositoryProvider.overrideWithValue(store),
        adminRepositoryProvider.overrideWithValue(store),
        usersRepositoryProvider.overrideWithValue(store),
        engagementRepositoryProvider.overrideWithValue(store),
        avatarStorageProvider.overrideWithValue(store),
        if (photoPicker != null) photoPickerProvider.overrideWithValue(photoPicker),
        presenceRepositoryProvider.overrideWithValue(store),
        pushNotificationsProvider.overrideWithValue(NoopPushNotifications()),
        playerSurfaceBuilderProvider.overrideWithValue(realPlayer ? defaultPlayerSurface : fakeSurface),
        motionTrackerProvider.overrideWithValue(motion ?? FakeMotionTracker()),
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
