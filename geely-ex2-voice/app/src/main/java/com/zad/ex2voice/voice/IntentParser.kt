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
        data class Windows(val open: Boolean, val which: String?, val pct: Int? = null) : Intent()
        data class Doors(val lock: Boolean) : Intent()
        object Trunk : Intent()
        data class Wifi(val on: Boolean) : Intent()
        data class WifiConnect(val name: String) : Intent()
        object Status : Intent()
        /** "play X on YouTube / Anghami / Spotify" */
        data class PlayMedia(val query: String, val site: String) : Intent()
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
        val latin = raw.count { it in 'a'..'z' || it in 'A'..'Z' }
        val arabic = raw.count { it in '\u0600'..'\u06FF' }
        if (latin > arabic) return parseEnglish(raw)
        val t = normalize(raw)
        // "شغل عمرو دياب على يوتيوب" / "شغلي اغنيه … على انغامي"
        Regex("^(?:شغل|شغلي|شغللي|حط)\\s+(?:اغنيه|اغاني)?\\s*(.+?)\\s+(?:على|علي|ع|من)\\s+(يوتيوب|اليوتيوب|انغامي|سبوتيفاي)$").find(t)?.let { m ->
            val site = when { m.groupValues[2].contains("يوتيوب") -> "youtube"; m.groupValues[2].contains("انغامي") -> "anghami"; else -> "spotify" }
            return Intent.PlayMedia(m.groupValues[1].trim(), site)
        }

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
            val pct = arPercent(t)
            if (has(t, "اقفل", "طلع", "قفل", "close")) return Intent.Windows(false, which, pct)
            if (has(t, "افتح", "نزل", "open")) return Intent.Windows(true, which, pct)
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

    private val enTens = mapOf(
        "ten" to 10, "twenty" to 20, "thirty" to 30, "forty" to 40, "fifty" to 50,
        "sixty" to 60, "seventy" to 70, "eighty" to 80, "ninety" to 90,
    )
    private val enTeens = mapOf("fifteen" to 15, "eleven" to 11, "twelve" to 12, "thirteen" to 13,
        "fourteen" to 14, "sixteen" to 16, "seventeen" to 17, "eighteen" to 18, "nineteen" to 19)
    private val enOnes = mapOf("one" to 1, "two" to 2, "three" to 3, "four" to 4, "five" to 5,
        "six" to 6, "seven" to 7, "eight" to 8, "nine" to 9)

    /** Window opening in %: "fifty percent", "to 30", "halfway", "a little", "a quarter". */
    fun enPercent(t: String): Int? {
        Regex("\\b(\\d{1,3})\\s*(?:%|percent)?").findAll(t).map { it.groupValues[1].toInt() }
            .firstOrNull { it in 0..100 }?.let { return it }
        when {
            Regex("\\bhalf(way)?\\b").containsMatchIn(t) -> return 50
            Regex("\\bquarter\\b").containsMatchIn(t) -> return 25
            Regex("\\b(a little|a bit|slightly)\\b").containsMatchIn(t) -> return 20
            Regex("\\b(a hundred|one hundred|hundred)\\b").containsMatchIn(t) -> return 100
        }
        val w = t.split(Regex("[^a-z]+")).filter { it.isNotBlank() }
        for (i in w.indices) {
            enTeens[w[i]]?.let { return it }
            enTens[w[i]]?.let { tens ->
                val ones = w.getOrNull(i + 1)?.let { enOnes[it] } ?: 0
                return tens + ones
            }
        }
        return null
    }

    private val arTens = listOf(
        "عشره" to 10, "عشرين" to 20, "تلاتين" to 30, "ثلاثين" to 30, "اربعين" to 40, "خمسين" to 50,
        "ستين" to 60, "سبعين" to 70, "تمانين" to 80, "ثمانين" to 80, "تسعين" to 90, "ميه" to 100, "مئه" to 100,
    )

    /** Window opening in % from (normalized) Arabic: digits, tens words, نص / ربع / شويه. */
    fun arPercent(t: String): Int? {
        Regex("(\\d{1,3})").findAll(t).map { it.groupValues[1].toInt() }.firstOrNull { it in 0..100 }?.let { return it }
        for ((w, n) in arTens) if (t.contains(w)) return n
        return when {
            t.contains("نص") || t.contains("نصف") -> 50
            t.contains("ربع") -> 25
            t.contains("شويه") || t.contains("شوي") -> 20
            else -> null
        }
    }

    private val enNumbers = mapOf(
        "sixteen" to 16, "seventeen" to 17, "eighteen" to 18, "nineteen" to 19, "twenty" to 20, "thirty" to 30,
        "one" to 1, "two" to 2, "three" to 3, "four" to 4, "five" to 5, "six" to 6, "seven" to 7, "eight" to 8, "nine" to 9,
    )

    /** "twenty two" → 22, "eighteen" → 18, "22" → 22 (16..32 only). */
    private fun enTemp(t: String): Float? {
        Regex("\\b(1[6-9]|2\\d|3[0-2])(?:\\.(5))?\\b").find(t)?.let {
            return it.groupValues[1].toFloat() + if (it.groupValues[2].isNotEmpty()) 0.5f else 0f
        }
        val w = t.split(Regex("[^a-z]+")).filter { it.isNotBlank() }
        for (i in w.indices) {
            val n = enNumbers[w[i]] ?: continue
            if (n == 20 || n == 30) {
                val next = w.getOrNull(i + 1)?.let { enNumbers[it] }
                val v = if (next != null && next < 10) n + next else n
                if (v in 16..32) return v.toFloat()
            } else if (n in 16..19) return n.toFloat()
        }
        return null
    }

    fun parseEnglish(raw: String): Intent {
        val t = raw.lowercase().replace("a/c", "ac").replace("a c ", "ac ").replace("wi-fi", "wifi").replace("wi fi", "wifi")
        Regex("^(?:please )?play (.+?)(?: on (youtube|anghami|spotify|soundcloud))?$").find(t.trim())?.let { m ->
            val q = m.groupValues[1].trim()
            if (q.isNotBlank() && q !in setOf("music", "next", "previous")) return Intent.PlayMedia(q, m.groupValues[2].ifBlank { "youtube" })
        }
        fun has(vararg w: String) = w.any { Regex("\\b" + Regex.escape(it) + "\\b").containsMatchIn(t) }
        val off = has("off", "stop", "disable")

        Regex("\\b(?:say hello to|say hi to|hello|hi|welcome|greet)\\s+([a-z]+)").find(t)?.let {
            val name = it.groupValues[1]
            if (name !in setOf("the", "to", "my", "everyone")) return Intent.Greet(name.replaceFirstChar { c -> c.uppercase() })
        }
        if (has("battery", "range") || t.contains("how much")) return Intent.Status
        if (has("wifi")) {
            Regex("connect (?:to )?(?:the )?(?:wifi )?(.+)$").find(t)?.let { m ->
                val name = m.groupValues[1].replace(Regex("^(wifi|network|hotspot)\\s*"), "").trim()
                if (name.isNotBlank() && name != "wifi") return Intent.WifiConnect(name)
            }
            return Intent.Wifi(!off)
        }
        Regex("connect (?:to )?(?:my )?(?:hotspot |network )?(.+)$").find(t)?.let { return Intent.WifiConnect(it.groupValues[1].trim()) }
        if (has("trunk", "boot")) return Intent.Trunk
        if (has("door", "doors", "car") && has("lock", "unlock")) return Intent.Doors(has("lock") && !has("unlock"))
        if (has("window", "windows")) {
            val which = when { has("driver") -> "driver"; has("passenger") -> "passenger"; has("rear", "back") -> "rear"; else -> null }
            val pct = enPercent(t)
            if (has("close", "up")) return Intent.Windows(false, which, pct)
            if (has("open", "down")) return Intent.Windows(true, which, pct)
        }
        if (has("recirculation", "recirculate", "recirc")) return Intent.Recirc(!off)
        if (has("compressor")) return Intent.Ac(!off)
        enTemp(t)?.let { c -> if (has("temperature", "temp", "degrees", "set", "make", "climate")) return Intent.SetTemp(c) }
        if (has("warmer", "hotter") || (has("temperature") && has("up", "increase", "raise"))) return Intent.TempUp
        if (has("colder", "cooler") || (has("temperature") && has("down", "decrease", "lower"))) return Intent.TempDown
        if (has("fan", "climate", "air", "conditioning", "ac")) {
            if (has("up", "increase", "higher", "more", "stronger")) return Intent.FanUp
            if (has("down", "decrease", "lower", "less", "weaker")) return Intent.FanDown
            if (off) return Intent.Climate(false)
            if (has("on", "start")) return Intent.Climate(true)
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
