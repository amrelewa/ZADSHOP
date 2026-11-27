// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => '360HELM';

  @override
  String get tagline => 'Experience beyond the frame';

  @override
  String get onboarding1Title => 'Look all around';

  @override
  String get onboarding1Body =>
      'Immersive 360° videos. Move your phone or drag to explore every direction.';

  @override
  String get onboarding2Title => 'Live, as it happens';

  @override
  String get onboarding2Body =>
      'Join 360° live streams from concerts, cars, travel and more — replays stay available.';

  @override
  String get onboarding3Title => 'Put on your headset';

  @override
  String get onboarding3Body =>
      'Switch to VR Cardboard mode and feel like you\'re really there.';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get getStarted => 'Get started';

  @override
  String get signIn => 'Sign in';

  @override
  String get signUp => 'Create account';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get createYourAccount => 'Create your account';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get fullName => 'Full name';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get resetPasswordHint =>
      'Enter your email and we\'ll send you a reset link.';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get resetPasswordSent =>
      'Check your inbox — a reset link is on its way.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get continueWithPhone => 'Continue with phone';

  @override
  String get or => 'or';

  @override
  String get noAccount => 'Don\'t have an account?';

  @override
  String get haveAccount => 'Already have an account?';

  @override
  String get phoneSignIn => 'Phone sign in';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get phoneHint => 'Include your country code, e.g. +971 50 123 4567';

  @override
  String get sendCode => 'Send code';

  @override
  String get verify => 'Verify';

  @override
  String get enterCode => 'Enter the 6-digit code';

  @override
  String codeSentTo(String phone) {
    return 'We sent a code to $phone';
  }

  @override
  String get changeNumber => 'Change number';

  @override
  String get resendCode => 'Resend code';

  @override
  String resendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get home => 'Home';

  @override
  String get search => 'Search';

  @override
  String get profile => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Are you sure you want to log out?';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get adminBadge => 'Admin';

  @override
  String get adminPanel => 'Admin panel';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String comingInPhase(int phase) {
    return 'Coming in phase $phase';
  }

  @override
  String homeWelcome(String name) {
    return 'Hi $name 👋';
  }

  @override
  String get viewer => 'Viewer';

  @override
  String get errorRequired => 'This field is required';

  @override
  String get errorInvalidEmail => 'Enter a valid email address';

  @override
  String get errorPasswordShort => 'Password must be at least 8 characters';

  @override
  String get errorPasswordMismatch => 'Passwords don\'t match';

  @override
  String get errorInvalidPhone =>
      'Enter a valid phone number with country code';

  @override
  String get errorInvalidCode => 'The code is invalid or expired';

  @override
  String get errorWrongCredentials => 'Incorrect email or password';

  @override
  String get errorEmailInUse => 'An account already exists with this email';

  @override
  String get errorWeakPassword => 'Please choose a stronger password';

  @override
  String get errorTooManyRequests =>
      'Too many attempts. Please try again later';

  @override
  String get errorNetwork => 'No internet connection';

  @override
  String get errorUserDisabled => 'This account has been disabled';

  @override
  String get errorAccountExists =>
      'This email is already linked to another sign-in method. Sign in with that method first.';

  @override
  String get errorCancelled => 'Sign in was cancelled';

  @override
  String get errorGeneric => 'Something went wrong. Please try again';

  @override
  String get firebaseNotConfiguredTitle => 'Firebase is not configured yet';

  @override
  String get firebaseNotConfiguredBody =>
      'Run `flutterfire configure` from the project folder, then restart the app. See docs/SETUP.md, step 2.';
}
