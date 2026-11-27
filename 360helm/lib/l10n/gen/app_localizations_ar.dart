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
}
