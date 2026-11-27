// Web preview entry point: the real app UI with an in-memory backend.
//   flutter run -d chrome -t lib/main_demo.dart
//   flutter build web -t lib/main_demo.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/providers/core_providers.dart';
import 'core/theme/app_colors.dart';
import 'demo/demo_auth_repository.dart';
import 'demo/demo_catalog.dart';
import 'features/admin/presentation/admin_providers.dart';
import 'features/catalog/presentation/catalog_providers.dart';
import 'features/engagement/presentation/engagement_providers.dart';
import 'features/profile/data/avatar_storage.dart';
import 'features/live/data/push_notifications.dart';
import 'features/live/presentation/push_binder.dart';
import 'features/auth/presentation/auth_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance(); // browser localStorage
  final catalog = DemoCatalog(liveChat: true);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(DemoAuthRepository(catalog)),
        userProfileProvider.overrideWith((ref) {
          final uid = ref.watch(currentUidProvider);
          return uid == null ? Stream.value(null) : catalog.watchProfile(uid);
        }),
        usersRepositoryProvider.overrideWithValue(catalog),
        engagementRepositoryProvider.overrideWithValue(catalog),
        avatarStorageProvider.overrideWithValue(catalog),
        catalogRepositoryProvider.overrideWithValue(catalog),
        adminRepositoryProvider.overrideWithValue(catalog),
        presenceRepositoryProvider.overrideWithValue(catalog),
        pushNotificationsProvider.overrideWithValue(NoopPushNotifications()),
      ],
      child: const _PhoneFrame(child: Helm360App()),
    ),
  );
}

/// On wide screens, show the app at phone width; on phones, full screen.
class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFF020305),
        child: Center(
          child: ConstrainedBox(
            // Desktop: show a phone-width column. Phones (any orientation): full screen.
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).shortestSide > 600 ? 430 : double.infinity,
            ),
            child: Stack(
              children: [
                Positioned.fill(child: child),
                const Positioned(
                  top: 6,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(child: Center(child: _DemoPill())),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoPill extends StatelessWidget {
  const _DemoPill();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.outline),
        ),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          child: Text(
            'DEMO · Google = owner · SMS ${DemoAuthRepository.demoCode}',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 0.5, decoration: TextDecoration.none),
          ),
        ),
      );
}
