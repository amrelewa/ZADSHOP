/// Route paths in one place so screens never hard-code strings.
abstract final class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const signUp = '/signup';
  static const forgotPassword = '/forgot-password';
  static const phone = '/phone';

  static const home = '/home';
  static const search = '/search';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';

  static const admin = '/admin';
  static const blocked = '/blocked';
  static const deleteAccount = '/delete-account';

  static String category(String id) => '/category/$id';
  static String watch(String id) => '/watch/$id';
  static String person(String id) => '/person/$id';

  /// Screens a signed-out user is allowed to see.
  static const publicRoutes = {login, signUp, forgotPassword, phone};
}
