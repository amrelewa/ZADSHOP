import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'360HELM'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Experience beyond the frame'**
  String get tagline;

  /// No description provided for @onboarding1Title.
  ///
  /// In en, this message translates to:
  /// **'Look all around'**
  String get onboarding1Title;

  /// No description provided for @onboarding1Body.
  ///
  /// In en, this message translates to:
  /// **'Immersive 360° videos. Move your phone or drag to explore every direction.'**
  String get onboarding1Body;

  /// No description provided for @onboarding2Title.
  ///
  /// In en, this message translates to:
  /// **'Live, as it happens'**
  String get onboarding2Title;

  /// No description provided for @onboarding2Body.
  ///
  /// In en, this message translates to:
  /// **'Join 360° live streams from concerts, cars, travel and more — replays stay available.'**
  String get onboarding2Body;

  /// No description provided for @onboarding3Title.
  ///
  /// In en, this message translates to:
  /// **'Put on your headset'**
  String get onboarding3Title;

  /// No description provided for @onboarding3Body.
  ///
  /// In en, this message translates to:
  /// **'Switch to VR Cardboard mode and feel like you\'re really there.'**
  String get onboarding3Body;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get signUp;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @createYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get createYourAccount;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @resetPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we\'ll send you a reset link.'**
  String get resetPasswordHint;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @resetPasswordSent.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox — a reset link is on its way.'**
  String get resetPasswordSent;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @continueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// No description provided for @continueWithPhone.
  ///
  /// In en, this message translates to:
  /// **'Continue with phone'**
  String get continueWithPhone;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccount;

  /// No description provided for @phoneSignIn.
  ///
  /// In en, this message translates to:
  /// **'Phone sign in'**
  String get phoneSignIn;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'Include your country code, e.g. +971 50 123 4567'**
  String get phoneHint;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @enterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get enterCode;

  /// No description provided for @codeSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {phone}'**
  String codeSentTo(String phone);

  /// No description provided for @changeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get changeNumber;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String resendIn(int seconds);

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out?'**
  String get logoutConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @adminBadge.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get adminBadge;

  /// No description provided for @adminPanel.
  ///
  /// In en, this message translates to:
  /// **'Admin panel'**
  String get adminPanel;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @comingInPhase.
  ///
  /// In en, this message translates to:
  /// **'Coming in phase {phase}'**
  String comingInPhase(int phase);

  /// No description provided for @homeWelcome.
  ///
  /// In en, this message translates to:
  /// **'Hi {name} 👋'**
  String homeWelcome(String name);

  /// No description provided for @viewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get viewer;

  /// No description provided for @errorRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get errorRequired;

  /// No description provided for @errorInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get errorInvalidEmail;

  /// No description provided for @errorPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get errorPasswordShort;

  /// No description provided for @errorPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match'**
  String get errorPasswordMismatch;

  /// No description provided for @errorInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number with country code'**
  String get errorInvalidPhone;

  /// No description provided for @errorInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'The code is invalid or expired'**
  String get errorInvalidCode;

  /// No description provided for @errorWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password'**
  String get errorWrongCredentials;

  /// No description provided for @errorEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account already exists with this email'**
  String get errorEmailInUse;

  /// No description provided for @errorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Please choose a stronger password'**
  String get errorWeakPassword;

  /// No description provided for @errorTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please try again later'**
  String get errorTooManyRequests;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get errorNetwork;

  /// No description provided for @errorUserDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled'**
  String get errorUserDisabled;

  /// No description provided for @errorAccountExists.
  ///
  /// In en, this message translates to:
  /// **'This email is already linked to another sign-in method. Sign in with that method first.'**
  String get errorAccountExists;

  /// No description provided for @errorCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign in was cancelled'**
  String get errorCancelled;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again'**
  String get errorGeneric;

  /// No description provided for @firebaseNotConfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'Firebase is not configured yet'**
  String get firebaseNotConfiguredTitle;

  /// No description provided for @firebaseNotConfiguredBody.
  ///
  /// In en, this message translates to:
  /// **'Run `flutterfire configure` from the project folder, then restart the app. See docs/SETUP.md, step 2.'**
  String get firebaseNotConfiguredBody;

  /// No description provided for @liveNow.
  ///
  /// In en, this message translates to:
  /// **'LIVE NOW'**
  String get liveNow;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get live;

  /// No description provided for @replay.
  ///
  /// In en, this message translates to:
  /// **'REPLAY'**
  String get replay;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'SOON'**
  String get upcoming;

  /// No description provided for @watchNow.
  ///
  /// In en, this message translates to:
  /// **'Watch now'**
  String get watchNow;

  /// No description provided for @featured.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get featured;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @viewers.
  ///
  /// In en, this message translates to:
  /// **'{count} watching'**
  String viewers(int count);

  /// No description provided for @noContentTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get noContentTitle;

  /// No description provided for @noContentBody.
  ///
  /// In en, this message translates to:
  /// **'New 360° videos are on the way.'**
  String get noContentBody;

  /// No description provided for @noContentAdminBody.
  ///
  /// In en, this message translates to:
  /// **'Add categories and videos from the admin panel.'**
  String get noContentAdminBody;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search videos, categories…'**
  String get searchHint;

  /// No description provided for @searchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No results for \"{query}\"'**
  String searchEmpty(String query);

  /// No description provided for @searchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Find concerts, cars, travel and more in 360°'**
  String get searchPrompt;

  /// No description provided for @categoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No videos in this category yet.'**
  String get categoryEmpty;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load content. Check your connection.'**
  String get loadError;

  /// No description provided for @gyroOn.
  ///
  /// In en, this message translates to:
  /// **'Motion control on'**
  String get gyroOn;

  /// No description provided for @gyroOff.
  ///
  /// In en, this message translates to:
  /// **'Motion control off'**
  String get gyroOff;

  /// No description provided for @gyroUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Motion sensors aren\'t available here'**
  String get gyroUnavailable;

  /// No description provided for @vrMode.
  ///
  /// In en, this message translates to:
  /// **'VR mode'**
  String get vrMode;

  /// No description provided for @vrHint.
  ///
  /// In en, this message translates to:
  /// **'Put your phone in a Cardboard headset'**
  String get vrHint;

  /// No description provided for @vrUnsupportedYoutube.
  ///
  /// In en, this message translates to:
  /// **'VR split-screen isn\'t available for YouTube streams. Move your phone to look around.'**
  String get vrUnsupportedYoutube;

  /// No description provided for @recenter.
  ///
  /// In en, this message translates to:
  /// **'Recenter'**
  String get recenter;

  /// No description provided for @videoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This video is unavailable'**
  String get videoUnavailable;

  /// No description provided for @playerError.
  ///
  /// In en, this message translates to:
  /// **'Playback failed. Please try again.'**
  String get playerError;

  /// No description provided for @dragToLook.
  ///
  /// In en, this message translates to:
  /// **'Drag or move your phone to look around'**
  String get dragToLook;

  /// No description provided for @playerNotSupportedWeb.
  ///
  /// In en, this message translates to:
  /// **'Video playback runs in the iOS and Android apps.'**
  String get playerNotSupportedWeb;

  /// No description provided for @content.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get content;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @liveControl.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get liveControl;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @nameEn.
  ///
  /// In en, this message translates to:
  /// **'Name (English)'**
  String get nameEn;

  /// No description provided for @nameAr.
  ///
  /// In en, this message translates to:
  /// **'Name (Arabic)'**
  String get nameAr;

  /// No description provided for @icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get icon;

  /// No description provided for @coverImage.
  ///
  /// In en, this message translates to:
  /// **'Cover image'**
  String get coverImage;

  /// No description provided for @chooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get chooseImage;

  /// No description provided for @visibleToViewers.
  ///
  /// In en, this message translates to:
  /// **'Visible to viewers'**
  String get visibleToViewers;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This can\'t be undone.'**
  String deleteConfirm(String name);

  /// No description provided for @categoryHasVideos.
  ///
  /// In en, this message translates to:
  /// **'Move or delete its {count} videos first.'**
  String categoryHasVideos(int count);

  /// No description provided for @reorderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag ≡ to reorder'**
  String get reorderHint;

  /// No description provided for @addVideo.
  ///
  /// In en, this message translates to:
  /// **'New video'**
  String get addVideo;

  /// No description provided for @editVideo.
  ///
  /// In en, this message translates to:
  /// **'Edit video'**
  String get editVideo;

  /// No description provided for @fieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get fieldTitle;

  /// No description provided for @fieldTitleAr.
  ///
  /// In en, this message translates to:
  /// **'Title in Arabic (optional)'**
  String get fieldTitleAr;

  /// No description provided for @fieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get fieldDescription;

  /// No description provided for @fieldDescriptionAr.
  ///
  /// In en, this message translates to:
  /// **'Description in Arabic (optional)'**
  String get fieldDescriptionAr;

  /// No description provided for @fieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get fieldCategory;

  /// No description provided for @fieldType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get fieldType;

  /// No description provided for @typeLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get typeLive;

  /// No description provided for @typeRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get typeRecorded;

  /// No description provided for @sourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Video source'**
  String get sourceLabel;

  /// No description provided for @sourceYoutube.
  ///
  /// In en, this message translates to:
  /// **'YouTube'**
  String get sourceYoutube;

  /// No description provided for @sourceStream.
  ///
  /// In en, this message translates to:
  /// **'Own server'**
  String get sourceStream;

  /// No description provided for @youtubeField.
  ///
  /// In en, this message translates to:
  /// **'YouTube link or video ID'**
  String get youtubeField;

  /// No description provided for @youtubeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Paste a YouTube link or the 11-character video ID'**
  String get youtubeInvalid;

  /// No description provided for @streamUrl.
  ///
  /// In en, this message translates to:
  /// **'Stream URL (.m3u8 or .mp4)'**
  String get streamUrl;

  /// No description provided for @urlInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid https:// link'**
  String get urlInvalid;

  /// No description provided for @stereoLabel.
  ///
  /// In en, this message translates to:
  /// **'360 format'**
  String get stereoLabel;

  /// No description provided for @stereoMono.
  ///
  /// In en, this message translates to:
  /// **'Mono'**
  String get stereoMono;

  /// No description provided for @stereoTopBottom.
  ///
  /// In en, this message translates to:
  /// **'3D top/bottom'**
  String get stereoTopBottom;

  /// No description provided for @stereoLeftRight.
  ///
  /// In en, this message translates to:
  /// **'3D side by side'**
  String get stereoLeftRight;

  /// No description provided for @thumbnail.
  ///
  /// In en, this message translates to:
  /// **'Thumbnail'**
  String get thumbnail;

  /// No description provided for @thumbnailAuto.
  ///
  /// In en, this message translates to:
  /// **'If you don\'t choose one, the YouTube thumbnail is used.'**
  String get thumbnailAuto;

  /// No description provided for @featuredSwitch.
  ///
  /// In en, this message translates to:
  /// **'Featured on Home'**
  String get featuredSwitch;

  /// No description provided for @publishedSwitch.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get publishedSwitch;

  /// No description provided for @publishedHint.
  ///
  /// In en, this message translates to:
  /// **'Drafts are only visible to you'**
  String get publishedHint;

  /// No description provided for @draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draft;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @goLive.
  ///
  /// In en, this message translates to:
  /// **'Go live'**
  String get goLive;

  /// No description provided for @endLive.
  ///
  /// In en, this message translates to:
  /// **'End live'**
  String get endLive;

  /// No description provided for @goLiveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start \"{title}\" live now?'**
  String goLiveConfirm(String title);

  /// No description provided for @endLiveConfirm.
  ///
  /// In en, this message translates to:
  /// **'End \"{title}\"? It stays available as a replay.'**
  String endLiveConfirm(String title);

  /// No description provided for @youAreLive.
  ///
  /// In en, this message translates to:
  /// **'You\'re live'**
  String get youAreLive;

  /// No description provided for @notLive.
  ///
  /// In en, this message translates to:
  /// **'You\'re not live'**
  String get notLive;

  /// No description provided for @sendNotification.
  ///
  /// In en, this message translates to:
  /// **'Send notification'**
  String get sendNotification;

  /// No description provided for @notifTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get notifTitle;

  /// No description provided for @notifBody.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get notifBody;

  /// No description provided for @notifDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'360HELM is live now 🔴'**
  String get notifDefaultTitle;

  /// No description provided for @notificationQueued.
  ///
  /// In en, this message translates to:
  /// **'Notification sent to all users'**
  String get notificationQueued;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @noCategoriesYet.
  ///
  /// In en, this message translates to:
  /// **'Create a category first.'**
  String get noCategoriesYet;

  /// No description provided for @liveHowTo.
  ///
  /// In en, this message translates to:
  /// **'1. Stream from your Insta360 to YouTube Live (360°).\n2. Create a Live video here with the YouTube link.\n3. Tap Go live, then send the notification.\n4. When you finish, tap End live — it becomes a replay.'**
  String get liveHowTo;

  /// No description provided for @uploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Image upload failed'**
  String get uploadFailed;

  /// No description provided for @liveVideos.
  ///
  /// In en, this message translates to:
  /// **'Live videos'**
  String get liveVideos;

  /// No description provided for @noLiveVideos.
  ///
  /// In en, this message translates to:
  /// **'No live videos yet. Create one in Content with type Live.'**
  String get noLiveVideos;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Live notifications'**
  String get notificationsTitle;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @usersTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} users'**
  String usersTotal(int count);

  /// No description provided for @newThisWeek.
  ///
  /// In en, this message translates to:
  /// **'{count} new this week'**
  String newThisWeek(int count);

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterAdmins.
  ///
  /// In en, this message translates to:
  /// **'Admins'**
  String get filterAdmins;

  /// No description provided for @filterViewers.
  ///
  /// In en, this message translates to:
  /// **'Viewers'**
  String get filterViewers;

  /// No description provided for @filterBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get filterBlocked;

  /// No description provided for @searchUsers.
  ///
  /// In en, this message translates to:
  /// **'Search by name, email or phone'**
  String get searchUsers;

  /// No description provided for @owner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get owner;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @joinedOn.
  ///
  /// In en, this message translates to:
  /// **'Joined {date}'**
  String joinedOn(String date);

  /// No description provided for @lastSignIn.
  ///
  /// In en, this message translates to:
  /// **'Last sign-in {date}'**
  String lastSignIn(String date);

  /// No description provided for @signInMethod.
  ///
  /// In en, this message translates to:
  /// **'Signed in with'**
  String get signInMethod;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @makeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get makeAdmin;

  /// No description provided for @removeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make viewer'**
  String get removeAdmin;

  /// No description provided for @makeAdminConfirm.
  ///
  /// In en, this message translates to:
  /// **'Give {name} full admin access? They\'ll be able to publish, go live and manage users.'**
  String makeAdminConfirm(String name);

  /// No description provided for @removeAdminConfirm.
  ///
  /// In en, this message translates to:
  /// **'Make {name} a viewer again?'**
  String removeAdminConfirm(String name);

  /// No description provided for @block.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get block;

  /// No description provided for @unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// No description provided for @blockConfirm.
  ///
  /// In en, this message translates to:
  /// **'Block {name}? They won\'t be able to watch anything until you unblock them.'**
  String blockConfirm(String name);

  /// No description provided for @ownerProtected.
  ///
  /// In en, this message translates to:
  /// **'The owner\'s access can\'t be changed.'**
  String get ownerProtected;

  /// No description provided for @cantChangeSelf.
  ///
  /// In en, this message translates to:
  /// **'You can\'t remove your own admin role.'**
  String get cantChangeSelf;

  /// No description provided for @demoteToBlock.
  ///
  /// In en, this message translates to:
  /// **'Make them a viewer first to block them.'**
  String get demoteToBlock;

  /// No description provided for @roleUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get roleUpdated;

  /// No description provided for @noUsersFound.
  ///
  /// In en, this message translates to:
  /// **'No users found'**
  String get noUsersFound;

  /// No description provided for @blockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account suspended'**
  String get blockedTitle;

  /// No description provided for @blockedBody.
  ///
  /// In en, this message translates to:
  /// **'Your account has been suspended. If you think this is a mistake, contact 360HELM.'**
  String get blockedBody;

  /// No description provided for @quality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get quality;

  /// No description provided for @qualityAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get qualityAuto;

  /// No description provided for @qualityAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Best quality for your connection; changes automatically to avoid stalls'**
  String get qualityAutoHint;

  /// No description provided for @qualityYoutube.
  ///
  /// In en, this message translates to:
  /// **'YouTube picks the best quality for your connection automatically.'**
  String get qualityYoutube;

  /// No description provided for @qualityTooHigh.
  ///
  /// In en, this message translates to:
  /// **'Not supported on this phone'**
  String get qualityTooHigh;

  /// No description provided for @reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get reconnecting;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountIntro.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes:'**
  String get deleteAccountIntro;

  /// No description provided for @deleteItemProfile.
  ///
  /// In en, this message translates to:
  /// **'Your profile: name, email and phone number'**
  String get deleteItemProfile;

  /// No description provided for @deleteItemPhoto.
  ///
  /// In en, this message translates to:
  /// **'Your profile photo'**
  String get deleteItemPhoto;

  /// No description provided for @deleteItemLogin.
  ///
  /// In en, this message translates to:
  /// **'Your sign-in account. You won\'t be able to sign in with it again'**
  String get deleteItemLogin;

  /// No description provided for @deleteIrreversible.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be undone. You can create a new account later, but this data won\'t come back.'**
  String get deleteIrreversible;

  /// No description provided for @deleteReauthNote.
  ///
  /// In en, this message translates to:
  /// **'For your security, you\'ll confirm your sign-in once more before the account is deleted.'**
  String get deleteReauthNote;

  /// No description provided for @deleteConfirmCheck.
  ///
  /// In en, this message translates to:
  /// **'I understand that this is permanent'**
  String get deleteConfirmCheck;

  /// No description provided for @deleteAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccountButton;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted'**
  String get accountDeleted;

  /// No description provided for @ownerCantDelete.
  ///
  /// In en, this message translates to:
  /// **'This is the owner account, so it can\'t be deleted from the app. To close it, first make another account the owner in the Firebase console.'**
  String get ownerCantDelete;

  /// No description provided for @confirmPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your password'**
  String get confirmPasswordTitle;

  /// No description provided for @confirmSmsTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code we sent to {phone}'**
  String confirmSmsTitle(String phone);

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @featuringWith.
  ///
  /// In en, this message translates to:
  /// **'With {names}'**
  String featuringWith(String names);

  /// No description provided for @featuringOptional.
  ///
  /// In en, this message translates to:
  /// **'Featuring (optional)'**
  String get featuringOptional;

  /// No description provided for @featuringHint.
  ///
  /// In en, this message translates to:
  /// **'Artists, bands, people or companies in this video'**
  String get featuringHint;

  /// No description provided for @addPeople.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addPeople;

  /// No description provided for @newPerson.
  ///
  /// In en, this message translates to:
  /// **'New person or brand'**
  String get newPerson;

  /// No description provided for @editPerson.
  ///
  /// In en, this message translates to:
  /// **'Edit person or brand'**
  String get editPerson;

  /// No description provided for @peopleTab.
  ///
  /// In en, this message translates to:
  /// **'People & brands'**
  String get peopleTab;

  /// No description provided for @personName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get personName;

  /// No description provided for @personNameAr.
  ///
  /// In en, this message translates to:
  /// **'Name in Arabic (optional)'**
  String get personNameAr;

  /// No description provided for @personType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get personType;

  /// No description provided for @typeArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get typeArtist;

  /// No description provided for @typeBand.
  ///
  /// In en, this message translates to:
  /// **'Band'**
  String get typeBand;

  /// No description provided for @typePerson.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get typePerson;

  /// No description provided for @typeCompany.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get typeCompany;

  /// No description provided for @photo.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photo;

  /// No description provided for @noPeopleYet.
  ///
  /// In en, this message translates to:
  /// **'No people or brands yet'**
  String get noPeopleYet;

  /// No description provided for @videosCount.
  ///
  /// In en, this message translates to:
  /// **'{count} videos'**
  String videosCount(int count);

  /// No description provided for @artistsAndBrands.
  ///
  /// In en, this message translates to:
  /// **'Artists & brands'**
  String get artistsAndBrands;

  /// No description provided for @selectPeople.
  ///
  /// In en, this message translates to:
  /// **'Who\'s in this video?'**
  String get selectPeople;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @deletePersonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? They\'ll be removed from all videos.'**
  String deletePersonConfirm(String name);

  /// No description provided for @like.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get like;

  /// No description provided for @commentsLabel.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get commentsLabel;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @saySomething.
  ///
  /// In en, this message translates to:
  /// **'Say something…'**
  String get saySomething;

  /// No description provided for @commentsOff.
  ///
  /// In en, this message translates to:
  /// **'Comments are turned off'**
  String get commentsOff;

  /// No description provided for @noCommentsYet.
  ///
  /// In en, this message translates to:
  /// **'No comments yet. Be the first!'**
  String get noCommentsYet;

  /// No description provided for @deleteComment.
  ///
  /// In en, this message translates to:
  /// **'Delete comment'**
  String get deleteComment;

  /// No description provided for @commentTooFast.
  ///
  /// In en, this message translates to:
  /// **'Slow down a little…'**
  String get commentTooFast;

  /// No description provided for @shareText.
  ///
  /// In en, this message translates to:
  /// **'Watch \"{title}\" in 360° on 360HELM: {url}'**
  String shareText(String title, String url);

  /// No description provided for @allowComments.
  ///
  /// In en, this message translates to:
  /// **'Allow comments & live chat'**
  String get allowComments;

  /// No description provided for @scheduleFor.
  ///
  /// In en, this message translates to:
  /// **'Scheduled for'**
  String get scheduleFor;

  /// No description provided for @pickDateTime.
  ///
  /// In en, this message translates to:
  /// **'Set date & time (optional)'**
  String get pickDateTime;

  /// No description provided for @clearSchedule.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearSchedule;

  /// No description provided for @startsIn.
  ///
  /// In en, this message translates to:
  /// **'Starts in {time}'**
  String startsIn(String time);

  /// No description provided for @startingSoon.
  ///
  /// In en, this message translates to:
  /// **'Starting soon'**
  String get startingSoon;

  /// No description provided for @upcomingLive.
  ///
  /// In en, this message translates to:
  /// **'UPCOMING LIVE'**
  String get upcomingLive;

  /// No description provided for @daysShort.
  ///
  /// In en, this message translates to:
  /// **'{n}d'**
  String daysShort(int n);

  /// No description provided for @hoursShort.
  ///
  /// In en, this message translates to:
  /// **'{n}h'**
  String hoursShort(int n);

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{n}m'**
  String minutesShort(int n);

  /// No description provided for @secondsShort.
  ///
  /// In en, this message translates to:
  /// **'{n}s'**
  String secondsShort(int n);

  /// No description provided for @goLiveNotify.
  ///
  /// In en, this message translates to:
  /// **'Go live & notify'**
  String get goLiveNotify;

  /// No description provided for @goLiveNotifyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start \"{title}\" now and notify all users?'**
  String goLiveNotifyConfirm(String title);

  /// No description provided for @liveAndNotified.
  ///
  /// In en, this message translates to:
  /// **'You\'re live, and everyone was notified'**
  String get liveAndNotified;

  /// No description provided for @stats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get stats;

  /// No description provided for @totalViews.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get totalViews;

  /// No description provided for @totalLikes.
  ///
  /// In en, this message translates to:
  /// **'Likes'**
  String get totalLikes;

  /// No description provided for @totalShares.
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get totalShares;

  /// No description provided for @peakViewers.
  ///
  /// In en, this message translates to:
  /// **'Peak live viewers'**
  String get peakViewers;

  /// No description provided for @topVideos.
  ///
  /// In en, this message translates to:
  /// **'Top videos'**
  String get topVideos;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfUse.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get termsOfUse;

  /// No description provided for @legalNotice.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our Terms of use and Privacy policy.'**
  String get legalNotice;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied. Paste it anywhere to share'**
  String get linkCopied;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @shareThisVideo.
  ///
  /// In en, this message translates to:
  /// **'Share this video'**
  String get shareThisVideo;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get changePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the camera. Check the app\'s camera permission in Settings.'**
  String get cameraUnavailable;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
