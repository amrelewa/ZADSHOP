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

  @override
  String get liveNow => 'LIVE NOW';

  @override
  String get live => 'LIVE';

  @override
  String get replay => 'REPLAY';

  @override
  String get upcoming => 'SOON';

  @override
  String get watchNow => 'Watch now';

  @override
  String get featured => 'Featured';

  @override
  String get seeAll => 'See all';

  @override
  String viewers(int count) {
    return '$count watching';
  }

  @override
  String get noContentTitle => 'Nothing here yet';

  @override
  String get noContentBody => 'New 360° videos are on the way.';

  @override
  String get noContentAdminBody =>
      'Add categories and videos from the admin panel.';

  @override
  String get searchHint => 'Search videos, categories…';

  @override
  String searchEmpty(String query) {
    return 'No results for \"$query\"';
  }

  @override
  String get searchPrompt => 'Find concerts, cars, travel and more in 360°';

  @override
  String get categoryEmpty => 'No videos in this category yet.';

  @override
  String get retry => 'Retry';

  @override
  String get loadError => 'Couldn\'t load content. Check your connection.';

  @override
  String get gyroOn => 'Motion control on';

  @override
  String get gyroOff => 'Motion control off';

  @override
  String get gyroUnavailable => 'Motion sensors aren\'t available here';

  @override
  String get vrMode => 'VR mode';

  @override
  String get vrHint => 'Put your phone in a Cardboard headset';

  @override
  String get vrUnsupportedYoutube =>
      'VR split-screen isn\'t available for YouTube streams. Move your phone to look around.';

  @override
  String get recenter => 'Recenter';

  @override
  String get videoUnavailable => 'This video is unavailable';

  @override
  String get playerError => 'Playback failed. Please try again.';

  @override
  String get dragToLook => 'Drag or move your phone to look around';

  @override
  String get playerNotSupportedWeb =>
      'Video playback runs in the iOS and Android apps.';

  @override
  String get content => 'Content';

  @override
  String get categories => 'Categories';

  @override
  String get liveControl => 'Live';

  @override
  String get addCategory => 'New category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get nameEn => 'Name (English)';

  @override
  String get nameAr => 'Name (Arabic)';

  @override
  String get icon => 'Icon';

  @override
  String get coverImage => 'Cover image';

  @override
  String get chooseImage => 'Choose image';

  @override
  String get visibleToViewers => 'Visible to viewers';

  @override
  String get delete => 'Delete';

  @override
  String deleteConfirm(String name) {
    return 'Delete \"$name\"? This can\'t be undone.';
  }

  @override
  String categoryHasVideos(int count) {
    return 'Move or delete its $count videos first.';
  }

  @override
  String get reorderHint => 'Drag ≡ to reorder';

  @override
  String get addVideo => 'New video';

  @override
  String get editVideo => 'Edit video';

  @override
  String get fieldTitle => 'Title';

  @override
  String get fieldTitleAr => 'Title in Arabic (optional)';

  @override
  String get fieldDescription => 'Description';

  @override
  String get fieldDescriptionAr => 'Description in Arabic (optional)';

  @override
  String get fieldCategory => 'Category';

  @override
  String get fieldType => 'Type';

  @override
  String get typeLive => 'Live';

  @override
  String get typeRecorded => 'Recorded';

  @override
  String get sourceLabel => 'Video source';

  @override
  String get sourceYoutube => 'YouTube';

  @override
  String get sourceStream => 'Own server';

  @override
  String get youtubeField => 'YouTube link or video ID';

  @override
  String get youtubeInvalid =>
      'Paste a YouTube link or the 11-character video ID';

  @override
  String get streamUrl => 'Stream URL (.m3u8 or .mp4)';

  @override
  String get urlInvalid => 'Enter a valid https:// link';

  @override
  String get stereoLabel => '360 format';

  @override
  String get stereoMono => 'Mono';

  @override
  String get stereoTopBottom => '3D top/bottom';

  @override
  String get stereoLeftRight => '3D side by side';

  @override
  String get thumbnail => 'Thumbnail';

  @override
  String get thumbnailAuto =>
      'If you don\'t choose one, the YouTube thumbnail is used.';

  @override
  String get featuredSwitch => 'Featured on Home';

  @override
  String get publishedSwitch => 'Published';

  @override
  String get publishedHint => 'Drafts are only visible to you';

  @override
  String get draft => 'Draft';

  @override
  String get saved => 'Saved';

  @override
  String get deleted => 'Deleted';

  @override
  String get goLive => 'Go live';

  @override
  String get endLive => 'End live';

  @override
  String goLiveConfirm(String title) {
    return 'Start \"$title\" live now?';
  }

  @override
  String endLiveConfirm(String title) {
    return 'End \"$title\"? It stays available as a replay.';
  }

  @override
  String get youAreLive => 'You\'re live';

  @override
  String get notLive => 'You\'re not live';

  @override
  String get sendNotification => 'Send notification';

  @override
  String get notifTitle => 'Title';

  @override
  String get notifBody => 'Message';

  @override
  String get notifDefaultTitle => '360HELM is live now 🔴';

  @override
  String get notificationQueued => 'Notification sent to all users';

  @override
  String get send => 'Send';

  @override
  String get noCategoriesYet => 'Create a category first.';

  @override
  String get liveHowTo =>
      '1. Stream from your Insta360 to YouTube Live (360°).\n2. Create a Live video here with the YouTube link.\n3. Tap Go live, then send the notification.\n4. When you finish, tap End live — it becomes a replay.';

  @override
  String get uploadFailed => 'Image upload failed';

  @override
  String get liveVideos => 'Live videos';

  @override
  String get noLiveVideos =>
      'No live videos yet. Create one in Content with type Live.';

  @override
  String get notificationsTitle => 'Live notifications';

  @override
  String get users => 'Users';

  @override
  String usersTotal(int count) {
    return '$count users';
  }

  @override
  String newThisWeek(int count) {
    return '$count new this week';
  }

  @override
  String get filterAll => 'All';

  @override
  String get filterAdmins => 'Admins';

  @override
  String get filterViewers => 'Viewers';

  @override
  String get filterBlocked => 'Blocked';

  @override
  String get searchUsers => 'Search by name, email or phone';

  @override
  String get owner => 'Owner';

  @override
  String get you => 'You';

  @override
  String joinedOn(String date) {
    return 'Joined $date';
  }

  @override
  String lastSignIn(String date) {
    return 'Last sign-in $date';
  }

  @override
  String get signInMethod => 'Signed in with';

  @override
  String get role => 'Role';

  @override
  String get makeAdmin => 'Make admin';

  @override
  String get removeAdmin => 'Make viewer';

  @override
  String makeAdminConfirm(String name) {
    return 'Give $name full admin access? They\'ll be able to publish, go live and manage users.';
  }

  @override
  String removeAdminConfirm(String name) {
    return 'Make $name a viewer again?';
  }

  @override
  String get block => 'Block';

  @override
  String get unblock => 'Unblock';

  @override
  String blockConfirm(String name) {
    return 'Block $name? They won\'t be able to watch anything until you unblock them.';
  }

  @override
  String get ownerProtected => 'The owner\'s access can\'t be changed.';

  @override
  String get cantChangeSelf => 'You can\'t remove your own admin role.';

  @override
  String get demoteToBlock => 'Make them a viewer first to block them.';

  @override
  String get roleUpdated => 'Updated';

  @override
  String get noUsersFound => 'No users found';

  @override
  String get blockedTitle => 'Account suspended';

  @override
  String get blockedBody =>
      'Your account has been suspended. If you think this is a mistake, contact 360HELM.';

  @override
  String get quality => 'Quality';

  @override
  String get qualityAuto => 'Auto';

  @override
  String get qualityAutoHint =>
      'Best quality for your connection; changes automatically to avoid stalls';

  @override
  String get qualityYoutube =>
      'YouTube picks the best quality for your connection automatically.';

  @override
  String get qualityTooHigh => 'Not supported on this phone';

  @override
  String get reconnecting => 'Reconnecting…';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account';

  @override
  String get deleteAccountIntro => 'This permanently deletes:';

  @override
  String get deleteItemProfile => 'Your profile: name, email and phone number';

  @override
  String get deleteItemPhoto => 'Your profile photo';

  @override
  String get deleteItemLogin =>
      'Your sign-in account. You won\'t be able to sign in with it again';

  @override
  String get deleteIrreversible =>
      'This can\'t be undone. You can create a new account later, but this data won\'t come back.';

  @override
  String get deleteReauthNote =>
      'For your security, you\'ll confirm your sign-in once more before the account is deleted.';

  @override
  String get deleteConfirmCheck => 'I understand that this is permanent';

  @override
  String get deleteAccountButton => 'Delete my account';

  @override
  String get accountDeleted => 'Your account was deleted';

  @override
  String get ownerCantDelete =>
      'This is the owner account, so it can\'t be deleted from the app. To close it, first make another account the owner in the Firebase console.';

  @override
  String get confirmPasswordTitle => 'Confirm your password';

  @override
  String confirmSmsTitle(String phone) {
    return 'Enter the code we sent to $phone';
  }

  @override
  String get confirm => 'Confirm';

  @override
  String featuringWith(String names) {
    return 'With $names';
  }

  @override
  String get featuringOptional => 'Featuring (optional)';

  @override
  String get featuringHint =>
      'Artists, bands, people or companies in this video';

  @override
  String get addPeople => 'Add';

  @override
  String get newPerson => 'New person or brand';

  @override
  String get editPerson => 'Edit person or brand';

  @override
  String get peopleTab => 'People & brands';

  @override
  String get personName => 'Name';

  @override
  String get personNameAr => 'Name in Arabic (optional)';

  @override
  String get personType => 'Type';

  @override
  String get typeArtist => 'Artist';

  @override
  String get typeBand => 'Band';

  @override
  String get typePerson => 'Person';

  @override
  String get typeCompany => 'Company';

  @override
  String get photo => 'Photo';

  @override
  String get noPeopleYet => 'No people or brands yet';

  @override
  String videosCount(int count) {
    return '$count videos';
  }

  @override
  String get artistsAndBrands => 'Artists & brands';

  @override
  String get selectPeople => 'Who\'s in this video?';

  @override
  String get done => 'Done';

  @override
  String deletePersonConfirm(String name) {
    return 'Delete \"$name\"? They\'ll be removed from all videos.';
  }

  @override
  String get like => 'Like';

  @override
  String get commentsLabel => 'Comments';

  @override
  String get share => 'Share';

  @override
  String get saySomething => 'Say something…';

  @override
  String get commentsOff => 'Comments are turned off';

  @override
  String get noCommentsYet => 'No comments yet. Be the first!';

  @override
  String get deleteComment => 'Delete comment';

  @override
  String get commentTooFast => 'Slow down a little…';

  @override
  String shareText(String title, String url) {
    return 'Watch \"$title\" in 360° on 360HELM: $url';
  }

  @override
  String get allowComments => 'Allow comments & live chat';

  @override
  String get scheduleFor => 'Scheduled for';

  @override
  String get pickDateTime => 'Set date & time (optional)';

  @override
  String get clearSchedule => 'Clear';

  @override
  String startsIn(String time) {
    return 'Starts in $time';
  }

  @override
  String get startingSoon => 'Starting soon';

  @override
  String get upcomingLive => 'UPCOMING LIVE';

  @override
  String daysShort(int n) {
    return '${n}d';
  }

  @override
  String hoursShort(int n) {
    return '${n}h';
  }

  @override
  String minutesShort(int n) {
    return '${n}m';
  }

  @override
  String secondsShort(int n) {
    return '${n}s';
  }

  @override
  String get goLiveNotify => 'Go live & notify';

  @override
  String goLiveNotifyConfirm(String title) {
    return 'Start \"$title\" now and notify all users?';
  }

  @override
  String get liveAndNotified => 'You\'re live, and everyone was notified';

  @override
  String get stats => 'Stats';

  @override
  String get totalViews => 'Views';

  @override
  String get totalLikes => 'Likes';

  @override
  String get totalShares => 'Shares';

  @override
  String get peakViewers => 'Peak live viewers';

  @override
  String get topVideos => 'Top videos';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get termsOfUse => 'Terms of use';

  @override
  String get legalNotice =>
      'By continuing, you agree to our Terms of use and Privacy policy.';

  @override
  String get about => 'About';

  @override
  String get linkCopied => 'Link copied. Paste it anywhere to share';

  @override
  String get copyLink => 'Copy link';

  @override
  String get shareThisVideo => 'Share this video';

  @override
  String get changePhoto => 'Profile photo';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get cameraUnavailable =>
      'Couldn\'t open the camera. Check the app\'s camera permission in Settings.';
}
