import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/admin/presentation/admin_home_screen.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/screens/blocked_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/phone_auth_screen.dart';
import '../../features/auth/presentation/screens/sign_up_screen.dart';
import '../../features/catalog/presentation/category_screen.dart';
import '../../features/catalog/presentation/home_screen.dart';
import '../../features/catalog/presentation/person_screen.dart';
import '../../features/catalog/presentation/search_screen.dart';
import '../../features/home/presentation/home_shell.dart';
import '../../features/onboarding/data/onboarding_repository.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/player/presentation/player_screen.dart';
import '../../features/profile/presentation/delete_account_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import 'routes.dart';

/// Pure function so it can be unit-tested without a router.
String? resolveRedirect({
  required String location,
  required bool splashDone,
  required bool authLoading,
  required bool signedIn,
  required bool onboardingSeen,
  bool isAdmin = false,
  bool blocked = false,
}) {
  if (!splashDone || authLoading) return location == Routes.splash ? null : Routes.splash;

  if (!signedIn) {
    if (!onboardingSeen) return location == Routes.onboarding ? null : Routes.onboarding;
    return Routes.publicRoutes.contains(location) ? null : Routes.login;
  }

  // Blocked by an admin: only the "suspended" screen.
  if (blocked) return location == Routes.blocked || location == Routes.deleteAccount ? null : Routes.blocked;
  if (location == Routes.blocked) return Routes.home;

  // Signed in: leave the entry flow.
  if (location == Routes.splash || location == Routes.onboarding || Routes.publicRoutes.contains(location)) {
    return Routes.home;
  }
  // Admin panel: only for the admin (rules enforce writes server-side too).
  if (location.startsWith(Routes.admin) && !isAdmin) return Routes.home;
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  // Bridge Riverpod → GoRouter: bump this to re-run `redirect`.
  final refresh = ValueNotifier<int>(0);
  void bump(_, _) => refresh.value++;
  ref
    ..listen(authStateProvider, bump)
    ..listen(onboardingSeenProvider, bump)
    ..listen(splashDoneProvider, bump)
    ..listen(isAdminProvider, bump)
    ..listen(isBlockedProvider, bump)
    ..onDispose(refresh.dispose);

  // A shared link opened before signing in: remember it, open it after sign-in.
  String? pendingDeepLink;

  final router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final signedIn = auth.value != null;
      final loc = state.matchedLocation;
      if (!signedIn) {
        // Remember a shared video (either link form) to open after sign-in.
        final m = RegExp(r'^/(?:v|watch)/([A-Za-z0-9_-]+)$').firstMatch(loc);
        if (m != null) pendingDeepLink = Routes.watch(m.group(1)!);
      }
      final target = resolveRedirect(
        location: state.matchedLocation,
        splashDone: ref.read(splashDoneProvider),
        authLoading: auth.isLoading && !auth.hasValue,
        signedIn: auth.value != null,
        onboardingSeen: ref.read(onboardingSeenProvider),
        isAdmin: ref.read(isAdminProvider).value ?? false,
        blocked: ref.read(isBlockedProvider) && !(ref.read(isAdminProvider).value ?? false),
      );
      // Keep the link until we're actually on it: sign-in fires several
      // refreshes at once, and an early one may re-evaluate the login page.
      if (signedIn && pendingDeepLink != null) {
        if (loc == pendingDeepLink) return null; // arrived (keep it while refreshes settle)
        if (target == Routes.home) return pendingDeepLink; // leaving login/splash → go to the video
        pendingDeepLink = null; // the user went somewhere else on purpose
      }
      return target;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.onboarding, pageBuilder: (_, s) => _fade(s, const OnboardingScreen())),
      GoRoute(path: Routes.login, pageBuilder: (_, s) => _fade(s, const LoginScreen())),
      GoRoute(path: Routes.signUp, builder: (_, _) => const SignUpScreen()),
      GoRoute(path: Routes.forgotPassword, builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: Routes.phone, builder: (_, _) => const PhoneAuthScreen()),
      GoRoute(
        path: '/category/:id',
        builder: (_, s) => CategoryScreen(categoryId: s.pathParameters['id']!),
      ),
      // Share links: https://watch.360helm.com/v/{id} (App Links / Universal Links).
      GoRoute(path: '/v/:id', redirect: (_, s) => Routes.watch(s.pathParameters['id']!)),
      GoRoute(
        path: '/person/:id',
        builder: (_, s) => PersonScreen(personId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/watch/:id',
        pageBuilder: (_, s) => _fade(s, PlayerScreen(videoId: s.pathParameters['id']!)),
      ),
      GoRoute(path: Routes.admin, builder: (_, _) => const AdminHomeScreen()),
      GoRoute(path: Routes.blocked, builder: (_, _) => const BlockedScreen()),
      GoRoute(path: Routes.deleteAccount, builder: (_, _) => const DeleteAccountScreen()),
      StatefulShellRoute.indexedStack(
        pageBuilder: (_, s, shell) => _fade(s, HomeShell(shell: shell)),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.search, builder: (_, _) => const SearchScreen())]),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, _) => const ProfileScreen(),
                routes: [GoRoute(path: 'edit', builder: (_, _) => const EditProfileScreen())],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

CustomTransitionPage<void> _fade(GoRouterState state, Widget child) => CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 450),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut), child: child),
    );
