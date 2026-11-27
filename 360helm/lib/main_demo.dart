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
import 'features/auth/presentation/auth_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance(); // browser localStorage

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
        userProfileProvider.overrideWith((ref) => Stream.value(null)),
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
            constraints: const BoxConstraints(maxWidth: 430),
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
            'DEMO · SMS code ${DemoAuthRepository.demoCode}',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 0.5, decoration: TextDecoration.none),
          ),
        ),
      );
}
