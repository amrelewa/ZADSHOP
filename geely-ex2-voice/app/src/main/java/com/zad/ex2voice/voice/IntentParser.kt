package com.zad.ex2voice.voice

/** Egyptian-Arabic (+ a little English) voice commands → intents. */
object IntentParser {

    sealed class Intent {
        data class Greet(val name: String) : Intent()
        data class SetTemp(val c: Float) : Intent()
        object TempUp : Intent()
        object TempDown : Intent()
        object FanUp : Intent()
        object FanDown : Intent()
        data class Climate(val on: Boolean) : Intent()
        data class Ac(val on: Boolean) : Intent()
        data class Recirc(val on: Boolean) : Intent()
        /** which = null → all windows; else "driver" / "passenger" / "rear". */
        data class Windows(val open: Boolean, val which: String?) : Intent()
        data class Doors(val lock: Boolean) : Intent()
        object Trunk : Intent()
        data class Wifi(val on: Boolean) : Intent()
        data class WifiConnect(val name: String) : Intent()
        object Status : Intent()
        data class Unknown(val text: String) : Intent()
    }

    /** Spelled-out numbers used for temperatures (Egyptian forms, normalized). */
    private val numberWords = listOf(
        "سبعتاشر" to 17, "تمنتاشر" to 18, "تمانتاشر" to 18, "تسعتاشر" to 19, "عشرين" to 20,
        "واحد وعشرين" to 21, "اتنين وعشرين" to 22, "اثنين وعشرين" to 22, "تلاته وعشرين" to 23, "ثلاثه وعشرين" to 23,
        "اربعه وعشرين" to 24, "خمسه وعشرين" to 25, "سته وعشرين" to 26, "سبعه وعشرين" to 27,
        "تمانيه وعشرين" to 28, "ثمانيه وعشرين" to 28, "تسعه وعشرين" to 29, "تلاتين" to 30, "ثلاثين" to 30,
        "واحد وتلاتين" to 31, "اتنين وتلاتين" to 32,
        // MSA forms (what Vosk tends to output), already normalized (ة→ه)
        "سبعه عشر" to 17, "ثمانيه عشر" to 18, "تسعه عشر" to 19, "عشرون" to 20, "واحد وعشرون" to 21,
        "اثنان وعشرون" to 22, "اثنين وعشرون" to 22, "ثلاثه وعشرون" to 23, "اربعه وعشرون" to 24,
        "خمسه وعشرون" to 25, "سته وعشرون" to 26, "سبعه وعشرون" to 27, "ثمانيه وعشرون" to 28,
        "تسعه وعشرون" to 29, "ثلاثون" to 30, "واحد وثلاثون" to 31, "اثنان وثلاثون" to 32,
    ).sortedByDescending { it.first.length }

    fun normalize(s: String): String {
        var t = s.lowercase()
            .replace(Regex("[\\u064B-\\u0652\\u0640]"), "")   // diacritics + tatweel
            .replace('أ', 'ا').replace('إ', 'ا').replace('آ', 'ا')
            .replace('ة', 'ه').replace('ى', 'ي')
        t = t.map { ch -> if (ch in '٠'..'٩') '0' + (ch - '٠') else ch }.joinToString("")
        for ((w, n) in numberWords) t = t.replace(w, n.toString())
        return t.replace(Regex("\\s+"), " ").trim()
    }

    private fun has(t: String, vararg words: String) = words.any { t.contains(it) }

    fun parse(raw: String): Intent {
        val t = normalize(raw)

        // status (before greeting so "قولي البطاريه كام" isn't a greeting)
        if (has(t, "البطاريه كام", "الشحن كام", "فاضل كام", "باقي كام", "المسافه كام")) return Intent.Status

        // greeting: "قول اهلا وسهلا يا سهي" / "رحب بحسن" / "سلم علي منى"
        // (Java's \b doesn't work with Arabic letters, so word starts use (?:^|\s))
        Regex("(?:قول|قولي|رحب|سلم).*?(?:(?:^|\\s)يا\\s+|(?:^|\\s)ب|علي\\s+)([^\\s،,.!؟]+)").find(t)?.let {
            val name = it.groupValues[1].removePrefix("ـ")
            if (name.isNotBlank() && name !in setOf("الناس", "كل")) return Intent.Greet(raw.restoreName(name))
        }
        val yaName = Regex("(?:^|\\s)يا\\s+([^\\s،,.!؟]+)")
        if (has(t, "اهلا") && yaName.containsMatchIn(t)) {
            val name = yaName.find(t)!!.groupValues[1]
            return Intent.Greet(raw.restoreName(name))
        }

        // wifi
        if (has(t, "واي فاي", "وايفاي", "wifi", "wi-fi", "النت")) {
            Regex("(?:وصلني|وصل|اتصل|connect)\\s*(?:ب|بال|على|علي|to)?\\s*([^\\s]+.*)$").find(t)?.let { m ->
                val name = m.groupValues[1].replace(Regex("^(واي ?فاي|wifi|شبكه|الشبكه)\\s*"), "").trim()
                if (name.isNotBlank()) return Intent.WifiConnect(name)
            }
            if (has(t, "اقفل", "طفي", "وقف", "off")) return Intent.Wifi(false)
            return Intent.Wifi(true)
        }
        Regex("(?:وصلني|اتصل)\\s*(?:ب|بال|على|علي)\\s*(?:الهوت ?سبوت|هوت ?سبوت|شبكه)?\\s*(.+)$").find(t)?.let { m ->
            val name = m.groupValues[1].trim()
            if (name.isNotBlank()) return Intent.WifiConnect(name)
        }

        // trunk
        if (has(t, "الشنطه", "شنطه", "trunk")) return Intent.Trunk

        // doors / car lock
        if (has(t, "العربيه", "الابواب", "الباب", "الكالون")) {
            if (has(t, "اقفل", "قفل", "lock")) return Intent.Doors(true)
            if (has(t, "افتح", "فتح", "unlock")) return Intent.Doors(false)
        }

        // windows
        if (has(t, "ازاز", "الازاز", "قزاز", "شباك", "شبابيك", "نافذه", "نوافذ", "زجاج", "window")) {
            val which = when {
                has(t, "السواق", "جنبي انا", "بتاعي") -> "driver"
                has(t, "جنبي", "الراكب", "اللي جنبي") -> "passenger"
                has(t, "ورا", "الخلفي") -> "rear"
                else -> null
            }
            if (has(t, "اقفل", "طلع", "قفل", "close")) return Intent.Windows(false, which)
            if (has(t, "افتح", "نزل", "open")) return Intent.Windows(true, which)
        }

        // recirculation
        if (has(t, "تدوير", "التدوير", "recirc")) return Intent.Recirc(!has(t, "اقفل", "طفي", "وقف", "off"))

        // compressor
        if (Regex("\\ba/?c\\b|الكمبروسر|الايه سي|اي سي").containsMatchIn(t)) {
            return Intent.Ac(!has(t, "اقفل", "طفي", "وقف", "off"))
        }

        // temperature number
        val number = Regex("\\b(1[6-9]|2\\d|3[0-2])(?:[.,](5))?\\b").find(t)
        if (number != null && has(t, "حراره", "درجه", "خلي", "خليها", "اظبط", "تكييف", "temp")) {
            val c = number.groupValues[1].toFloat() + if (number.groupValues[2].isNotEmpty()) 0.5f else 0f
            return Intent.SetTemp(c)
        }
        if (has(t, "دفي", "سخن", "دفيني", "حر شويه")) return Intent.TempUp
        if (has(t, "حرانه", "حران", "برد", "بردني", "ساقعه شويه")) return Intent.TempDown
        if (has(t, "الحراره") && has(t, "علي", "زود")) return Intent.TempUp
        if (has(t, "الحراره") && has(t, "وطي", "قلل", "نزل")) return Intent.TempDown

        // climate / fan
        if (has(t, "تكييف", "التكيف", "مروحه", "المروحه", "الهوا", "ac")) {
            if (has(t, "علي", "زود", "اعلي")) return Intent.FanUp
            if (has(t, "وطي", "قلل", "هدي")) return Intent.FanDown
            if (has(t, "اقفل", "طفي", "وقف")) return Intent.Climate(false)
            if (has(t, "شغل", "افتح", "ولع")) return Intent.Climate(true)
        }
        return Intent.Unknown(raw)
    }

    /** Take the name as originally spoken (keeps diacritics/spelling) when possible. */
    private fun String.restoreName(normalizedName: String): String {
        val words = this.split(Regex("\\s+"))
        return words.firstOrNull { normalize(it).removePrefix("ب") == normalizedName || normalize(it) == normalizedName }
            ?.removePrefix("ب")?.trim('،', ',', '.', '!', '؟') ?: normalizedName
    }

    /** Female if the name ends like a feminine name (ى/ة/ا/اء) or is a known female name. */
    fun isFemale(name: String): Boolean {
        val n = name.replace(Regex("[\\u064B-\\u0652]"), "")
        val known = setOf("سهى", "منى", "ماما", "هدى", "مريم", "نور")
        val knownMale = setOf("حسن", "مصطفى", "يحيى", "موسى", "عيسى", "مرتضى", "مجتبى")
        if (n in knownMale) return false
        if (n in known) return true
        return Regex("[ىةاء]$").containsMatchIn(n)
    }
}
