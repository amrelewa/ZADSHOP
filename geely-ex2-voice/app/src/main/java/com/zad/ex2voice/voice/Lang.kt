package com.zad.ex2voice.voice

import android.content.Context

/**
 * App language (Arabic / English). The UI helpers translate exact Arabic strings through [EN];
 * sentences with variables use [tr] with both versions written in place.
 */
object Lang {
    @Volatile var en = false
        private set

    fun load(ctx: Context) {
        en = ctx.getSharedPreferences("ex2ui", Context.MODE_PRIVATE).getString("lang", "ar") == "en"
    }

    fun set(ctx: Context, english: Boolean) {
        en = english
        ctx.getSharedPreferences("ex2ui", Context.MODE_PRIVATE).edit().putString("lang", if (english) "en" else "ar").apply()
    }

    /** Pick by language. */
    fun tr(ar: String, en: String) = if (this.en) en else ar

    /** Translate an exact Arabic UI string (unknown strings are returned unchanged). */
    fun t(s: String): String = if (en) EN[s] ?: s else s

    private val EN = mapOf(
        // cards
        "البطارية · المسافة المتبقية" to "Battery · Range",
        " كم" to " km",
        "الحرارة برّه" to "Outside",
        "الأبواب" to "Doors",
        "مقفولة" to "Locked",
        "مفتوحة" to "Unlocked",
        "الإزاز" to "Windows",
        "فيه إزاز مفتوح" to "A window is open",
        "كله مقفول" to "All closed",
        "الكل ▾" to "All ▾",
        "السواق" to "Driver",
        "الراكب" to "Passenger",
        "ورا ش" to "Rear L",
        "ورا ي" to "Rear R",
        "قدّام شمال" to "front left",
        "قدّام يمين" to "front right",
        "ورا شمال" to "rear left",
        "ورا يمين" to "rear right",
        "مقفول" to "Closed",
        "التكييف" to "Climate",
        "شغّال" to "On",
        "بارد" to "Cold",
        "سخن" to "Hot",
        "سرعة المروحة" to "Fan speed",
        "❄  A/C" to "❄  A/C",
        "⟲  تدوير الهوا" to "⟲  Recirculation",
        "مشمس" to "Sunny",
        "غيوم" to "Cloudy",
        "مطر" to "Rain",
        "ليل" to "Night",
        "صباح الخير" to "Good morning",
        "مساء الخير" to "Good evening",
        "واي فاي مقفول" to "Wi-Fi off",
        "واي فاي · مش متوصل" to "Wi-Fi · not connected",
        // sheets
        "الواي فاي" to "Wi-Fi",
        "الواي فاي شغّال ✓" to "Wi-Fi on ✓",
        "الواي فاي مقفول" to "Wi-Fi off",
        "⟳  دوّر تاني" to "⟳  Scan again",
        "بدوّر على شبكات…" to "Scanning for networks…",
        "متوصل ✓" to "Connected ✓",
        "محفوظة" to "Saved",
        "الباسورد" to "Password",
        "رجوع" to "Back",
        "اتصل" to "Connect",
        "لأ" to "No",
        "أيوه" to "Yes",
        "اقفل الكل" to "Close all",
        "افتح الكل" to "Open all",
        "افتح" to "Open",
        "اقفل" to "Close",
        "رحّب بحد ركب معاك" to "Greet a passenger",
        "اكتب الاسم…" to "Type the name…",
        "رحّب" to "Greet",
        "أو دوس زرار الكلام في الدريكسيون وقول: «قول أهلاً وسهلاً يا …»" to "Or press the steering-wheel voice button and say: \"say hello to …\"",
        "تفعّل التحكم في العربية لحد ما تقفل التطبيق؟" to "Enable car control until the app is closed?",
        // menu
        "التحكم والسجل (صيانة)" to "Control & log (maintenance)",
        "إيقاف التحكم" to "Disable control",
        "تفعيل التحكم" to "Enable control",
        "غيّر الجو (تجربة)" to "Change weather (demo)",
        "اختبار الصوت (زي زرار الدريكسيون)" to "Test voice (like the wheel button)",
        "حالة الصوت" to "Voice status",
        "حالة الأفاتار / إعادة تجربة الـ3D" to "Avatar status / retry 3D",
        "تنزيل موديل الصوت (حوالي 300 ميجا)" to "Download Arabic voice model (~300 MB)",
        // bubble / replies
        "سامعك… اتكلم" to "Listening… speak",
        "حاضر، شغّلت التكييف." to "Okay, climate on.",
        "حاضر، قفلت التكييف." to "Okay, climate off.",
        "شغّلت الـA/C." to "A/C on.",
        "قفلت الـA/C." to "A/C off.",
        "شغّلت تدوير الهوا." to "Recirculation on.",
        "قفلت تدوير الهوا." to "Recirculation off.",
        "حاضر، بفتح الإزاز." to "Opening the windows.",
        "حاضر، بقفل الإزاز." to "Closing the windows.",
        "مش هينفع أفتح الشنطة والعربية مش راكنة." to "I can't open the trunk unless the car is parked.",
        "حاضر، فتحت الشنطة." to "Trunk opened.",
        "فتحت الواي فاي." to "Wi-Fi on.",
        "قفلت الواي فاي." to "Wi-Fi off.",
        "مش قادر أقرا البطارية دلوقتي." to "I can't read the battery right now.",
        "التنزيل شغّال بالفعل…" to "Already downloading…",
        "لازم تكون متوصل بالواي فاي عشان أنزّل موديل الصوت." to "Connect to Wi-Fi first to download the voice model.",
        "بنزّل موديل الصوت… ده هياخد شوية." to "Downloading the voice model… this takes a while.",
        "مش هينفع دلوقتي — اركن الأول وحط على P." to "Not now — park and shift to P first.",
        "الأبواب والشنطة" to "Doors & trunk",
        "افتح الشنطة" to "Open trunk",
        "تفتح الشنطة؟" to "Open the trunk?",
    )
}
