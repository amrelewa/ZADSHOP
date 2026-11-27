import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/features/auth/domain/app_user.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/pump_app.dart';

// 1×1 PNG
final _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01,
  0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0x00, 0x00, 0x03, 0x01, 0x01, 0x00, 0xC9, 0xFE, 0x92, 0xEF, 0x00, 0x00, 0x00,
  0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  const user = AppUser(uid: 'v1', email: 'v@example.com', displayName: 'Viewer', providerIds: ['password']);

  Future<FakeAuthRepository> openEdit(WidgetTester t, {required Future<Uint8List?> Function(ImageSource) picker, AppUser u = user}) async {
    final auth = FakeAuthRepository(initialUser: u);
    await pumpHelmApp(t, auth: auth, prefs: {'onboarding_seen_v1': true}, photoPicker: picker);
    await t.pumpFor(const Duration(seconds: 2));
    await t.tap(find.text('Profile'));
    await t.pumpFor(const Duration(milliseconds: 500));
    await t.tap(find.text('Edit profile'));
    await t.pumpFor(const Duration(milliseconds: 600));
    return auth;
  }

  testWidgets('camera button → Take a photo → saved as the profile photo', (t) async {
    ImageSource? used;
    final auth = await openEdit(t, picker: (s) async {
      used = s;
      return _png;
    });
    await t.tap(find.byKey(const Key('avatar_edit')));
    await t.pumpFor(const Duration(milliseconds: 500));
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Choose from gallery'), findsOneWidget);
    await t.tap(find.byKey(const Key('photo_camera')));
    await t.pumpFor(const Duration(milliseconds: 500));
    expect(used, ImageSource.camera);

    await t.tap(find.byKey(const Key('profile_save')));
    await t.pumpFor(const Duration(seconds: 1));
    expect(auth.currentUser!.photoUrl, startsWith('data:image/jpeg;base64,'));
    expect(find.text('Profile updated'), findsOneWidget);
  });

  testWidgets('gallery works too; remove photo clears it', (t) async {
    ImageSource? used;
    final auth = await openEdit(
      t,
      u: const AppUser(uid: 'v1', email: 'v@example.com', displayName: 'Viewer', photoUrl: 'https://x/p.jpg'),
      picker: (s) async {
        used = s;
        return _png;
      },
    );
    await t.tap(find.byKey(const Key('avatar_edit')));
    await t.pumpFor(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('photo_gallery')));
    await t.pumpFor(const Duration(milliseconds: 500));
    expect(used, ImageSource.gallery);

    await t.tap(find.byKey(const Key('avatar_edit')));
    await t.pumpFor(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('photo_remove')));
    await t.pumpFor(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('profile_save')));
    await t.pumpFor(const Duration(seconds: 1));
    expect(auth.currentUser!.photoUrl, isNull);
  });

  testWidgets('camera permission denied → clear message, nothing crashes', (t) async {
    await openEdit(t, picker: (_) async => throw Exception('camera_access_denied'));
    await t.tap(find.byKey(const Key('avatar_edit')));
    await t.pumpFor(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('photo_camera')));
    await t.pumpFor(const Duration(milliseconds: 500));
    expect(find.textContaining("Couldn't open the camera"), findsOneWidget);
  });
}
