// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => '360HELM';

  @override
  String get tagline => 'تجربة تتجاوز حدود الإطار';

  @override
  String get onboarding1Title => 'انظر في كل الاتجاهات';

  @override
  String get onboarding1Body =>
      'فيديوهات 360° غامرة. حرّك هاتفك أو اسحب بإصبعك لتستكشف كل زاوية.';

  @override
  String get onboarding2Title => 'مباشر لحظة بلحظة';

  @override
  String get onboarding2Body =>
      'تابع البث المباشر بتقنية 360° من الحفلات والسيارات والسفر وغيرها — والإعادات متاحة دائماً.';

  @override
  String get onboarding3Title => 'ارتدِ نظارتك';

  @override
  String get onboarding3Body =>
      'فعّل وضع الواقع الافتراضي (Cardboard) وكأنك هناك فعلاً.';

  @override
  String get skip => 'تخطي';

  @override
  String get next => 'التالي';

  @override
  String get getStarted => 'ابدأ الآن';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signUp => 'إنشاء حساب';

  @override
  String get welcomeBack => 'مرحباً بعودتك';

  @override
  String get createYourAccount => 'أنشئ حسابك';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get resetPassword => 'إعادة تعيين كلمة المرور';

  @override
  String get resetPasswordHint =>
      'أدخل بريدك الإلكتروني وسنرسل لك رابط إعادة التعيين.';

  @override
  String get sendResetLink => 'إرسال الرابط';

  @override
  String get resetPasswordSent => 'تفقّد بريدك — رابط إعادة التعيين في الطريق.';

  @override
  String get continueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get continueWithApple => 'المتابعة باستخدام Apple';

  @override
  String get continueWithPhone => 'المتابعة برقم الهاتف';

  @override
  String get or => 'أو';

  @override
  String get noAccount => 'ليس لديك حساب؟';

  @override
  String get haveAccount => 'لديك حساب بالفعل؟';

  @override
  String get phoneSignIn => 'الدخول برقم الهاتف';

  @override
  String get phoneNumber => 'رقم الهاتف';

  @override
  String get phoneHint => 'أدخل رمز الدولة، مثال: ‎+971 50 123 4567';

  @override
  String get sendCode => 'إرسال الرمز';

  @override
  String get verify => 'تحقق';

  @override
  String get enterCode => 'أدخل الرمز المكوّن من 6 أرقام';

  @override
  String codeSentTo(String phone) {
    return 'أرسلنا رمزاً إلى $phone';
  }

  @override
  String get changeNumber => 'تغيير الرقم';

  @override
  String get resendCode => 'إعادة إرسال الرمز';

  @override
  String resendIn(int seconds) {
    return 'إعادة الإرسال خلال $seconds ث';
  }

  @override
  String get home => 'الرئيسية';

  @override
  String get search => 'بحث';

  @override
  String get profile => 'حسابي';

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get logoutConfirm => 'هل أنت متأكد أنك تريد تسجيل الخروج؟';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get editProfile => 'تعديل الملف الشخصي';

  @override
  String get profileUpdated => 'تم تحديث الملف الشخصي';

  @override
  String get adminBadge => 'مشرف';

  @override
  String get adminPanel => 'لوحة التحكم';

  @override
  String version(String version) {
    return 'الإصدار $version';
  }

  @override
  String comingInPhase(int phase) {
    return 'قريباً في المرحلة $phase';
  }

  @override
  String homeWelcome(String name) {
    return 'أهلاً $name 👋';
  }

  @override
  String get viewer => 'مشاهد';

  @override
  String get errorRequired => 'هذا الحقل مطلوب';

  @override
  String get errorInvalidEmail => 'أدخل بريداً إلكترونياً صحيحاً';

  @override
  String get errorPasswordShort =>
      'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل';

  @override
  String get errorPasswordMismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get errorInvalidPhone => 'أدخل رقم هاتف صحيحاً مع رمز الدولة';

  @override
  String get errorInvalidCode => 'الرمز غير صحيح أو منتهي الصلاحية';

  @override
  String get errorWrongCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة';

  @override
  String get errorEmailInUse => 'يوجد حساب مسجّل بهذا البريد الإلكتروني';

  @override
  String get errorWeakPassword => 'اختر كلمة مرور أقوى';

  @override
  String get errorTooManyRequests => 'محاولات كثيرة. حاول مرة أخرى لاحقاً';

  @override
  String get errorNetwork => 'لا يوجد اتصال بالإنترنت';

  @override
  String get errorUserDisabled => 'تم تعطيل هذا الحساب';

  @override
  String get errorAccountExists =>
      'هذا البريد مرتبط بطريقة دخول أخرى. سجّل الدخول بها أولاً.';

  @override
  String get errorCancelled => 'تم إلغاء تسجيل الدخول';

  @override
  String get errorGeneric => 'حدث خطأ ما. حاول مرة أخرى';

  @override
  String get firebaseNotConfiguredTitle => 'لم يتم إعداد Firebase بعد';

  @override
  String get firebaseNotConfiguredBody =>
      'شغّل الأمر flutterfire configure من مجلد المشروع ثم أعد تشغيل التطبيق. راجع docs/SETUP.md، الخطوة 2.';

  @override
  String get liveNow => 'مباشر الآن';

  @override
  String get live => 'مباشر';

  @override
  String get replay => 'إعادة';

  @override
  String get upcoming => 'قريباً';

  @override
  String get watchNow => 'شاهد الآن';

  @override
  String get featured => 'مميز';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String viewers(int count) {
    return '$count يشاهدون الآن';
  }

  @override
  String get noContentTitle => 'لا يوجد محتوى بعد';

  @override
  String get noContentBody => 'فيديوهات 360° جديدة في الطريق.';

  @override
  String get noContentAdminBody => 'أضف الأقسام والفيديوهات من لوحة التحكم.';

  @override
  String get searchHint => 'ابحث عن فيديو أو قسم…';

  @override
  String searchEmpty(String query) {
    return 'لا توجد نتائج لـ \"$query\"';
  }

  @override
  String get searchPrompt =>
      'ابحث عن الحفلات والسيارات والسفر وغيرها بتقنية 360°';

  @override
  String get categoryEmpty => 'لا توجد فيديوهات في هذا القسم بعد.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get loadError => 'تعذّر تحميل المحتوى. تحقق من اتصالك.';

  @override
  String get gyroOn => 'التحكم بالحركة مفعّل';

  @override
  String get gyroOff => 'التحكم بالحركة متوقف';

  @override
  String get gyroUnavailable => 'مستشعرات الحركة غير متاحة هنا';

  @override
  String get vrMode => 'وضع الواقع الافتراضي';

  @override
  String get vrHint => 'ضع هاتفك في نظارة Cardboard';

  @override
  String get vrUnsupportedYoutube =>
      'وضع VR غير متاح لبث YouTube. حرّك هاتفك لتنظر حولك.';

  @override
  String get recenter => 'إعادة التوسيط';

  @override
  String get videoUnavailable => 'هذا الفيديو غير متاح';

  @override
  String get playerError => 'تعذّر التشغيل. حاول مرة أخرى.';

  @override
  String get dragToLook => 'اسحب أو حرّك هاتفك لتنظر حولك';

  @override
  String get playerNotSupportedWeb =>
      'تشغيل الفيديو متاح في تطبيقي iOS وAndroid.';

  @override
  String get content => 'المحتوى';

  @override
  String get categories => 'الأقسام';

  @override
  String get liveControl => 'البث';

  @override
  String get addCategory => 'قسم جديد';

  @override
  String get editCategory => 'تعديل القسم';

  @override
  String get nameEn => 'الاسم (إنجليزي)';

  @override
  String get nameAr => 'الاسم (عربي)';

  @override
  String get icon => 'الأيقونة';

  @override
  String get coverImage => 'صورة الغلاف';

  @override
  String get chooseImage => 'اختر صورة';

  @override
  String get visibleToViewers => 'ظاهر للمشاهدين';

  @override
  String get delete => 'حذف';

  @override
  String deleteConfirm(String name) {
    return 'حذف \"$name\"؟ لا يمكن التراجع.';
  }

  @override
  String categoryHasVideos(int count) {
    return 'انقل أو احذف فيديوهاته ($count) أولاً.';
  }

  @override
  String get reorderHint => 'اسحب ≡ لإعادة الترتيب';

  @override
  String get addVideo => 'فيديو جديد';

  @override
  String get editVideo => 'تعديل الفيديو';

  @override
  String get fieldTitle => 'العنوان';

  @override
  String get fieldTitleAr => 'العنوان بالعربي (اختياري)';

  @override
  String get fieldDescription => 'الوصف';

  @override
  String get fieldDescriptionAr => 'الوصف بالعربي (اختياري)';

  @override
  String get fieldCategory => 'القسم';

  @override
  String get fieldType => 'النوع';

  @override
  String get typeLive => 'بث مباشر';

  @override
  String get typeRecorded => 'مسجّل';

  @override
  String get sourceLabel => 'مصدر الفيديو';

  @override
  String get sourceYoutube => 'YouTube';

  @override
  String get sourceStream => 'خادمي';

  @override
  String get youtubeField => 'رابط YouTube أو معرّف الفيديو';

  @override
  String get youtubeInvalid => 'الصق رابط YouTube أو معرّف الفيديو (11 حرفاً)';

  @override
  String get streamUrl => 'رابط البث (.m3u8 أو .mp4)';

  @override
  String get urlInvalid => 'أدخل رابط https:// صحيحاً';

  @override
  String get stereoLabel => 'صيغة 360';

  @override
  String get stereoMono => 'أحادي';

  @override
  String get stereoTopBottom => '3D أعلى/أسفل';

  @override
  String get stereoLeftRight => '3D جنباً إلى جنب';

  @override
  String get thumbnail => 'الصورة المصغّرة';

  @override
  String get thumbnailAuto => 'إن لم تختر صورة، تُستخدم صورة YouTube.';

  @override
  String get featuredSwitch => 'مميز في الرئيسية';

  @override
  String get publishedSwitch => 'منشور';

  @override
  String get publishedHint => 'المسودات تظهر لك فقط';

  @override
  String get draft => 'مسودة';

  @override
  String get saved => 'تم الحفظ';

  @override
  String get deleted => 'تم الحذف';

  @override
  String get goLive => 'ابدأ البث';

  @override
  String get endLive => 'إنهاء البث';

  @override
  String goLiveConfirm(String title) {
    return 'بدء بث \"$title\" الآن؟';
  }

  @override
  String endLiveConfirm(String title) {
    return 'إنهاء \"$title\"؟ سيبقى متاحاً كإعادة.';
  }

  @override
  String get youAreLive => 'أنت على الهواء';

  @override
  String get notLive => 'لا يوجد بث حالياً';

  @override
  String get sendNotification => 'إرسال إشعار';

  @override
  String get notifTitle => 'العنوان';

  @override
  String get notifBody => 'الرسالة';

  @override
  String get notifDefaultTitle => '360HELM على الهواء الآن 🔴';

  @override
  String get notificationQueued => 'تم إرسال الإشعار لكل المستخدمين';

  @override
  String get send => 'إرسال';

  @override
  String get noCategoriesYet => 'أنشئ قسماً أولاً.';

  @override
  String get liveHowTo =>
      '1. ابدأ البث من Insta360 إلى YouTube Live بتقنية 360°.\n2. أنشئ هنا فيديو من نوع «بث مباشر» برابط YouTube.\n3. اضغط «ابدأ البث» ثم أرسل الإشعار.\n4. عند الانتهاء اضغط «إنهاء البث» — وسيصبح إعادة تلقائياً.';

  @override
  String get uploadFailed => 'فشل رفع الصورة';

  @override
  String get liveVideos => 'فيديوهات البث';

  @override
  String get noLiveVideos =>
      'لا توجد فيديوهات بث بعد. أنشئ واحداً من «المحتوى» بنوع «بث مباشر».';

  @override
  String get notificationsTitle => 'إشعارات البث';

  @override
  String get users => 'المستخدمين';

  @override
  String usersTotal(int count) {
    return '$count مستخدم';
  }

  @override
  String newThisWeek(int count) {
    return '$count جديد هذا الأسبوع';
  }

  @override
  String get filterAll => 'الكل';

  @override
  String get filterAdmins => 'الأدمن';

  @override
  String get filterViewers => 'المشاهدين';

  @override
  String get filterBlocked => 'موقوفين';

  @override
  String get searchUsers => 'ابحث بالاسم أو الإيميل أو الموبايل';

  @override
  String get owner => 'المالك';

  @override
  String get you => 'أنت';

  @override
  String joinedOn(String date) {
    return 'انضم $date';
  }

  @override
  String lastSignIn(String date) {
    return 'آخر دخول $date';
  }

  @override
  String get signInMethod => 'طريقة الدخول';

  @override
  String get role => 'الصلاحية';

  @override
  String get makeAdmin => 'اجعله أدمن';

  @override
  String get removeAdmin => 'اجعله مشاهد';

  @override
  String makeAdminConfirm(String name) {
    return 'منح $name صلاحية الأدمن الكاملة؟ سيتمكن من النشر والبث وإدارة المستخدمين.';
  }

  @override
  String removeAdminConfirm(String name) {
    return 'إرجاع $name إلى مشاهد؟';
  }

  @override
  String get block => 'إيقاف';

  @override
  String get unblock => 'إلغاء الإيقاف';

  @override
  String blockConfirm(String name) {
    return 'إيقاف $name؟ لن يتمكن من مشاهدة أي شيء حتى تلغي الإيقاف.';
  }

  @override
  String get ownerProtected => 'لا يمكن تغيير صلاحيات المالك.';

  @override
  String get cantChangeSelf => 'لا يمكنك إزالة صلاحية الأدمن عن نفسك.';

  @override
  String get demoteToBlock => 'اجعله مشاهداً أولاً لتتمكن من إيقافه.';

  @override
  String get roleUpdated => 'تم التحديث';

  @override
  String get noUsersFound => 'لا يوجد مستخدمون';

  @override
  String get blockedTitle => 'الحساب موقوف';

  @override
  String get blockedBody =>
      'تم إيقاف حسابك. إذا كنت تعتقد أن هذا خطأ، تواصل مع 360HELM.';

  @override
  String get quality => 'الجودة';

  @override
  String get qualityAuto => 'تلقائي';

  @override
  String get qualityAutoHint =>
      'أفضل جودة حسب سرعة الإنترنت، وتتغير تلقائياً لتجنب التقطيع';

  @override
  String get qualityYoutube =>
      'يختار YouTube أفضل جودة حسب سرعة الإنترنت تلقائياً.';

  @override
  String get qualityTooHigh => 'غير مدعومة على هذا الهاتف';

  @override
  String get reconnecting => 'جاري إعادة الاتصال…';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountTitle => 'حذف حسابك';

  @override
  String get deleteAccountIntro => 'سيتم حذف ما يلي نهائياً:';

  @override
  String get deleteItemProfile => 'ملفك الشخصي: الاسم والإيميل ورقم الموبايل';

  @override
  String get deleteItemPhoto => 'صورتك الشخصية';

  @override
  String get deleteItemLogin => 'حساب الدخول. لن تتمكن من الدخول به مرة أخرى';

  @override
  String get deleteIrreversible =>
      'لا يمكن التراجع عن ذلك. يمكنك إنشاء حساب جديد لاحقاً، لكن هذه البيانات لن تعود.';

  @override
  String get deleteReauthNote =>
      'للأمان، ستؤكد تسجيل دخولك مرة أخرى قبل حذف الحساب.';

  @override
  String get deleteConfirmCheck => 'أفهم أن الحذف نهائي';

  @override
  String get deleteAccountButton => 'احذف حسابي';

  @override
  String get accountDeleted => 'تم حذف حسابك';

  @override
  String get ownerCantDelete =>
      'هذا حساب المالك ولا يمكن حذفه من التطبيق. لإغلاقه، اجعل حساباً آخر هو المالك من Firebase أولاً.';

  @override
  String get confirmPasswordTitle => 'أكّد كلمة المرور';

  @override
  String confirmSmsTitle(String phone) {
    return 'أدخل الرمز المرسل إلى $phone';
  }

  @override
  String get confirm => 'تأكيد';

  @override
  String featuringWith(String names) {
    return 'مع $names';
  }

  @override
  String get featuringOptional => 'المشاركون (اختياري)';

  @override
  String get featuringHint => 'فنانون أو فرق أو أشخاص أو شركات في هذا الفيديو';

  @override
  String get addPeople => 'إضافة';

  @override
  String get newPerson => 'شخص أو جهة جديدة';

  @override
  String get editPerson => 'تعديل الشخص أو الجهة';

  @override
  String get peopleTab => 'أشخاص وجهات';

  @override
  String get personName => 'الاسم';

  @override
  String get personNameAr => 'الاسم بالعربي (اختياري)';

  @override
  String get personType => 'النوع';

  @override
  String get typeArtist => 'فنان';

  @override
  String get typeBand => 'فرقة';

  @override
  String get typePerson => 'شخص';

  @override
  String get typeCompany => 'شركة';

  @override
  String get photo => 'الصورة';

  @override
  String get noPeopleYet => 'لا يوجد أشخاص أو جهات بعد';

  @override
  String videosCount(int count) {
    return '$count فيديو';
  }

  @override
  String get artistsAndBrands => 'فنانون وجهات';

  @override
  String get selectPeople => 'من يظهر في هذا الفيديو؟';

  @override
  String get done => 'تم';

  @override
  String deletePersonConfirm(String name) {
    return 'حذف \"$name\"؟ سيتم إزالته من كل الفيديوهات.';
  }

  @override
  String get like => 'إعجاب';

  @override
  String get commentsLabel => 'التعليقات';

  @override
  String get share => 'مشاركة';

  @override
  String get saySomething => 'اكتب تعليقاً…';

  @override
  String get commentsOff => 'التعليقات متوقفة';

  @override
  String get noCommentsYet => 'لا توجد تعليقات بعد. كن الأول!';

  @override
  String get deleteComment => 'حذف التعليق';

  @override
  String get commentTooFast => 'تمهّل قليلاً…';

  @override
  String shareText(String title, String url) {
    return 'شاهد \"$title\" بتقنية 360° على 360HELM: $url';
  }

  @override
  String get allowComments => 'السماح بالتعليقات والدردشة المباشرة';

  @override
  String get scheduleFor => 'موعد البث';

  @override
  String get pickDateTime => 'حدد التاريخ والوقت (اختياري)';

  @override
  String get clearSchedule => 'مسح';

  @override
  String startsIn(String time) {
    return 'يبدأ خلال $time';
  }

  @override
  String get startingSoon => 'يبدأ قريباً';

  @override
  String get upcomingLive => 'بث قادم';

  @override
  String daysShort(int n) {
    return '$n ي';
  }

  @override
  String hoursShort(int n) {
    return '$n س';
  }

  @override
  String minutesShort(int n) {
    return '$n د';
  }

  @override
  String secondsShort(int n) {
    return '$n ث';
  }

  @override
  String get goLiveNotify => 'ابدأ البث وأرسل الإشعار';

  @override
  String goLiveNotifyConfirm(String title) {
    return 'بدء \"$title\" الآن وإرسال إشعار لكل المستخدمين؟';
  }

  @override
  String get liveAndNotified => 'أنت على الهواء، وتم إشعار الجميع';

  @override
  String get stats => 'الإحصائيات';

  @override
  String get totalViews => 'المشاهدات';

  @override
  String get totalLikes => 'الإعجابات';

  @override
  String get totalShares => 'المشاركات';

  @override
  String get peakViewers => 'أعلى مشاهدة متزامنة';

  @override
  String get topVideos => 'الأكثر مشاهدة';

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get termsOfUse => 'شروط الاستخدام';

  @override
  String get legalNotice =>
      'بالمتابعة، أنت توافق على شروط الاستخدام وسياسة الخصوصية.';

  @override
  String get about => 'حول';

  @override
  String get linkCopied => 'تم نسخ الرابط. الصقه في أي مكان للمشاركة';

  @override
  String get copyLink => 'نسخ الرابط';

  @override
  String get shareThisVideo => 'شارك هذا الفيديو';

  @override
  String get changePhoto => 'الصورة الشخصية';

  @override
  String get takePhoto => 'التقط صورة';

  @override
  String get chooseFromGallery => 'اختر من المعرض';

  @override
  String get removePhoto => 'إزالة الصورة';

  @override
  String get cameraUnavailable =>
      'تعذّر فتح الكاميرا. تأكد من إذن الكاميرا للتطبيق في الإعدادات.';
}
