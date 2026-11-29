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
class VoskEngine(context: Context) {

    interface Listener {
        fun onListening(active: Boolean)
        fun onPartial(text: String)
        fun onHeard(text: String)
        fun onError(message: String)
    }

    private val ctx = context.applicationContext
    private val main = Handler(Looper.getMainLooper())
    private var model: Model? = null
    private var service: SpeechService? = null
    @Volatile var downloading = false
        private set

    private val internalDir = File(ctx.filesDir, "vosk-ar")
    private val sdcardDir = File("/sdcard/EX2Voice/vosk-ar")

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
            val zip = File(ctx.cacheDir, "vosk-ar.zip")
            try {
                val conn = URL(MODEL_URL).openConnection() as HttpURLConnection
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
                val tmp = File(ctx.filesDir, "vosk-ar.tmp")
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

    /** Listens once (up to [timeoutMs]) and reports the final text. */
    fun listen(listener: Listener, timeoutMs: Int = 7000) {
        val dir = modelDir ?: run { listener.onError("لازم تنزّل موديل الصوت الأول من ⚙️"); return }
        stop()
        listener.onListening(true)
        Thread {
            try {
                val m = model ?: Model(dir.absolutePath).also { model = it }
                val rec = Recognizer(m, 16000f)
                val s = SpeechService(rec, 16000f)
                service = s
                var delivered = false
                s.startListening(object : RecognitionListener {
                    override fun onPartialResult(hypothesis: String?) {
                        val t = field(hypothesis, "partial")
                        if (t.isNotBlank()) main.post { listener.onPartial(t) }
                    }
                    override fun onResult(hypothesis: String?) {
                        val t = field(hypothesis, "text")
                        if (t.isNotBlank() && !delivered) {
                            delivered = true
                            main.post { listener.onListening(false); listener.onHeard(t) }
                            stop()
                        }
                    }
                    override fun onFinalResult(hypothesis: String?) {
                        val t = field(hypothesis, "text")
                        if (!delivered) {
                            delivered = true
                            main.post {
                                listener.onListening(false)
                                if (t.isNotBlank()) listener.onHeard(t) else listener.onError("ما سمعتش حاجة")
                            }
                        }
                    }
                    override fun onError(exception: Exception?) {
                        main.post { listener.onListening(false); listener.onError("مشكلة في السمع: ${exception?.javaClass?.simpleName}") }
                    }
                    override fun onTimeout() {
                        if (!delivered) {
                            delivered = true
                            main.post { listener.onListening(false); listener.onError("ما سمعتش حاجة، دوس الزرار وجرّب تاني") }
                        }
                    }
                }, timeoutMs)
            } catch (t: Throwable) {
                Log.w(TAG, "listen: $t")
                main.post { listener.onListening(false); listener.onError("مش قادر أشغّل موديل الصوت: ${t.javaClass.simpleName}") }
            }
        }.start()
    }

    fun stop() {
        try { service?.stop(); service?.shutdown() } catch (_: Throwable) {}
        service = null
    }

    private fun field(json: String?, key: String): String =
        try { JSONObject(json ?: "{}").optString(key, "") } catch (_: Throwable) { "" }

    companion object {
        const val TAG = "EX2Vosk"
        /** Arabic model (MGB2 broadcast data — covers MSA and dialects). */
        const val MODEL_URL = "https://alphacephei.com/vosk/models/vosk-model-ar-mgb2-0.4.zip"
    }
}
