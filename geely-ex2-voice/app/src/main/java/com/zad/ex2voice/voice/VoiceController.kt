package com.zad.ex2voice.voice

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.util.Log
import java.util.Locale

/**
 * Listening (Android SpeechRecognizer, Egyptian Arabic) and speaking (TextToSpeech).
 * Listening only starts when [listen] is called — i.e. from the steering-wheel voice key.
 */
class VoiceController(context: Context) {

    interface Listener {
        fun onListening(active: Boolean)
        fun onPartial(text: String)
        fun onHeard(text: String)
        fun onError(message: String)
        fun onSpeaking(active: Boolean)
        fun onLevel(level: Float) {}
    }

    private val ctx = context.applicationContext
    private val main = Handler(Looper.getMainLooper())
    var listener: Listener? = null

    private var recognizer: SpeechRecognizer? = null
    /** Offline fallback when the head unit has no system recognizer — one model per language. */
    private val voskAr = VoskEngine(context, "ar")
    private val voskEn = VoskEngine(context, "en")
    val vosk: VoskEngine get() = if (Lang.en) voskEn else voskAr
    private var ttsInstance: TextToSpeech? = null

    /** Re-apply the app language to the voice (TTS locale). */
    fun applyLanguage() {
        val t = ttsInstance ?: return
        val langs = if (Lang.en) listOf(Locale.US, Locale.UK, Locale.ENGLISH)
            else listOf(Locale("ar", "EG"), Locale("ar", "SA"), Locale("ar"))
        val chosen = langs.firstOrNull { t.isLanguageAvailable(it) >= TextToSpeech.LANG_AVAILABLE }
        if (chosen != null) { t.language = chosen; ttsReady = true; ttsStatus = "TTS: ${t.defaultEngine} $chosen" }
        else { ttsReady = false; ttsStatus = "TTS: no ${if (Lang.en) "English" else "Arabic"} voice" }
    }
    private var tts: TextToSpeech? = null
    @Volatile var ttsReady = false
        private set
    var ttsStatus = "TTS: starting"
        private set

    /** Human-readable recognizer status for the ⚙️ menu. */
    val sttStatus: String get() = when {
        recognitionAvailable -> "التعرّف على الكلام: خدمة النظام"
        vosk.hasModel -> "التعرّف على الكلام: Vosk (من غير نت) ✓"
        vosk.downloading -> "التعرّف على الكلام: بينزّل الموديل…"
        else -> "التعرّف على الكلام: محتاج تنزّل موديل الصوت"
    }

    val recognitionAvailable: Boolean
        get() = try { SpeechRecognizer.isRecognitionAvailable(ctx) } catch (t: Throwable) { false }

    fun start() {
        tts = TextToSpeech(ctx) { status ->
            if (status != TextToSpeech.SUCCESS) { ttsStatus = "TTS: engine failed ($status)"; return@TextToSpeech }
            val t = tts ?: return@TextToSpeech
            val langs = if (Lang.en) listOf(Locale.US, Locale.UK, Locale.ENGLISH)
                else listOf(Locale("ar", "EG"), Locale("ar", "SA"), Locale("ar"))
            val chosen = langs.firstOrNull {
                val r = t.isLanguageAvailable(it)
                r >= TextToSpeech.LANG_AVAILABLE
            }
            ttsInstance = t
            if (chosen != null) {
                t.language = chosen
                ttsReady = true
                ttsStatus = "TTS: ${t.defaultEngine} $chosen"
            } else {
                ttsStatus = "TTS: no Arabic voice in ${t.defaultEngine}"
            }
            t.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String?) { main.post { listener?.onSpeaking(true) } }
                override fun onDone(id: String?) { main.post { listener?.onSpeaking(false) } }
                @Deprecated("Deprecated in Java")
                override fun onError(id: String?) { main.post { listener?.onSpeaking(false) } }
            })
        }
    }

    fun stop() {
        voskAr.stop(); voskEn.stop()
        try { recognizer?.destroy() } catch (_: Throwable) {}
        recognizer = null
        try { tts?.stop(); tts?.shutdown() } catch (_: Throwable) {}
        tts = null
    }

    /** Speaks [text] (if an Arabic voice exists). The UI shows it in the bubble regardless. */
    fun speak(text: String) {
        val t = tts
        if (t == null || !ttsReady) return
        try {
            t.speak(text, TextToSpeech.QUEUE_FLUSH, Bundle(), "ex2-${System.currentTimeMillis()}")
        } catch (e: Throwable) { Log.w(TAG, "speak: $e") }
    }

    fun listen() {
        try { tts?.stop() } catch (_: Throwable) {}
        if (!recognitionAvailable) {
            val l = listener ?: return
            vosk.listen(object : VoskEngine.Listener {
                override fun onListening(active: Boolean) = l.onListening(active)
                override fun onPartial(text: String) = l.onPartial(text)
                override fun onHeard(text: String) = l.onHeard(text)
                override fun onError(message: String) = l.onError(message)
                override fun onLevel(level: Float) = l.onLevel(level)
            })
            return
        }
        try {
            val r = recognizer ?: SpeechRecognizer.createSpeechRecognizer(ctx).also { recognizer = it }
            r.setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) { listener?.onListening(true) }
                override fun onBeginningOfSpeech() {}
                override fun onRmsChanged(rmsdB: Float) {}
                override fun onBufferReceived(buffer: ByteArray?) {}
                override fun onEndOfSpeech() {}
                override fun onError(error: Int) {
                    listener?.onListening(false)
                    listener?.onError(when (error) {
                        SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "ما سمعتش حاجة، دوس الزرار وجرّب تاني"
                        SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "محتاج نت عشان أفهم الكلام"
                        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "مفيش صلاحية للمايك"
                        SpeechRecognizer.ERROR_AUDIO -> "فيه مشكلة في المايك"
                        else -> "حصلت مشكلة في السمع ($error)"
                    })
                }
                override fun onResults(results: Bundle?) {
                    listener?.onListening(false)
                    val text = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
                    if (text.isNullOrBlank()) listener?.onError("ما سمعتش حاجة") else listener?.onHeard(text)
                }
                override fun onPartialResults(partial: Bundle?) {
                    partial?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()?.let { listener?.onPartial(it) }
                }
                override fun onEvent(eventType: Int, params: Bundle?) {}
            })
            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, if (Lang.en) "en-US" else "ar-EG")
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, if (Lang.en) "en-US" else "ar-EG")
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
            }
            r.startListening(intent)
            listener?.onListening(true)
        } catch (t: Throwable) {
            listener?.onListening(false)
            listener?.onError("مش قادر أفتح المايك: ${t.javaClass.simpleName}")
        }
    }

    fun cancel() {
        try { recognizer?.cancel() } catch (_: Throwable) {}
        listener?.onListening(false)
    }

    companion object { const val TAG = "EX2Voice" }
}
