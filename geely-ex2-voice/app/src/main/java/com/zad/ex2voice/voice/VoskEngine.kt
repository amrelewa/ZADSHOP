package com.zad.ex2voice.voice

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import org.json.JSONObject
import org.vosk.LibVosk
import org.vosk.LogLevel
import org.vosk.Model
import org.vosk.Recognizer
import org.vosk.android.RecognitionListener
import org.vosk.android.SpeechService
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.zip.ZipInputStream

/**
 * Offline Arabic speech recognition (Vosk). Used when the head unit has no system
 * SpeechRecognizer (no Google). The model (~300 MB) is downloaded once from the ⚙️ menu,
 * or can be copied to /sdcard/EX2Voice/vosk-ar/.
 */
class VoskEngine(context: Context, val lang: String = "ar") {

    interface Listener {
        fun onListening(active: Boolean)
        fun onPartial(text: String)
        fun onHeard(text: String)
        fun onError(message: String)
        fun onLevel(level: Float) {}
    }

    private val ctx = context.applicationContext
    private val main = Handler(Looper.getMainLooper())
    private var model: Model? = null
    private var service: SpeechService? = null
    @Volatile var downloading = false
        private set

    private val internalDir = File(ctx.filesDir, "vosk-$lang")
    private val sdcardDir = File("/sdcard/EX2Voice/vosk-$lang")

    /** A model folder is valid when it contains "am" and "conf". */
    private fun valid(d: File) = File(d, "am").isDirectory && File(d, "conf").isDirectory

    val modelDir: File? get() = when {
        valid(sdcardDir) -> sdcardDir
        valid(internalDir) -> internalDir
        else -> null
    }

    val hasModel: Boolean get() = modelDir != null

    init {
        try { LibVosk.setLogLevel(LogLevel.WARNINGS) } catch (_: Throwable) {}
    }

    /** Downloads and unzips the Arabic model. [progress] gets 0..100 on the main thread. */
    fun download(progress: (Int) -> Unit, done: (Boolean, String) -> Unit) {
        if (downloading) return
        downloading = true
        Thread {
            var ok = false
            var msg: String
            val zip = File(ctx.cacheDir, "vosk-$lang.zip")
            try {
                val conn = URL(if (lang == "en") MODEL_URL_EN else MODEL_URL).openConnection() as HttpURLConnection
                conn.connectTimeout = 15000
                conn.readTimeout = 30000
                val total = conn.contentLengthLong
                conn.inputStream.use { input ->
                    FileOutputStream(zip).use { out ->
                        val buf = ByteArray(1 shl 16)
                        var read = 0L
                        var last = -1
                        while (true) {
                            val n = input.read(buf)
                            if (n < 0) break
                            out.write(buf, 0, n)
                            read += n
                            if (total > 0) {
                                val p = (read * 90 / total).toInt()
                                if (p != last) { last = p; main.post { progress(p) } }
                            }
                        }
                    }
                }
                val tmp = File(ctx.filesDir, "vosk-$lang.tmp")
                tmp.deleteRecursively()
                ZipInputStream(zip.inputStream().buffered()).use { zin ->
                    while (true) {
                        val e = zin.nextEntry ?: break
                        // Strip the top folder (vosk-model-ar-…/) from every path.
                        val rel = e.name.substringAfter('/', "")
                        if (rel.isEmpty() || rel.contains("..")) continue
                        val f = File(tmp, rel)
                        if (e.isDirectory) f.mkdirs() else {
                            f.parentFile?.mkdirs()
                            FileOutputStream(f).use { zin.copyTo(it) }
                        }
                    }
                }
                internalDir.deleteRecursively()
                ok = tmp.renameTo(internalDir) && valid(internalDir)
                msg = if (ok) "اتنزّل موديل الصوت ✓" else "الموديل اتنزّل بس شكله مش سليم"
            } catch (t: Throwable) {
                Log.w(TAG, "download: $t")
                msg = "التنزيل فشل: ${t.javaClass.simpleName}"
            } finally {
                zip.delete()
                downloading = false
            }
            main.post { progress(100); done(ok, msg) }
        }.start()
    }

    /** Command words for a grammar-restricted second recognizer (much more accurate for commands). */
    private val grammar: String by lazy {
        if (lang == "en") return@lazy org.json.JSONArray(listOf(
            "turn", "on", "off", "the", "a", "c", "ac", "air", "conditioning", "climate", "fan", "up", "down",
            "increase", "decrease", "set", "temperature", "to", "degrees", "warmer", "colder", "hotter", "cooler",
            "open", "close", "window", "windows", "all", "driver", "passenger", "rear", "recirculation",
            "wifi", "wi", "fi", "connect", "battery", "range", "how", "much", "trunk",
            "say", "hello", "hi", "welcome", "greet",
            "sixteen", "seventeen", "eighteen", "nineteen", "twenty", "thirty", "one", "two", "three", "four",
            "five", "six", "seven", "eight", "nine", "ten", "forty", "fifty", "sixty", "seventy", "eighty",
            "ninety", "hundred", "percent", "half", "halfway", "quarter", "little", "bit", "slightly", "[unk]",
        )).toString()
        val words = listOf(
            "شغل", "شغّل", "اقفل", "افتح", "طفي", "وقف", "علي", "زود", "وطي", "قلل", "خلي", "خليها", "اجعل",
            "التكييف", "تكييف", "المكيف", "المروحه", "المروحة", "الهوا", "الهواء", "الحراره", "الحرارة", "درجه", "درجة",
            "التدوير", "تدوير", "الازاز", "الزجاج", "النافذه", "النافذة", "الشباك", "الشبابيك", "كل",
            "الواي", "فاي", "النت", "البطاريه", "البطارية", "كام", "فاضل", "الشنطه", "الشنطة",
            "قول", "اهلا", "أهلا", "وسهلا", "يا", "رحب", "دفي", "برد", "حران",
            "واحد", "اثنين", "اتنين", "ثلاثه", "تلاته", "اربعه", "خمسه", "سته", "سبعه", "ثمانيه", "تمانيه", "تسعه",
            "عشر", "عشره", "عشرين", "عشرون", "ثلاثين", "تلاتين", "ثلاثون", "و",
            "سبعتاشر", "تمنتاشر", "تسعتاشر", "[unk]",
        )
        org.json.JSONArray(words).toString()
    }

    private val sourcePrefs = ctx.getSharedPreferences("ex2voice", Context.MODE_PRIVATE)
    private val sources = listOf(
        android.media.MediaRecorder.AudioSource.VOICE_RECOGNITION to "VOICE_RECOGNITION",
        android.media.MediaRecorder.AudioSource.MIC to "MIC",
        android.media.MediaRecorder.AudioSource.VOICE_COMMUNICATION to "VOICE_COMMUNICATION",
        android.media.MediaRecorder.AudioSource.CAMCORDER to "CAMCORDER",
    )
    val sourceName: String get() = sources[sourcePrefs.getInt("src", 0) % sources.size].second

    /** Cycle the microphone source (head units sometimes route the cabin mic differently). */
    fun nextSource(): String {
        val i = (sourcePrefs.getInt("src", 0) + 1) % sources.size
        sourcePrefs.edit().putInt("src", i).apply()
        return sources[i].second
    }

    @Volatile private var running = false

    /**
     * Listens once (up to [timeoutMs]): records from the chosen mic, runs a free-form and a
     * command-grammar recognizer on the same audio, and reports the better text.
     */
    fun listen(listener: Listener, timeoutMs: Int = 7000) {
        val dir = modelDir ?: run { listener.onError("لازم تنزّل موديل الصوت الأول من ⚙️"); return }
        stop()
        running = true
        listener.onListening(true)
        Thread {
            var record: android.media.AudioRecord? = null
            try {
                val m = model ?: Model(dir.absolutePath).also { model = it }
                val free = Recognizer(m, 16000f)
                val cmd = try { Recognizer(m, 16000f, grammar) } catch (t: Throwable) { null }
                val minBuf = android.media.AudioRecord.getMinBufferSize(16000,
                    android.media.AudioFormat.CHANNEL_IN_MONO, android.media.AudioFormat.ENCODING_PCM_16BIT)
                val (src, _) = sources[sourcePrefs.getInt("src", 0) % sources.size]
                record = android.media.AudioRecord(src, 16000, android.media.AudioFormat.CHANNEL_IN_MONO,
                    android.media.AudioFormat.ENCODING_PCM_16BIT, maxOf(minBuf, 8000) * 2)
                if (record.state != android.media.AudioRecord.STATE_INITIALIZED) throw IllegalStateException("mic $sourceName")
                record.startRecording()
                val buf = ShortArray(1600)              // 100 ms
                val start = System.currentTimeMillis()
                var heardSpeech = false
                var lastPartial = ""
                while (running && System.currentTimeMillis() - start < timeoutMs) {
                    val n = record.read(buf, 0, buf.size)
                    if (n <= 0) continue
                    var sum = 0.0
                    for (i in 0 until n) sum += buf[i] * buf[i].toDouble()
                    val level = (Math.sqrt(sum / n) / 3000.0).toFloat().coerceIn(0f, 1f)
                    main.post { listener.onLevel(level) }
                    val endFree = free.acceptWaveForm(buf, n)
                    cmd?.acceptWaveForm(buf, n)
                    val partial = field(free.partialResult, "partial")
                    if (partial.isNotBlank()) {
                        heardSpeech = true
                        if (partial != lastPartial) { lastPartial = partial; main.post { listener.onPartial(partial) } }
                    }
                    if (endFree && heardSpeech) break     // end of utterance
                }
                val freeText = field(free.finalResult, "text")
                val cmdText = cmd?.let { field(it.finalResult, "text").replace("[unk]", "").trim() } ?: ""
                // Prefer the grammar result when it is a recognised command; names need the free-form one.
                val chosen = when {
                    cmdText.isNotBlank() && IntentParser.parse(cmdText) !is IntentParser.Intent.Unknown &&
                        IntentParser.parse(freeText) is IntentParser.Intent.Unknown -> cmdText
                    freeText.isNotBlank() -> freeText
                    else -> cmdText
                }
                main.post {
                    listener.onListening(false)
                    if (chosen.isBlank()) listener.onError("ما سمعتش حاجة واضحة — قرّب وقول الأمر تاني") else listener.onHeard(chosen)
                }
            } catch (t: Throwable) {
                Log.w(TAG, "listen: $t")
                main.post { listener.onListening(false); listener.onError("مشكلة في المايك/الموديل: ${t.message ?: t.javaClass.simpleName}") }
            } finally {
                try { record?.stop(); record?.release() } catch (_: Throwable) {}
                running = false
            }
        }.start()
    }

    fun stop() {
        running = false
        try { service?.stop(); service?.shutdown() } catch (_: Throwable) {}
        service = null
    }

    private fun field(json: String?, key: String): String =
        try { JSONObject(json ?: "{}").optString(key, "") } catch (_: Throwable) { "" }

    companion object {
        const val TAG = "EX2Vosk"
        /** Arabic model (MGB2 broadcast data — covers MSA and dialects). */
        const val MODEL_URL = "https://alphacephei.com/vosk/models/vosk-model-ar-mgb2-0.4.zip"
        /** Small US-English model (~40 MB) — usually much more accurate than the Arabic one. */
        const val MODEL_URL_EN = "https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip"
    }
}
