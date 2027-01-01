package com.zad.ex2voice.ui

import android.app.Activity
import android.app.AlertDialog
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.wifi.WifiManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.PopupMenu
import android.widget.ScrollView
import android.widget.TextView
import com.zad.ex2voice.car.CarProps
import com.zad.ex2voice.car.VehicleRepository
import com.zad.ex2voice.voice.IntentParser
import com.zad.ex2voice.voice.Lang
import com.zad.ex2voice.voice.Lang.tr
import com.zad.ex2voice.voice.VoiceController
import com.zad.ex2voice.voice.WifiController
import android.widget.EditText
import android.text.InputType
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Main screen: animated weather scene, clock/date, glass cards for the vehicle and
 * climate (with working controls), and the avatar in the middle.
 * Diagnostics and the raw Controls/log panel live behind the ⚙️ button for maintenance.
 */
class MainActivity : Activity() {

    private lateinit var repo: VehicleRepository
    private lateinit var wifi: WifiController
    private lateinit var voice: VoiceController
    private lateinit var assistant: com.zad.ex2voice.ai.AssistantService
    /** Listen again once the avatar finishes speaking (Claude asked a question). */
    private var listenAfterSpeech = false
    private lateinit var weatherSvc: com.zad.ex2voice.car.WeatherService
    private var voiceKeyReceiver: android.content.BroadcastReceiver? = null
    private val ECARX_VOICE_ACTION = "ecarx.intent.action.ECARX_KEY_RVOICEASSIST_EVENT"
    private val handler = Handler(Looper.getMainLooper())
    private val onUpdate = VehicleRepository.Listener { render() }

    // ------------------------------------------------------------------ theme

    private class Theme(
        val card: Int, val line: Int, val text: Int, val muted: Int, val inner: Int,
        val accent: Int, val warm: Int, val good: Int, val activeBg: Int,
    )

    private val nightTheme = Theme(
        card = 0x99101820.toInt(), line = 0x26FFFFFF, text = 0xFFF2F6FA.toInt(), muted = 0xFFB0BECC.toInt(),
        inner = 0x14FFFFFF, accent = 0xFF3FB8FF.toInt(), warm = 0xFFFFB45E.toInt(), good = 0xFF3DDC97.toInt(),
        activeBg = 0x553FB8FF,
    )
    private val dayTheme = Theme(
        card = 0xB3FFFFFF.toInt(), line = 0x1F0E1621, text = 0xFF0E1621.toInt(), muted = 0xFF46566A.toInt(),
        inner = 0x8CFFFFFF.toInt(), accent = 0xFF1673B8.toInt(), warm = 0xFFB35C00.toInt(), good = 0xFF11845A.toInt(),
        activeBg = 0x401673B8,
    )
    private var th = nightTheme
    private var isNight = true

    private var weatherOverride: WeatherView.Mode? = null

    // ------------------------------------------------------------------ views

    private lateinit var weather: WeatherView
    private lateinit var clockView: TextView
    private lateinit var dateView: TextView
    private lateinit var skyLine: TextView
    private lateinit var wifiChip: TextView
    private lateinit var bubble: TextView
    private lateinit var avatar: Avatar3DView

    private lateinit var ring: RingView
    private lateinit var batteryPct: TextView
    private lateinit var rangeView: TextView
    private lateinit var odoView: TextView
    private lateinit var outsideView: TextView
    private lateinit var doorsView: TextView
    private val tireViews = arrayOfNulls<TextView>(4)
    private lateinit var tireTitle: TextView
    private val tireAlerted = mutableSetOf<Int>()
    private lateinit var windowsStatus: TextView
    private val windowSliders = HashMap<Int, WindowSliderView>()

    private lateinit var powerChip: TextView
    private lateinit var tempView: TextView
    private lateinit var tempBar: TempBarView
    private lateinit var fanLabel: TextView
    private lateinit var fanBars: FanBarsView
    private lateinit var acTile: TextView
    private lateinit var recircTile: TextView
    private lateinit var lastCmdView: TextView

    // maintenance overlay
    private lateinit var overlay: View
    private lateinit var statusView: TextView
    private lateinit var diagView: TextView
    private lateinit var diagScroll: ScrollView
    private lateinit var ctrlScroll: ScrollView
    private lateinit var logView: TextView
    private lateinit var enableBtn: Button
    private lateinit var fanNowView: TextView
    private lateinit var tempNowView: TextView

    // transient bubble message (e.g. voice key, greeting)
    private var bubbleOverride: String? = null
    private var bubbleUntil = 0L

    // ------------------------------------------------------------------ lifecycle

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        repo = VehicleRepository(this)
        Lang.load(this)
        computeDayNight()
        setContentView(buildUi())
        repo.addListener(onUpdate)
        wifi = WifiController(this).apply {
            onChanged = { render(); refreshWifiDialog() }
            start()
        }
        voice = VoiceController(this).apply {
            listener = voiceListener
            start()
        }
        // Voice commands only start from the steering-wheel voice key (or the ⚙️ test item).
        weatherSvc = com.zad.ex2voice.car.WeatherService(this).apply { onUpdate = { render() }; start() }
        repo.onVoiceKey = { voice.listen() }
        // Wheel ⏭ ⏮ ⏯ control the in-app browser's player while it is open.
        repo.onMediaKey = { action -> browser?.mediaKey(action) }
        // Flyme's KeyServer broadcasts this when the steering-wheel voice button is released.
        voiceKeyReceiver = object : android.content.BroadcastReceiver() {
            override fun onReceive(c: android.content.Context, i: android.content.Intent) { repo.triggerVoice("ECARX broadcast") }
        }
        registerReceiver(voiceKeyReceiver, android.content.IntentFilter(ECARX_VOICE_ACTION))
        repo.onCommandResult = { label, ok ->
            if (!ok) say(tr("معلش، العربية ما استجابتش لـ«$label».", "Sorry, the car didn't respond to \"$label\"."))
        }
        assistant = com.zad.ex2voice.ai.AssistantService(this, aiActions)
        getSharedPreferences(com.zad.ex2voice.cam.BlindSpotService.PREFS, MODE_PRIVATE).let { p ->
            if (listOf("method", "methodL", "jamMethod", "radarMethod").any { p.getString(it, "off") != "off" })
                com.zad.ex2voice.cam.BlindSpotService.start(this)
        }
        repo.start()
        remote = com.zad.ex2voice.remote.RemoteServer(this, remoteApi)
        if (remote.prefs.getBoolean("enabled", false)) remote.start()
        handler.post(tick)
        // Morning briefing on the first start of the day (gives TTS + weather a moment first).
        handler.postDelayed({ assistant.maybeMorningBriefing(::aiReply) }, 9000)
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        try { wifi.stop() } catch (_: Throwable) {}
        try { weatherSvc.stop() } catch (_: Throwable) {}
        try { voiceKeyReceiver?.let { unregisterReceiver(it) } } catch (_: Throwable) {}
        try { voice.stop() } catch (_: Throwable) {}
        try { if (::remote.isInitialized) remote.stop() } catch (_: Throwable) {}
        repo.removeListener(onUpdate)
        repo.stop()
        super.onDestroy()
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        val wasNight = isNight
        computeDayNight()
        if (wasNight != isNight) { setContentView(buildUi()); render() }
    }

    private val tick = object : Runnable {
        override fun run() {
            val wasNight = isNight
            computeDayNight()
            if (wasNight != isNight) setContentView(buildUi())
            render()
            handler.postDelayed(this, 15_000)
        }
    }

    /** Follows the car's day/night (system UI mode); falls back to the clock. */
    private fun computeDayNight() {
        val mode = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
        isNight = when (mode) {
            Configuration.UI_MODE_NIGHT_YES -> true
            Configuration.UI_MODE_NIGHT_NO -> {
                val h = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
                h >= 18 || h < 6
            }
            else -> {
                val h = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
                h >= 18 || h < 6
            }
        }
        th = if (isNight) nightTheme else dayTheme
    }

    // Hardware keys are shown in the maintenance panel (to learn the steering-wheel codes).
    private var lastKey: String = ""

    override fun dispatchKeyEvent(event: android.view.KeyEvent): Boolean {
        if (event.action == android.view.KeyEvent.ACTION_DOWN) {
            lastKey = "KEY ${android.view.KeyEvent.keyCodeToString(event.keyCode)} (${event.keyCode}) scan=${event.scanCode}"
            android.util.Log.i("EX2Key", lastKey)
            render()
        }
        return super.dispatchKeyEvent(event)
    }

    // ------------------------------------------------------------------ render

    private fun num(key: String): Number? = repo.value(key) as? Number
    private fun on(key: String): Boolean = repo.value(key).let { it == true || (it as? Number)?.toInt() == 1 }

    private fun say(arText: String, ms: Long = 6000, speak: Boolean = true) {
        val text = Lang.t(arText)
        bubbleOverride = text
        bubbleUntil = System.currentTimeMillis() + ms
        if (speak && ::voice.isInitialized && voice.ttsReady) {
            voice.speak(text)
        } else {
            avatar.talking = true
            handler.postDelayed({ avatar.talking = false; render() }, ms.coerceAtMost(3000))
        }
        render()
    }

    // ------------------------------------------------------------------ voice

    private val voiceListener = object : VoiceController.Listener {
        override fun onListening(active: Boolean) {
            if (active) say("سامعك… اتكلم", 8000, speak = false)
        }
        override fun onPartial(text: String) { say("«$text»", 8000, speak = false) }
        override fun onHeard(text: String) {
            say("«$text»", 3000, speak = false)
            val intent = IntentParser.parse(text)
            // Quick car commands stay local and instant; everything else goes to Claude.
            if (::assistant.isInitialized && assistant.ready &&
                (assistant.awaitingAnswer || intent is IntentParser.Intent.Unknown)) askAi(text)
            else handleIntent(intent)
        }
        override fun onError(message: String) { say(message) }
        override fun onSpeaking(active: Boolean) {
            avatar.talking = active
            if (!active && listenAfterSpeech) {
                listenAfterSpeech = false
                handler.postDelayed({ voice.listen() }, 400)
            }
        }
        override fun onLevel(level: Float) {
            // Live mic level so we can see the microphone actually hears something.
            val bars = "▁▂▃▄▅▆▇█"
            val n = (level * 8).toInt().coerceIn(0, 8)
            val meter = if (n == 0) "·" else bars.substring(0, n)
            if (bubbleOverride?.startsWith("«") != true) {
                // light update (called ~10×/s): no avatar animation / re-render of everything
                bubbleOverride = "سامعك… اتكلم  $meter"
                bubbleUntil = System.currentTimeMillis() + 8000
                bubble.text = bubbleOverride
            }
        }
    }

    private fun handleIntent(intent: IntentParser.Intent) {
        // A spoken command is an explicit request: enable control for this session.
        repo.writesEnabled = true
        val all = listOf(
            CarProps.AREA_WIN_FL to "قدّام شمال", CarProps.AREA_WIN_FR to "قدّام يمين",
            CarProps.AREA_WIN_RL to "ورا شمال", CarProps.AREA_WIN_RR to "ورا يمين",
        )
        when (intent) {
            is IntentParser.Intent.Greet -> greet(intent.name)
            is IntentParser.Intent.SetTemp -> {
                repo.setTemp(intent.c)
                say(tr("تمام، خلّيت الحرارة ${fmtC(intent.c)} درجة.", "Okay, temperature set to ${fmtC(intent.c)}°."))
            }
            IntentParser.Intent.TempUp -> {
                val c = ((shownC ?: 22f) + 1f).coerceAtMost(CarProps.TEMP_C_MAX)
                repo.setTemp(c); say(tr("تمام، دفّيت التكييف لـ${fmtC(c)}.", "Warmer — ${fmtC(c)}°."))
            }
            IntentParser.Intent.TempDown -> {
                val c = ((shownC ?: 22f) - 1f).coerceAtLeast(CarProps.TEMP_C_MIN)
                repo.setTemp(c); say(tr("تمام، برّدت التكييف لـ${fmtC(c)}.", "Cooler — ${fmtC(c)}°."))
            }
            IntentParser.Intent.FanUp -> {
                val f = ((num("fan")?.toInt() ?: 0) + 1).coerceAtMost(CarProps.FAN_MAX)
                repo.setFan(f); say(tr("تمام، علّيت التكييف على $f.", "Fan up to $f."))
            }
            IntentParser.Intent.FanDown -> {
                val f = ((num("fan")?.toInt() ?: 2) - 1).coerceAtLeast(CarProps.FAN_MIN)
                repo.setFan(f); say(tr("تمام، وطّيت التكييف على $f.", "Fan down to $f."))
            }
            is IntentParser.Intent.Climate -> {
                repo.setPower(intent.on); say(if (intent.on) "حاضر، شغّلت التكييف." else "حاضر، قفلت التكييف.")
            }
            is IntentParser.Intent.Ac -> {
                repo.setAc(intent.on); say(if (intent.on) "شغّلت الـA/C." else "قفلت الـA/C.")
            }
            is IntentParser.Intent.Recirc -> {
                repo.setRecirc(intent.on); say(if (intent.on) "شغّلت تدوير الهوا." else "قفلت تدوير الهوا.")
            }
            is IntentParser.Intent.Windows -> {
                val targets = when (intent.which) {
                    "driver" -> all.take(1)
                    "passenger" -> all.subList(1, 2)
                    "rear" -> all.subList(2, 4)
                    else -> all
                }
                val pos = intent.pct ?: if (intent.open) 100 else 0
                targets.forEach { (a, n) -> repo.setWindow(a, n, pos) }
                say(when {
                    intent.pct != null -> tr("حاضر، الإزاز على $pos٪.", "Window set to $pos%.")
                    intent.open -> "حاضر، بفتح الإزاز."
                    else -> "حاضر، بقفل الإزاز."
                })
            }
            is IntentParser.Intent.Doors -> {
                val locked = repo.get("doorLock").values.filter { it.error == null && it.value is Number }
                    .let { l -> l.isNotEmpty() && l.all { (it.value as Number).toInt() == 1 } }
                say(tr("العربية بتقفل وتفتح الأبواب لوحدها. دلوقتي الأبواب ${if (locked) "مقفولة" else "مفتوحة"}.",
                    "The car locks and unlocks the doors by itself. They are ${if (locked) "locked" else "unlocked"} now."))
            }
            IntentParser.Intent.Trunk -> {
                if (!repo.isParked()) say("مش هينفع أفتح الشنطة والعربية مش راكنة.")
                else { repo.openTrunk(); say("حاضر، فتحت الشنطة.") }
            }
            is IntentParser.Intent.Wifi -> {
                wifi.setEnabled(intent.on)
                say(if (intent.on) "فتحت الواي فاي." else "قفلت الواي فاي.")
            }
            is IntentParser.Intent.WifiConnect -> connectByVoice(intent.name)
            IntentParser.Intent.Status -> {
                val pct = num("socPct")?.toFloat()?.takeIf { it in 1f..100f }
                val parts = mutableListOf<String>()
                pct?.let { parts += String.format(Locale.US, tr("البطارية %.0f في المية", "Battery is at %.0f percent"), it) }
                num("range")?.let { parts += tr("فاضل ${it.toInt()} كيلو", "${it.toInt()} kilometers left") }
                say(if (parts.isEmpty()) "مش قادر أقرا البطارية دلوقتي." else parts.joinToString(tr(" و", ", ")) + ".")
            }
            is IntentParser.Intent.PlayMedia -> {
                val q = java.net.URLEncoder.encode(intent.query, "UTF-8")
                val url = when (intent.site) {
                    "anghami" -> "https://play.anghami.com/search/$q"
                    "spotify" -> "https://open.spotify.com/search/$q"
                    "soundcloud" -> "https://soundcloud.com/search?q=$q"
                    else -> "https://m.youtube.com/results?search_query=$q"
                }
                openBrowser(url)
                if (intent.site == "youtube") browser?.autoPlayFirst = true
                say(tr("حاضر، بشغّل ${intent.query}.", "Playing ${intent.query}."))
            }
            is IntentParser.Intent.Unknown -> say(tr("سمعتك بتقول «${intent.text}»، بس لسه مش فاهم الأمر ده.", "I heard \"${intent.text}\" but I don't know that command yet."))
        }
    }

    // ------------------------------------------------------------------ AI assistant (Claude)

    private fun askAi(text: String) {
        say(tr("بفكّر…", "Thinking…"), 30_000, speak = false)
        assistant.ask(text, ::aiReply)
    }

    private fun aiReply(text: String) {
        listenAfterSpeech = assistant.awaitingAnswer && voice.ttsReady
        say(text, (2500L + text.length * 70L).coerceAtMost(20_000L))
    }

    // ------------------------------------------------------------------ phone control (local network)

    private lateinit var remote: com.zad.ex2voice.remote.RemoteServer

    private val remoteApi = object : com.zad.ex2voice.remote.RemoteServer.Api {
        override fun handle(method: String, path: String, body: String): Pair<Int, String> {
            val req = try { org.json.JSONObject(body.ifBlank { "{}" }) } catch (_: Throwable) { org.json.JSONObject() }
            fun ok(msg: String) = 200 to org.json.JSONObject().put("message", msg).toString()
            return when ("$method $path") {
                "GET /status" -> 200 to onMain { remoteStatus().toString() }
                "POST /climate" -> {
                    val r = aiActions.climate(
                        if (req.has("power")) req.getBoolean("power") else null,
                        if (req.has("ac")) req.getBoolean("ac") else null,
                        if (req.has("temp")) req.getDouble("temp").toFloat() else null,
                        if (req.has("fan")) req.getInt("fan") else null,
                        if (req.has("recirc")) req.getBoolean("recirc") else null,
                    )
                    ok(if (r.startsWith("sent")) "اتبعت للتكييف ✓" else r)
                }
                "POST /windows" -> {
                    val which = req.optString("which", "all")
                    val pct = req.optInt("percent", 0).coerceIn(0, 100)
                    val single = mapOf("FL" to 0, "FR" to 1, "RL" to 2, "RR" to 3)[which]
                    if (single != null) onMain {
                        repo.writesEnabled = true
                        val names = listOf("قدّام شمال", "قدّام يمين", "ورا شمال", "ورا يمين")
                        repo.setWindow(CarProps.WINDOW_AREAS[single], names[single], pct); render()
                    } else aiActions.windows(which, pct)
                    ok(if (pct == 0) "بيقفل الإزاز ✓" else "بيفتح الإزاز ✓")
                }
                "POST /lock" -> {
                    // lock only from the phone; unlocking stays with the car key
                    val sent = onMain { repo.writesEnabled = true; repo.setDoorsLocked(true) }
                    ok(if (sent) "بيقفل العربية ✓" else "العربية مش راكنة، مقدرش أقفلها")
                }
                "POST /say" -> {
                    val t = req.optString("text").take(200)
                    if (t.isBlank()) 400 to "{}" else { onMain { say("📱 $t", 8000) }; ok("الأفاتار قالها ✓") }
                }
                "POST /ask" -> {
                    val t = req.optString("text").take(500)
                    if (!assistant.ready) return ok("المساعد مش متفعّل، حط مفتاح Claude من الإعدادات.")
                    val latch = java.util.concurrent.CountDownLatch(1)
                    var reply = ""
                    onMain { assistant.ask(t) { r -> reply = r; latch.countDown() } }
                    latch.await(60, java.util.concurrent.TimeUnit.SECONDS)
                    200 to org.json.JSONObject().put("reply", reply.ifBlank { "مفيش رد، جرّب تاني." }).toString()
                }
                else -> 404 to """{"error":"unknown"}"""
            }
        }
    }

    private fun remoteStatus(): org.json.JSONObject {
        val o = org.json.JSONObject()
        num("socPct")?.toFloat()?.takeIf { it in 1f..100f }?.let { o.put("battery", it.toInt()) }
        num("range")?.let { o.put("range", it.toInt()) }
        o.put("speed", ((num("speed")?.toFloat() ?: 0f) * 3.6f).toInt())
        o.put("parked", repo.isParked())
        outsideTemp()?.let { o.put("outside", it.toInt()) }
        o.put("climate", org.json.JSONObject().apply {
            put("power", on("hvacPower")); put("ac", on("acOn")); put("recirc", on("recirc"))
            repo.currentTempC()?.let { put("temp", it.toDouble()) }
            num("fan")?.let { put("fan", it.toInt()) }
        })
        val win = repo.get("windowPos")
        o.put("windows", org.json.JSONObject().apply {
            CarProps.WINDOW_AREAS.forEachIndexed { i, a ->
                (win[a]?.takeIf { it.error == null }?.value as? Number)?.let { put(CarProps.TIRE_KEYS[i], it.toInt()) }
            }
        })
        if (::doorsView.isInitialized) o.put("doors", doorsView.text.toString())
        o.put("tires", (0..3).joinToString(" · ") { i ->
            listOf("قدّام شمال", "قدّام يمين", "ورا شمال", "ورا يمين")[i] + " " +
                (tirePsi(i)?.let { String.format(Locale.US, "%.0f psi", it) } ?: when (tireWarn(i)) { null -> "–"; 0 -> "✓"; else -> "⚠" })
        })
        return o
    }

    private fun remoteDialog() {
        val p = remote.prefs
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(20), dp(8), dp(20), dp(8)) }
        val info = TextView(this).apply { textSize = 15f; setTextColor(th.text) }
        val qr = android.widget.ImageView(this)
        col.addView(info)
        col.addView(qr, LinearLayout.LayoutParams(dp(260), dp(260)).apply { gravity = Gravity.CENTER_HORIZONTAL; topMargin = dp(10) })
        fun refresh() {
            val on = p.getBoolean("enabled", false) && remote.running
            val addrs = com.zad.ex2voice.remote.RemoteServer.addresses()
            val url = addrs.firstOrNull()?.let { "http://${it.second}:${com.zad.ex2voice.remote.RemoteServer.PORT}/?k=${remote.token}" }
            info.text = if (!on) tr("مقفول. دوس «تشغيل».", "Off. Tap Turn on.") else if (url == null)
                tr("الشاشة مش متوصلة بأي Wi‑Fi. وصّلها بالهوت سبوت بتاع تليفونك الأول.", "Not on any Wi‑Fi. Connect to your phone's hotspot first.")
            else tr("1) خلي التليفون على نفس الـWi‑Fi (أو الهوت سبوت بتاعه)\n2) امسح الكود بكاميرا التليفون\n3) من المتصفح: Add to Home Screen\n\n",
                    "1) Phone on the same Wi‑Fi (or its hotspot)\n2) Scan with the phone camera\n3) Browser: Add to Home Screen\n\n") +
                addrs.joinToString("\n") { "${it.first}: http://${it.second}:${com.zad.ex2voice.remote.RemoteServer.PORT}" } +
                tr("\nآخر اتصال: ", "\nLast client: ") + remote.lastClient
            qr.setImageBitmap(if (on && url != null) qrBitmap(url) else null)
        }
        refresh()
        val d = AlertDialog.Builder(this)
            .setTitle(tr("التحكم من الموبايل", "Phone control"))
            .setView(ScrollView(this).apply { addView(col) })
            .setPositiveButton(tr("تشغيل", "Turn on"), null)
            .setNeutralButton(tr("كود جديد", "New code"), null)
            .setNegativeButton(tr("إيقاف", "Turn off"), null)
            .show()
        d.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener {
            p.edit().putBoolean("enabled", true).apply(); remote.start(); handler.postDelayed({ refresh() }, 400)
        }
        d.getButton(AlertDialog.BUTTON_NEGATIVE).setOnClickListener {
            p.edit().putBoolean("enabled", false).apply(); remote.stop(); refresh()
        }
        d.getButton(AlertDialog.BUTTON_NEUTRAL).setOnClickListener {
            remote.newToken(); refresh()   // old phones must scan again
        }
    }

    private fun qrBitmap(text: String): android.graphics.Bitmap? = try {
        val m = com.google.zxing.qrcode.QRCodeWriter().encode(text, com.google.zxing.BarcodeFormat.QR_CODE, 520, 520)
        val bmp = android.graphics.Bitmap.createBitmap(m.width, m.height, android.graphics.Bitmap.Config.RGB_565)
        for (x in 0 until m.width) for (y in 0 until m.height) bmp.setPixel(x, y, if (m.get(x, y)) 0xFF000000.toInt() else 0xFFFFFFFF.toInt())
        bmp
    } catch (_: Throwable) { null }

    private fun cameraScan() {
        val tv = TextView(this).apply {
            text = tr("بيفحص…", "Scanning…"); textSize = 12f; setTextIsSelectable(true)
            setTextColor(th.text); setPadding(dp(16), dp(8), dp(16), dp(8)); typeface = android.graphics.Typeface.MONOSPACE
        }
        val sv = ScrollView(this).apply { addView(tv) }
        var report = ""
        AlertDialog.Builder(this)
            .setTitle(tr("فحص نظام الكاميرات", "Camera system scan"))
            .setView(sv)
            .setPositiveButton(tr("نسخ", "Copy")) { _, _ ->
                val cb = getSystemService(CLIPBOARD_SERVICE) as android.content.ClipboardManager
                cb.setPrimaryClip(android.content.ClipData.newPlainText("camscan", report))
            }
            .setNegativeButton(tr("قفل", "Close"), null)
            .show()
        Thread {
            report = try { com.zad.ex2voice.cam.CameraScan.run(this) } catch (t: Throwable) { "error: $t" }
            runOnUiThread { tv.text = report + "\n(saved: /sdcard/ex2_camscan.txt)" }
        }.start()
    }

    private fun aiKeyDialog() {
        val input = EditText(this).apply {
            hint = "sk-ant-..."
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            setText(assistant.apiKey)
        }
        AlertDialog.Builder(this)
            .setTitle(tr("مفتاح Claude API", "Claude API key"))
            .setMessage(tr("المفتاح بيتحفظ على الشاشة دي بس. تجيبه من console.anthropic.com",
                "The key is stored only on this head unit. Get one at console.anthropic.com"))
            .setView(input)
            .setPositiveButton(tr("حفظ", "Save")) { _, _ ->
                assistant.apiKey = input.text.toString()
                if (assistant.ready) askAi(tr("[EVENT] The assistant was just enabled. Introduce yourself in one sentence, then ask for the office address so you can suggest routes.",
                    "[EVENT] The assistant was just enabled. Introduce yourself in one sentence, then ask for the office address so you can suggest routes."))
                else say(tr("المفتاح لازم يبدأ بـ sk-", "The key should start with sk-"), 4000, speak = false)
            }
            .setNeutralButton(tr("محادثة جديدة", "New conversation")) { _, _ -> assistant.resetConversation() }
            .setNegativeButton(tr("إلغاء", "Cancel"), null)
            .show()
    }

    /** Runs [block] on the UI thread and waits for its result (tools are called from a worker). */
    private fun <T> onMain(block: () -> T): T {
        if (Looper.myLooper() == Looper.getMainLooper()) return block()
        val latch = java.util.concurrent.CountDownLatch(1)
        var result: Result<T>? = null
        handler.post { result = runCatching(block); latch.countDown() }
        latch.await(10, java.util.concurrent.TimeUnit.SECONDS)
        return result?.getOrThrow() ?: throw IllegalStateException("UI timeout")
    }

    private val aiActions = object : com.zad.ex2voice.ai.AssistantService.Actions {
        override fun english() = Lang.en

        override fun status(): String = onMain {
            val parts = mutableListOf<String>()
            num("socPct")?.toFloat()?.takeIf { it in 1f..100f }?.let { parts += "battery ${it.toInt()}%" }
            num("range")?.let { parts += "range ${it.toInt()} km" }
            num("speed")?.let { parts += "speed ${(it.toFloat() * 3.6f).toInt()} km/h" }
            parts += if (repo.isParked()) "parked" else "driving"
            parts += "climate ${if (on("hvacPower")) "on" else "off"}, A/C ${if (on("acOn")) "on" else "off"}"
            repo.currentTempC()?.let { parts += "set temp ${fmtC(it)}°C" }
            num("fan")?.let { parts += "fan ${it.toInt()}" }
            parts += "recirculation ${if (on("recirc")) "on" else "off"}"
            parts += "tires " + tiresSummary()
            parts += "wifi ${if (wifi.isEnabled) "on" + (wifi.currentSsid()?.let { " ($it)" } ?: "") else "off"}"
            parts.joinToString(", ")
        }

        override fun climate(power: Boolean?, ac: Boolean?, tempC: Float?, fan: Int?, recirc: Boolean?): String = onMain {
            repo.writesEnabled = true
            val done = mutableListOf<String>()
            power?.let { repo.setPower(it); done += "power=$it" }
            ac?.let { repo.setAc(it); done += "ac=$it" }
            tempC?.let { val c = it.coerceIn(CarProps.TEMP_C_MIN, CarProps.TEMP_C_MAX); repo.setTemp(c); done += "temp=$c" }
            fan?.let { val f = it.coerceIn(CarProps.FAN_MIN, CarProps.FAN_MAX); repo.setFan(f); done += "fan=$f" }
            recirc?.let { repo.setRecirc(it); done += "recirc=$it" }
            render()
            if (done.isEmpty()) "nothing to change" else "sent: " + done.joinToString(", ")
        }

        override fun windows(which: String, percent: Int): String = onMain {
            repo.writesEnabled = true
            val all = listOf(
                CarProps.AREA_WIN_FL to "قدّام شمال", CarProps.AREA_WIN_FR to "قدّام يمين",
                CarProps.AREA_WIN_RL to "ورا شمال", CarProps.AREA_WIN_RR to "ورا يمين",
            )
            val targets = when (which) {
                "driver" -> all.take(1); "passenger" -> all.subList(1, 2); "rear" -> all.subList(2, 4); else -> all
            }
            targets.forEach { (a, n) -> repo.setWindow(a, n, percent) }
            render()
            "moving $which windows to $percent% open"
        }

        override fun wifi(on: Boolean): String = onMain {
            if (wifi.setEnabled(on)) "wifi turned ${if (on) "on" else "off"}" else "error: wifi didn't change"
        }

        override fun playMedia(query: String, site: String): String = onMain {
            handleIntentSilently(IntentParser.Intent.PlayMedia(query, site))
            "playing \"$query\" on $site"
        }

        override fun navigate(lat: Double, lon: Double, label: String): String = onMain {
            val uris = listOf(
                "google.navigation:q=$lat,$lon",
                "geo:$lat,$lon?q=$lat,$lon(${android.net.Uri.encode(label)})",
            )
            val ok = uris.any { u ->
                try {
                    val i = android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse(u))
                        .addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                    if (i.resolveActivity(packageManager) == null) false else { startActivity(i); true }
                } catch (_: Throwable) { false }
            }
            if (ok) "navigation started" else "error: no navigation app installed on the head unit"
        }

        override fun location(): Pair<Double, Double>? = weatherSvc.locate()

        override fun weather(): String = weatherSvc.current?.let { w ->
            "${w.tempC.toInt()}°C ${w.sky.name.lowercase(Locale.US)}"
        } ?: "unknown"
    }

    /** Same as a voice command, but the AI speaks its own reply. */
    private fun handleIntentSilently(intent: IntentParser.Intent.PlayMedia) {
        val q = java.net.URLEncoder.encode(intent.query, "UTF-8")
        val url = when (intent.site) {
            "anghami" -> "https://play.anghami.com/search/$q"
            "spotify" -> "https://open.spotify.com/search/$q"
            "soundcloud" -> "https://soundcloud.com/search?q=$q"
            else -> "https://m.youtube.com/results?search_query=$q"
        }
        openBrowser(url)
        if (intent.site == "youtube") browser?.autoPlayFirst = true
    }

    // ------------------------------------------------------------------ blind-spot camera setup

    private fun blindSpotSetup() {
        val Svc = com.zad.ex2voice.cam.BlindSpotService
        if (Svc.instance == null) {
            Svc.start(this)
            say(tr("بشغّل خدمة الكاميرا… افتح الشاشة دي تاني بعد ثانيتين.", "Starting the camera service… open this again in 2 seconds."), 4000, speak = false)
            return
        }
        val svc = Svc.instance!!
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(20), dp(12), dp(20), dp(12)) }
        val info = TextView(this).apply { textSize = 15f; setTextIsSelectable(true) }
        col.addView(info)
        fun refresh() {
            info.text = buildString {
                append(tr("يمين: ", "Right: ")).append(svc.method)
                if (svc.method == "camera") append(" (id ${svc.cameraId})")
                append(tr("   ·   شمال: ", "   ·   Left: ")).append(svc.methodLeft)
                if (svc.methodLeft == "camera") append(" (id ${svc.cameraIdLeft})")
                if (svc.method == "app" || svc.methodLeft == "app") append("\n${svc.appPackage}")
                append("\n").append(svc.status)
                append("\nTURN_SIGNAL = ${svc.turnSignal}   (1 = ${tr("يمين", "right")}, 2 = ${tr("شمال", "left")})")
                append("\nRIGHT_BLIND_AREA_KEY = ${svc.rightBlind}")
                append("\nAVM key = ${svc.avmKey}   gear = ${svc.gear}")
                append(tr("\nالزحمة: ", "\nTraffic: ")).append(svc.jamMethod).append(" — ").append(svc.trafficStatus)
                append(tr("\n\nالإشارات: ", "\n\nSignals: ")).append(svc.signals)
                append(tr("\nالرادار: ", "\nRadar: ")).append(svc.radar)
                append(tr("\nالرادار قدّام: ", "\nFront radar: ")).append(svc.radarMethod)
                    .append(" · area ${svc.radarFrontArea} = ${svc.frontDistance} · ").append(tr("يفتح تحت ", "opens below ")).append(svc.radarThreshold)
                append(tr("\n\nشغّل الإشارة يمين وشمال وشوف الرقم بيتغيّر.", "\n\nTurn on each signal and watch the number change."))
            }
        }
        refresh()
        val ticker = object : Runnable { override fun run() { refresh(); handler.postDelayed(this, 500) } }
        handler.post(ticker)

        fun btn(label: String, onClick: () -> Unit) = col.addView(Button(this).apply {
            text = label; isAllCaps = false; setOnClickListener { onClick(); refresh() }
        })
        col.addView(TextView(this).apply { text = tr("\nكاميرات أندرويد:", "\nAndroid cameras:"); textSize = 16f })
        for ((id, desc) in svc.cameras()) {
            if (id == "-") { col.addView(TextView(this).apply { text = desc }); continue }
            btn(tr("جرّب كاميرا $id ($desc) — 8 ثواني", "Preview camera $id ($desc) — 8 s")) {
                svc.showOverlay(id, "cam $id"); handler.postDelayed({ svc.hideOverlay() }, 8000)
            }
            btn(tr("✓ كاميرا $id ← الإشارة اليمين", "✓ Camera $id ← right signal")) {
                svc.cameraId = id; svc.method = "camera"
            }
            btn(tr("✓ كاميرا $id ← الإشارة الشمال", "✓ Camera $id ← left signal")) {
                svc.cameraIdLeft = id; svc.methodLeft = "camera"
            }
            btn(tr("✓ كاميرا $id ← في الزحمة", "✓ Camera $id ← in traffic")) {
                svc.cameraIdJam = id; svc.jamMethod = "camera"
            }
        }
        col.addView(TextView(this).apply { text = tr("\nكاميرا العربية نفسها:", "\nThe car's own view:"); textSize = 16f })
        btn(tr("جرّب: اطلب من العربية الكاميرا اليمين (5 ثواني)", "Try: ask the car for its right view (5 s)")) {
            Thread { val r = svc.writeBlind(1); runOnUiThread { say(r, 3000, speak = false) }
                Thread.sleep(5000); svc.writeBlind(0) }.start()
        }
        btn(tr("✓ استخدم كاميرا العربية مع الإشارة اليمين", "✓ Use the car's view with the right signal")) { svc.method = "car" }
        val apps = svc.cameraApps()
        if (apps.isNotEmpty()) col.addView(TextView(this).apply { text = tr("\nبرامج الكاميرا في العربية:", "\nCamera apps on the head unit:"); textSize = 16f })
        for ((pkg, how) in apps) {
            btn(tr("افتح $pkg ($how)", "Open $pkg ($how)")) { svc.launch(pkg) }
            btn(tr("✓ افتح $pkg مع الإشارتين", "✓ Open $pkg with both signals")) { svc.appPackage = pkg; svc.method = "app"; svc.methodLeft = "app" }
        }
        col.addView(TextView(this).apply { text = tr("\nالزحمة (وقوف ومشي تحت 20 كم لمدة دقيقة ونص):", "\nTraffic jam (stop-and-go under 20 km/h for 90 s):"); textSize = 16f })
        btn(tr("جرّب: دوس زرار الـ360 بتاع العربية", "Try: press the car's 360 button")) {
            Thread { val r = svc.pressAvmKey(); runOnUiThread { say(r, 3000, speak = false) } }.start()
        }
        btn(tr("✓ في الزحمة: دوس زرار الـ360", "✓ In traffic: press the 360 button")) { svc.jamMethod = "avmkey" }
        if (svc.appPackage.isNotEmpty())
            btn(tr("✓ في الزحمة: افتح ${svc.appPackage}", "✓ In traffic: open ${svc.appPackage}")) { svc.jamMethod = "app" }
        btn(tr("✗ إيقاف الزحمة", "✗ Traffic off")) { svc.jamMethod = "off" }
        col.addView(TextView(this).apply { text = tr("\nالرادار (لما تقرب من حاجة قدامك، تحت 15 كم):", "\nRadar (close to something in front, under 15 km/h):"); textSize = 16f })
        btn(tr("✓ الرادار: دوس زرار الـ360", "✓ Radar: press the 360 button")) { svc.radarMethod = "avmkey" }
        if (svc.appPackage.isNotEmpty())
            btn(tr("✓ الرادار: افتح ${svc.appPackage}", "✓ Radar: open ${svc.appPackage}")) { svc.radarMethod = "app" }
        if (svc.cameraIdJam.isNotEmpty())
            btn(tr("✓ الرادار: كاميرا ${svc.cameraIdJam}", "✓ Radar: camera ${svc.cameraIdJam}")) { svc.radarMethod = "camera" }
        btn(tr("الحساس القدّامي: بدّل بين 5 و 6", "Front sensor: switch between 5 and 6")) { svc.radarFrontArea = if (svc.radarFrontArea == 5) 6 else 5 }
        btn(tr("المسافة −10", "Distance −10")) { svc.radarThreshold = svc.radarThreshold - 10 }
        btn(tr("المسافة +10", "Distance +10")) { svc.radarThreshold = svc.radarThreshold + 10 }
        btn(tr("✗ إيقاف الرادار", "✗ Radar off")) { svc.radarMethod = "off" }
        btn(tr("✗ إيقاف اليمين", "✗ Right off")) { svc.method = "off" }
        btn(tr("✗ إيقاف الشمال", "✗ Left off")) { svc.methodLeft = "off" }

        AlertDialog.Builder(this)
            .setTitle(tr("كاميرا النقطة العميا", "Blind-spot camera"))
            .setView(ScrollView(this).apply { addView(col) })
            .setPositiveButton(tr("تمام", "Done"), null)
            .setOnDismissListener { handler.removeCallbacks(ticker) }
            .show()
    }

    private fun downloadVoiceModel() {
        if (voice.vosk.downloading) { say("التنزيل شغّال بالفعل…", 3000, speak = false); return }
        if (!wifi.isEnabled || wifi.currentSsid() == null) {
            say("لازم تكون متوصل بالواي فاي عشان أنزّل موديل الصوت.", 5000, speak = false); return
        }
        say("بنزّل موديل الصوت… ده هياخد شوية.", 5000, speak = false)
        voice.vosk.download(
            progress = { p -> say("بنزّل موديل الصوت… $p٪", 60_000, speak = false) },
            done = { ok, msg -> say(if (ok) "$msg دوس زرار الكلام وكلّمني." else msg, 8000, speak = false) },
        )
    }

    /**
     * Flyme has no system TTS settings page, so open the engine's own screens directly:
     * first the standard intents (targeted at the engine), then any exported activity in the
     * engine package whose name looks like settings / voice data.
     */
    private fun openTtsSettings() {
        val pkgs = listOf("com.google.android.tts", "com.reecedunn.espeak")
        val intents = mutableListOf<android.content.Intent>()
        for (pkg in pkgs) {
            intents += android.content.Intent(android.speech.tts.TextToSpeech.Engine.ACTION_INSTALL_TTS_DATA).setPackage(pkg)
            intents += android.content.Intent("android.speech.tts.engine.CHECK_TTS_DATA").setPackage(pkg)
            try {
                val info = packageManager.getPackageInfo(pkg, android.content.pm.PackageManager.GET_ACTIVITIES)
                info.activities?.filter { it.exported }
                    ?.sortedByDescending { a ->
                        val n = a.name.lowercase()
                        (if ("voice" in n) 2 else 0) + (if ("settings" in n) 3 else 0) + (if ("data" in n) 1 else 0)
                    }
                    ?.forEach { a -> intents += android.content.Intent().setClassName(pkg, a.name) }
            } catch (_: Throwable) {}
        }
        intents += android.content.Intent(android.speech.tts.TextToSpeech.Engine.ACTION_INSTALL_TTS_DATA)
        intents += android.content.Intent("com.android.settings.TTS_SETTINGS")
        val ok = intents.any { i ->
            try {
                if (i.resolveActivity(packageManager) == null) false
                else { startActivity(i.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)); true }
            } catch (_: Throwable) { false }
        }
        if (!ok) say(tr("مش لاقي إعدادات محرك الصوت. اتأكد إن Speech Services by Google متسطّب.",
            "Couldn't open the voice engine settings. Is Speech Services by Google installed?"), 6000, speak = false)
    }

    // ------------------------------------------------------------------ tires

    /** Pressure in psi for tire i (0 FL, 1 FR, 2 RL, 3 RR), from the standard or the TPMS property. */
    private fun tirePsi(i: Int): Float? {
        val std = repo.get("tirePressure")[CarProps.TIRE_AREAS[i]]?.takeIf { it.error == null }?.value as? Number
        std?.toFloat()?.takeIf { it in 80f..450f }?.let { return it * 0.145038f }
        val raw = (num("tpmsP${CarProps.TIRE_KEYS[i]}"))?.toFloat() ?: return null
        return when {
            raw in 80f..450f -> raw * 0.145038f      // kPa
            raw in 10f..60f -> raw                   // already psi
            raw in 0.8f..5f -> raw * 14.5038f        // bar
            else -> null
        }
    }

    /**
     * This EX2 has indirect TPMS (no pressure numbers, the car's own screen shows only a warning):
     * per-tire warning from ITPMS_TYRE_WARN (areas FL/FR/RL/RR), assumed 0 = normal.
     */
    private fun tireWarn(i: Int): Int? =
        (repo.get("itpmsWarn")[CarProps.TIRE_AREAS[i]]?.takeIf { it.error == null }?.value as? Number)?.toInt()

    private val tireNames = listOf("قدّام شمال", "قدّام يمين", "ورا شمال", "ورا يمين")

    private fun renderTires() {
        if (tireViews[0] == null) return
        if ((0..3).none { tirePsi(it) != null }) {
            tireTitle.text = tr("الكاوتش", "Tires")
            val anyWarnGlobal = (num("tireWarn")?.toInt() ?: 0) != 0
            for (i in 0..3) {
                val v = tireViews[i] ?: continue
                val w = tireWarn(i)
                val bad = w != null && w != 0
                v.text = when { w == null -> "–"; bad -> "⚠"; else -> "✓" }
                v.setTextColor(when { bad -> 0xFFE5484D.toInt(); w == null -> th.muted; else -> th.good })
                if (bad && i !in tireAlerted) {
                    tireAlerted += i
                    say(tr("خلي بالك، الكاوتش ال${tireNames[i]} ضغطه واطي.",
                        "Heads up: the ${listOf("front left", "front right", "rear left", "rear right")[i]} tire looks low."))
                }
                if (!bad) tireAlerted -= i
            }
            if (anyWarnGlobal && (0..3).none { (tireWarn(it) ?: 0) != 0 } && -1 !in tireAlerted) {
                tireAlerted += -1
                say(tr("خلي بالك، العربية بتقول إن فيه كاوتش ضغطه واطي.", "Heads up: the car reports a low tire."))
            }
            return
        }
        tireTitle.text = tr("الكاوتش · ضغط psi / حرارة", "Tires · psi / temp")
        val names = tireNames
        for (i in 0..3) {
            val psi = tirePsi(i)
            val v = tireViews[i] ?: continue
            // 0 = no reading from the sensor (parked / not transmitted yet)
            val temp = num("tpmsT${CarProps.TIRE_KEYS[i]}")?.toInt()?.takeIf { it != 0 && psi != null }
            v.text = (psi?.let { String.format(Locale.US, "%.0f", it) } ?: "–") +
                (temp?.let { "\n$it°" } ?: "")
            val low = psi != null && psi < 28f
            v.setTextColor(if (low) 0xFFE5484D.toInt() else th.text)
            if (psi != null && psi < 26f && i !in tireAlerted) {
                tireAlerted += i
                say(tr("خلي بالك، الكاوتش ال${names[i]} ضغطه واطي: ${psi.toInt()} psi.",
                    "Heads up: the ${listOf("front left", "front right", "rear left", "rear right")[i]} tire is low, ${psi.toInt()} psi."))
            }
        }
    }

    fun tiresSummary(): String = if ((0..3).none { tirePsi(it) != null })
        "(indirect TPMS, no pressure numbers) " + (0..3).joinToString(", ") { i ->
            CarProps.TIRE_KEYS[i] + " " + when (tireWarn(i)) { null -> "unknown"; 0 -> "ok"; else -> "LOW" }
        } + if ((num("tireWarn")?.toInt() ?: 0) != 0) ", car tire warning ON" else ""
    else (0..3).joinToString(", ") { i ->
        CarProps.TIRE_KEYS[i] + " " + (tirePsi(i)?.let { String.format(Locale.US, "%.0f psi", it) } ?: "?") +
            (num("tpmsT${CarProps.TIRE_KEYS[i]}")?.let { " ${it.toInt()}°" } ?: "")
    }

    private fun fmtC(c: Float) = if (c % 1f == 0f) c.toInt().toString() else String.format(Locale.US, "%.1f", c)

    // ------------------------------------------------------------------ greeting by touch

    private val namePrefs by lazy { getSharedPreferences("ex2names", MODE_PRIVATE) }

    private fun recentNames(): List<String> =
        namePrefs.getString("recent", "")!!.split("|").filter { it.isNotBlank() }

    private fun rememberName(name: String) {
        val list = (listOf(name) + recentNames().filter { it != name }).take(6)
        namePrefs.edit().putString("recent", list.joinToString("|")).apply()
    }

    /** Tap the avatar: greet someone who just got in. */
    private fun greetSheet() {
        showSheet("greet", "رحّب بحد ركب معاك") { body ->
            val names = recentNames()
            if (names.isNotEmpty()) {
                for (row in names.chunked(3)) {
                    body.addView(sheetRow(*row.map { n -> sheetButton(n) { hideSheet(); greet(n) } }.toTypedArray()),
                        lp(MATCH_PARENT, WRAP_CONTENT).apply { bottomMargin = dp(10) })
                }
            }
            val input = EditText(this).apply {
                hint = "اكتب الاسم…"
                setTextColor(th.text)
                setHintTextColor(th.muted)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f * TS)
                background = GradientDrawable().apply { cornerRadius = dpf(16f); setColor(th.inner); setStroke(dp(1), th.line) }
                setPadding(dp(18), dp(14), dp(18), dp(14))
            }
            body.addView(sheetRow(input, sheetButton("رحّب", primary = true) {
                val n = input.text.toString().trim()
                if (n.isNotEmpty()) { hideSheet(); greet(n) }
            }), lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(4) })
            body.addView(text(14f, th.muted, value = "أو دوس زرار الكلام في الدريكسيون وقول: «قول أهلاً وسهلاً يا …»")
                .apply { setPadding(0, dp(12), 0, 0) })
        }
    }

    private fun greet(name: String) {
        rememberName(name)
        val fem = IntentParser.isFemale(name)
        avatar.waving = true
        handler.postDelayed({ avatar.waving = false }, 5000)
        say(tr("أهلاً وسهلاً يا $name، إزيك؟ ${if (fem) "نوّرتي" else "نوّرت"} العربية!", "Welcome, $name! How are you? Glad to have you in the car!"), 7000)
    }

    private fun connectByVoice(name: String) {
        if (!wifi.isEnabled) wifi.setEnabled(true)
        val net = wifi.findByName(name)
        if (net == null) {
            wifi.scan()
            say("مش لاقي شبكة اسمها «$name». هدوّر تاني، جرّب كمان شوية.")
            return
        }
        if (!net.secured || net.saved) {
            wifi.connect(net.ssid, null)
            say("بوصّلك بـ${net.ssid}.")
        } else {
            say("الشبكة ${net.ssid} عليها باسورد، اكتبه في الشاشة.")
            askPassword(net.ssid)
        }
    }

    // ------------------------------------------------------------------ in-app sheet (glass panel)

    private lateinit var sheetScrim: FrameLayout
    private var rootFrame: FrameLayout? = null
    private var browser: BrowserPanel? = null

    /** In-app browser over everything (video covered while moving, audio continues). */
    private fun openBrowser(url: String = "https://m.youtube.com") {
        val root = rootFrame ?: return
        if (browser == null) {
            val b = BrowserPanel(this, { dp(it) }, TS, th.accent) {
                browser?.let { root.removeView(it) }
                browser = null
            }
            browser = b
            root.addView(b, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        }
        browser?.load(url)
        render()
    }
    private lateinit var sheetTitle: TextView
    private lateinit var sheetBody: LinearLayout
    private var sheetKind = ""

    private fun buildSheet(): View {
        sheetScrim = FrameLayout(this).apply {
            setBackgroundColor(0x99000000.toInt())
            visibility = View.GONE
            isClickable = true
            setOnClickListener { hideSheet() }
        }
        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = GradientDrawable().apply {
                cornerRadius = dpf(26f)
                setColor(if (isNight) 0xF2111A24.toInt() else 0xF5FFFFFF.toInt())
                setStroke(dp(1), th.line)
            }
            setPadding(dp(24), dp(18), dp(24), dp(20))
            isClickable = true   // taps inside don't close it
        }
        val head = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        sheetTitle = text(22f, th.text, bold = true)
        head.addView(sheetTitle, lp(0, WRAP_CONTENT, 1f))
        head.addView(sheetButton("✕") { hideSheet() }, lp(dp(52), dp(52)))
        panel.addView(head)
        sheetBody = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        panel.addView(ScrollView(this).apply { addView(sheetBody) }, lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(12) })
        val w = (resources.displayMetrics.widthPixels * 0.6f).toInt()
        sheetScrim.addView(panel, FrameLayout.LayoutParams(w, WRAP_CONTENT, Gravity.CENTER).apply {
            topMargin = dp(30); bottomMargin = dp(30)
        })
        return sheetScrim
    }

    private fun showSheet(kind: String, title: String, build: (LinearLayout) -> Unit) {
        sheetKind = kind
        sheetTitle.text = Lang.t(title)
        sheetBody.removeAllViews()
        build(sheetBody)
        sheetScrim.visibility = View.VISIBLE
    }

    private fun hideSheet() {
        sheetScrim.visibility = View.GONE
        sheetKind = ""
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        when {
            browser != null -> browser?.close()
            ::sheetScrim.isInitialized && sheetScrim.visibility == View.VISIBLE -> hideSheet()
            ::overlay.isInitialized && overlay.visibility == View.VISIBLE -> showPanel(null)
            else -> @Suppress("DEPRECATION") super.onBackPressed()
        }
    }

    private fun sheetButton(label: String, primary: Boolean = false, onClick: () -> Unit) = TextView(this).apply {
        text = Lang.t(label)
        gravity = Gravity.CENTER
        setTextColor(if (primary) 0xFF04121F.toInt() else th.text)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f * TS)
        typeface = Typeface.DEFAULT_BOLD
        background = GradientDrawable().apply {
            cornerRadius = dpf(18f)
            setColor(if (primary) th.accent else th.inner)
            setStroke(dp(1), if (primary) th.accent else th.line)
        }
        setPadding(dp(18), dp(12), dp(18), dp(12))
        isClickable = true
        setOnClickListener { onClick() }
    }

    private fun sheetRow(vararg views: View): LinearLayout = LinearLayout(this).apply {
        orientation = LinearLayout.HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
        views.forEachIndexed { i, v -> addView(v, lp(0, WRAP_CONTENT, 1f).apply { if (i > 0) marginStart = dp(12) }) }
    }

    private fun sheetConfirm(question: String, yes: () -> Unit) {
        showSheet("confirm", question) { body ->
            body.addView(sheetRow(
                sheetButton("لأ") { hideSheet() },
                sheetButton("أيوه", primary = true) { hideSheet(); yes() },
            ), lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(8) })
        }
    }

    // ------------------------------------------------------------------ Wi-Fi sheet

    private fun openWifiDialog() {
        wifi.scan()
        showSheet("wifi", "الواي فاي") { refreshWifiBody(it) }
    }

    private fun refreshWifiDialog() {
        if (::sheetScrim.isInitialized && sheetKind == "wifi" && sheetScrim.visibility == View.VISIBLE) {
            sheetBody.removeAllViews()
            refreshWifiBody(sheetBody)
        }
    }

    private fun refreshWifiBody(body: LinearLayout) {
        val on = wifi.isEnabled
        body.addView(sheetRow(
            sheetButton(if (on) "الواي فاي شغّال ✓" else "الواي فاي مقفول", primary = on) {
                wifi.setEnabled(!on)
                handler.postDelayed({ wifi.scan(); refreshWifiDialog() }, 1500)
            },
            sheetButton("⟳  دوّر تاني") { wifi.scan(); say("بدوّر على شبكات…", 2000, speak = false) },
        ))
        if (!on) return
        val current = wifi.currentSsid()
        val nets = wifi.networks()
        if (nets.isEmpty()) {
            body.addView(text(17f, th.muted, value = "بدوّر على شبكات…").apply { setPadding(0, dp(18), 0, dp(6)) })
        }
        for (n in nets.take(14)) {
            val row = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
                background = GradientDrawable().apply {
                    cornerRadius = dpf(16f)
                    setColor(if (n.ssid == current) th.activeBg else th.inner)
                    setStroke(dp(1), if (n.ssid == current) th.accent else th.line)
                }
                setPadding(dp(18), dp(14), dp(18), dp(14))
                isClickable = true
                setOnClickListener {
                    if (n.ssid == current) return@setOnClickListener
                    if (!n.secured || n.saved) { wifi.connect(n.ssid, null); say("بوصّلك بـ${n.ssid}.", 3000, speak = false); hideSheet() }
                    else askPassword(n.ssid)
                }
            }
            row.addView(text(17f, th.accent, value = "▂▄▆█".take(n.level + 1)), lp(dp(60), WRAP_CONTENT))
            row.addView(text(18f, th.text, bold = n.ssid == current, value = n.ssid), lp(0, WRAP_CONTENT, 1f))
            val tag = when { n.ssid == current -> "متوصل ✓"; n.saved -> "محفوظة"; else -> "" }
            if (tag.isNotEmpty()) row.addView(text(14f, th.muted, value = tag).apply { setPadding(dp(10), 0, dp(10), 0) })
            if (n.secured) row.addView(text(16f, th.muted, value = "🔒"))
            body.addView(row, lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(10) })
        }
    }

    private fun askPassword(ssid: String) {
        showSheet("password", ssid) { body ->
            val input = EditText(this).apply {
                hint = "الباسورد"
                setTextColor(th.text)
                setHintTextColor(th.muted)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f * TS)
                inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD
                background = GradientDrawable().apply { cornerRadius = dpf(16f); setColor(th.inner); setStroke(dp(1), th.line) }
                setPadding(dp(18), dp(14), dp(18), dp(14))
            }
            body.addView(input, lp(MATCH_PARENT, WRAP_CONTENT))
            body.addView(sheetRow(
                sheetButton("رجوع") { openWifiDialog() },
                sheetButton("اتصل", primary = true) {
                    val ok = wifi.connect(ssid, input.text.toString())
                    say(if (ok) "بوصّلك بـ$ssid…" else "ما عرفتش أتصل بـ$ssid.", 4000, speak = false)
                    hideSheet()
                },
            ), lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(14) })
            input.requestFocus()
        }
    }

    // ------------------------------------------------------------------ doors sheet

    private fun doorsDialog() {
        showSheet("doors", "الأبواب والشنطة") { body ->
            body.addView(text(15f, th.muted, value = "بيشتغلوا والعربية راكنة بس (P والسرعة 0)"))
            fun guarded(a: () -> Unit) {
                if (!repo.isParked()) { hideSheet(); say("مش هينفع دلوقتي — اركن الأول وحط على P."); return }
                a()
            }
            body.addView(sheetRow(
                sheetButton("🔒  اقفل العربية", primary = true) { guarded { hideSheet(); control { repo.setDoorsLocked(true) } } },
                sheetButton("🔓  افتح العربية") { guarded { sheetConfirm("تفتح العربية؟") { control { repo.setDoorsLocked(false) } } } },
            ), lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(14) })
            body.addView(sheetButton("افتح الشنطة") { guarded { sheetConfirm("تفتح الشنطة؟") { control { repo.openTrunk() } } } },
                lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(12) })
        }
    }

    private fun render() {
        if (!::clockView.isInitialized) return
        // Browser: hide the video above ~5 km/h (audio keeps playing).
        browser?.setMoving(((repo.value("speed") as? Number)?.toFloat() ?: 0f) > 1.4f)
        val now = Date()
        val loc = if (Lang.en) Locale.US else Locale("ar", "EG")
        clockView.text = SimpleDateFormat("h:mm", loc).format(now)
        dateView.text = SimpleDateFormat("EEEE d MMMM", loc).format(now)

        val mode = weatherOverride ?: autoSky()
        weather.mode = mode
        val outside = outsideTemp()
        val modeName = when (mode) {
            WeatherView.Mode.SUN -> "مشمس"; WeatherView.Mode.CLOUD -> "غيوم"
            WeatherView.Mode.RAIN -> "مطر"; WeatherView.Mode.NIGHT -> "ليل"
        }
        skyLine.text = Lang.t(modeName) + (outside?.let { String.format(Locale.US, tr(" · برّه %.0f°", " · outside %.0f°"), it) } ?: "")
        wifiChip.text = wifiText()

        // battery / range
        val pct = num("socPct")?.toFloat()?.takeIf { it > 0f && it <= 100f }
        ring.fraction = (pct ?: 0f) / 100f
        ring.color = when {
            pct == null -> th.muted
            pct < 20f -> 0xFFE5484D.toInt()
            pct < 40f -> th.warm
            else -> th.good
        }
        batteryPct.text = pct?.let { String.format(Locale.US, "%.0f٪", it) } ?: "–"
        rangeView.text = num("range")?.let { String.format(Locale.US, "%d", it.toInt()) } ?: "–"
        val odo = num("odo")?.takeIf { it.toFloat() > 0f } ?: num("bmsOdo")
        val trip = repo.get("driveMileage")[2]?.takeIf { it.error == null }?.value as? Number
        odoView.text = tr("العداد ", "ODO ") + (odo?.let { String.format(Locale.US, "%.0f", it.toFloat()) } ?: "–") +
            tr("  ·  الرحلة ", "  ·  Trip ") + (trip?.let { String.format(Locale.US, "%.1f", it.toFloat()) } ?: "–")
        outsideView.text = outside?.let { String.format(Locale.US, "%.0f°", it) } ?: "–"

        // doors (verified: 1 locked, 0 unlocked)
        val doorNames = mapOf(0x1 to "قدّام شمال", 0x4 to "قدّام يمين", 0x10 to "ورا شمال", 0x40 to "ورا يمين")
        val perDoor = repo.get("doorLock").values.filter { it.error == null && it.value is Number }
        doorsView.text = when {
            perDoor.isEmpty() -> "–"
            perDoor.all { (it.value as Number).toInt() == 1 } -> Lang.t("مقفولة")
            perDoor.none { (it.value as Number).toInt() == 1 } -> Lang.t("مفتوحة")
            else -> perDoor.filter { (it.value as Number).toInt() != 1 }
                .joinToString(tr("، ", ", ")) { Lang.t(doorNames[it.areaId] ?: "?") } + tr(" مفتوح", " open")
        }

        renderTires()

        // windows (0 closed … 100 open)
        val win = repo.get("windowPos")
        var anyOpen = false
        for ((area, slider) in windowSliders) {
            val v = (win[area]?.takeIf { it.error == null }?.value as? Number)?.toInt()?.coerceIn(0, 100) ?: 0
            if (v > 2) anyOpen = true
            slider.position = v
        }
        windowsStatus.text = Lang.t(if (anyOpen) "فيه إزاز مفتوح" else "كله مقفول")
        windowsStatus.setTextColor(if (anyOpen) th.warm else th.good)

        // climate
        val fan = num("fan")?.toInt() ?: 0
        val ac = on("acOn")
        val hvacOn = fan > 0 || ac
        powerChip.text = if (hvacOn) tr("شغّال", "On") else tr("مقفول", "Off")
        powerChip.background = pill(if (hvacOn) th.accent else Color.TRANSPARENT, if (hvacOn) th.accent else th.line)
        powerChip.setTextColor(if (hvacOn) 0xFF04121F.toInt() else th.text)

        val rawTemp = repo.get("tempSet")[CarProps.AREA_SEAT_ROW1_LEFT]
            ?.takeIf { it.error == null && it.source == "poll" }?.value as? Number
        val c = stableTempC(rawTemp?.toFloat())
        tempView.text = c?.let { if (it % 1f == 0f) String.format(Locale.US, "%.0f°", it) else String.format(Locale.US, "%.1f°", it) } ?: "–"
        tempBar.fraction = c?.let { (it - CarProps.TEMP_C_MIN) / (CarProps.TEMP_C_MAX - CarProps.TEMP_C_MIN) } ?: 0.5f
        fanLabel.text = "$fan / ${CarProps.FAN_MAX}"
        fanBars.level = fan
        styleToggle(acTile, ac)
        styleToggle(recircTile, on("recirc"))

        val last = repo.writeLog().lineSequence().firstOrNull()
        lastCmdView.text = last?.let { "آخر أمر: ${it.substringAfter("  ").trim()}" }
            ?: if (repo.writesEnabled) "التحكم مفعّل" else "دوس على أي زرار تحكم وهيسألك تفعّله"

        // bubble
        val nowMs = System.currentTimeMillis()
        bubble.text = if (bubbleOverride != null && nowMs < bubbleUntil) bubbleOverride else {
            bubbleOverride = null
            val h = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
            val greet = Lang.t(if (h in 5..11) "صباح الخير" else "مساء الخير")
            val parts = mutableListOf<String>()
            pct?.let { parts += String.format(Locale.US, tr("البطارية %.0f٪", "battery %.0f%%"), it) }
            num("range")?.let { parts += tr("فاضل ${it.toInt()} كم", "${it.toInt()} km left") }
            if (parts.isEmpty()) "$greet!" else "$greet! " + parts.joinToString(tr(" و", ", ")) + "."
        }

        // maintenance overlay
        if (overlay.visibility == View.VISIBLE) {
            statusView.text = (if (repo.connected) "● " else "○ ") + repo.status +
                "   |   ${voice.ttsStatus} · ${voice.sttStatus} · ${avatar.status} · ${weatherSvc.status}" +
                (if (lastKey.isNotEmpty()) "   |   $lastKey" else "") +
                (if (repo.lastVoiceKey.isNotEmpty()) "   |   ${repo.lastVoiceKey}" else "")
            if (diagScroll.visibility == View.VISIBLE) diagView.text = repo.diagnostics()
            if (ctrlScroll.visibility == View.VISIBLE) {
                logView.text = repo.writeLog().ifEmpty { "(لسه مفيش أوامر)" }
                enableBtn.text = if (repo.writesEnabled) "✅ التحكم مفعّل — دوس للإيقاف" else "🔒 تفعيل التحكم"
                fanNowView.text = "المروحة: $fan"
                tempNowView.text = "الحرارة: ${c?.let { String.format(Locale.US, "%.1f°", it) } ?: "–"}"
            }
        }
    }

    /** Show the new temperature immediately, then send it. */
    private fun tapTemp(delta: Float) {
        val c = ((shownC ?: 22f) + delta).coerceIn(CarProps.TEMP_C_MIN, CarProps.TEMP_C_MAX)
        shownC = c
        lastRaw = CarProps.tempCToRaw(c)
        repo.setTemp(c)
        render()
    }

    /**
     * Outside temperature: internet weather (fresh < 2 h) first, then the A/C ambient sensor if
     * valid. The standard property is a constant 25 on this car, so it is never shown.
     */
    private fun outsideTemp(): Float? {
        val w = if (::weatherSvc.isInitialized) weatherSvc.current else null
        if (w != null && System.currentTimeMillis() - w.timeMs < 2 * 3600_000L) return w.tempC
        val invalid = repo.value("ambientInvalid").let { it == true || (it as? Number)?.toInt() == 1 }
        val amb = num("ambient")?.toFloat()
        if (!invalid && amb != null && amb > -40f && amb < 60f && amb != 0f && amb != 25f) return amb
        return null
    }

    /** Sky from the internet weather when available, else day/night only. */
    private fun autoSky(): WeatherView.Mode {
        val w = if (::weatherSvc.isInitialized) weatherSvc.current else null
        return when (w?.sky) {
            com.zad.ex2voice.car.WeatherService.Sky.RAIN -> WeatherView.Mode.RAIN
            com.zad.ex2voice.car.WeatherService.Sky.CLOUDY -> WeatherView.Mode.CLOUD
            else -> if (isNight) WeatherView.Mode.NIGHT else WeatherView.Mode.SUN
        }
    }

    private var lastRaw: Float? = null
    private var shownC: Float? = null

    /** Car stores a step index (°C = 17 + raw/2); show only once the same raw repeats. */
    private fun stableTempC(raw: Float?): Float? {
        if (raw == null) return shownC
        if (raw == lastRaw && raw in 0f..30f) shownC = CarProps.tempRawToC(raw)
        lastRaw = raw
        return shownC
    }

    private fun wifiText(): String = try {
        @Suppress("DEPRECATION")
        val wm = applicationContext.getSystemService(WIFI_SERVICE) as WifiManager
        if (!wm.isWifiEnabled) Lang.t("واي فاي مقفول") else {
            @Suppress("DEPRECATION")
            val ssid = wm.connectionInfo?.ssid?.trim('"')
            if (ssid.isNullOrBlank() || ssid == "<unknown ssid>") Lang.t("واي فاي · مش متوصل") else ssid
        }
    } catch (t: Throwable) { "واي فاي" }

    // ------------------------------------------------------------------ control

    /** Writes are experimental: ask once per app start before the first command. */
    private fun control(action: () -> Unit) {
        if (repo.writesEnabled) { action(); return }
        sheetConfirm("تفعّل التحكم في العربية لحد ما تقفل التطبيق؟") { repo.writesEnabled = true; action(); render() }
    }

    private fun windowsDialog() {
        val all = listOf(
            CarProps.AREA_WIN_FL to "قدّام شمال", CarProps.AREA_WIN_FR to "قدّام يمين",
            CarProps.AREA_WIN_RL to "ورا شمال", CarProps.AREA_WIN_RR to "ورا يمين",
        )
        showSheet("windows", "الإزاز") { body ->
            body.addView(sheetRow(
                sheetButton("اقفل الكل") { hideSheet(); control { all.forEach { (a, n) -> repo.setWindow(a, n, 0) } } },
                sheetButton("افتح الكل", primary = true) { hideSheet(); control { all.forEach { (a, n) -> repo.setWindow(a, n, 100) } } },
            ))
            for ((a, n) in all) {
                body.addView(sheetRow(
                    text(18f, th.text, value = n),
                    sheetButton("اقفل") { hideSheet(); control { repo.setWindow(a, n, 0) } },
                    sheetButton("افتح") { hideSheet(); control { repo.setWindow(a, n, 100) } },
                ), lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(12) })
            }
        }
    }

    // ------------------------------------------------------------------ building blocks

    /** The head unit has a low density, so everything is scaled up (layout ×UI, text ×TS). */
    private val UI = 1.3f
    private val TS = 1.45f
    private fun dp(v: Int): Int = (v * resources.displayMetrics.density * UI).toInt()
    private fun dpf(v: Float): Float = v * resources.displayMetrics.density * UI

    private fun pill(fill: Int, stroke: Int, radius: Float = dpf(22f)) = GradientDrawable().apply {
        cornerRadius = radius
        setColor(fill)
        setStroke(dp(1), stroke)
    }

    private fun glass(radius: Float = dpf(22f)) = GradientDrawable().apply {
        cornerRadius = radius
        setColor(th.card)
        setStroke(dp(1), th.line)
    }

    private fun card(): LinearLayout = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        background = glass()
        setPadding(dp(18), dp(14), dp(18), dp(14))
    }

    private fun text(sizeSp: Float, color: Int = th.text, bold: Boolean = false, value: String = "–") =
        TextView(this).apply {
            text = Lang.t(value)
            setTextColor(color)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp * TS)
            if (bold) typeface = Typeface.DEFAULT_BOLD
            includeFontPadding = false
        }

    private fun roundButton(label: String, onClick: () -> Unit) = TextView(this).apply {
        text = label
        gravity = Gravity.CENTER
        setTextColor(th.text)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f * TS)
        background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(th.inner)
            setStroke(dp(1), th.line)
        }
        isClickable = true
        setOnClickListener { onClick() }
    }

    private fun styleToggle(v: TextView, active: Boolean) {
        v.background = GradientDrawable().apply {
            cornerRadius = dpf(18f)
            setColor(if (active) th.activeBg else th.card)
            setStroke(dp(1), if (active) th.accent else th.line)
        }
        v.setTextColor(if (active) th.text else th.muted)
    }

    private fun lp(w: Int, h: Int, weight: Float = 0f) = LinearLayout.LayoutParams(w, h, weight)

    // ------------------------------------------------------------------ UI

    private fun buildUi(): View {
        val root = FrameLayout(this).apply { layoutDirection = View.LAYOUT_DIRECTION_RTL }
        weather = WeatherView(this)
        root.addView(weather, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))

        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(32), dp(22), dp(32), dp(34))
        }
        content.addView(buildTopBar(), lp(MATCH_PARENT, WRAP_CONTENT))

        val main = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        main.addView(buildVehicleColumn(), lp(0, MATCH_PARENT, 0.95f))
        main.addView(buildCenter(), lp(0, MATCH_PARENT, 1.15f).apply { marginStart = dp(20); marginEnd = dp(20) })
        main.addView(buildClimateColumn(), lp(0, MATCH_PARENT, 1.05f))
        content.addView(main, lp(MATCH_PARENT, 0, 1f).apply { topMargin = dp(16) })
        root.addView(content, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))

        root.addView(buildSheet(), FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        rootFrame = root
        overlay = buildOverlay()
        root.addView(overlay, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        render()
        return root
    }

    private fun buildTopBar(): View {
        val bar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        clockView = text(52f, Color.WHITE, bold = true).apply { setShadowLayer(12f, 0f, 2f, 0x66000000) }
        bar.addView(clockView)
        val dateCol = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(18), 0, dp(18), 0) }
        dateView = text(19f, Color.WHITE, bold = true).apply { setShadowLayer(10f, 0f, 2f, 0x66000000) }
        skyLine = text(15f, 0xE6FFFFFF.toInt()).apply { setShadowLayer(10f, 0f, 2f, 0x66000000) }
        dateCol.addView(dateView)
        dateCol.addView(skyLine, lp(WRAP_CONTENT, WRAP_CONTENT).apply { topMargin = dp(6) })
        bar.addView(dateCol)
        bar.addView(View(this), lp(0, 1, 1f))

        wifiChip = text(15f, th.text).apply {
            background = glass(dpf(22f))
            setPadding(dp(16), dp(10), dp(16), dp(10))
            isClickable = true
            setOnClickListener { openWifiDialog() }
        }
        bar.addView(text(15f, Color.WHITE, bold = true, value = "▶ YouTube").apply {
            background = GradientDrawable().apply { cornerRadius = dpf(22f); setColor(0xCCE5484D.toInt()) }
            setPadding(dp(16), dp(10), dp(16), dp(10))
            isClickable = true
            setOnClickListener { openBrowser() }
        }, lp(WRAP_CONTENT, WRAP_CONTENT).apply { marginEnd = dp(10) })
        bar.addView(wifiChip)
        val gear = text(20f, th.text, value = "⚙").apply {
            gravity = Gravity.CENTER
            background = glass(dpf(24f))
            isClickable = true
            setOnClickListener { v -> settingsMenu(v) }
        }
        bar.addView(gear, lp(dp(48), dp(48)).apply { marginStart = dp(10) })
        return bar
    }

    private fun settingsMenu(anchor: View) {
        val m = PopupMenu(this, anchor)
        m.menu.add(0, 1, 0, Lang.t("التحكم والسجل (صيانة)"))
        m.menu.add(0, 2, 1, Lang.t("Diagnostics"))
        m.menu.add(0, 3, 2, Lang.t(if (repo.writesEnabled) "إيقاف التحكم" else "تفعيل التحكم"))
        m.menu.add(0, 10, 9, if (Lang.en) "اللغة: العربية" else "Language: English")
        m.menu.add(0, 11, 10, tr("تنزيل صوت للمحرك (إعدادات النطق)", "Voice engine settings / download voice"))
        m.menu.add(0, 12, 11, tr("المساعد الذكي (Claude): " + (if (assistant.ready) "شغّال ✓" else "حط المفتاح"),
            "AI assistant (Claude): " + (if (assistant.ready) "on ✓" else "add API key")))
        m.menu.add(0, 13, 12, tr("كاميرا النقطة العميا (الإشارات)", "Blind-spot cameras (turn signals)"))
        m.menu.add(0, 14, 13, tr("فحص نظام الكاميرات (للداش كام)", "Camera system scan (dashcam)"))
        m.menu.add(0, 15, 14, tr("التحكم من الموبايل 📱", "Phone control 📱"))
        m.menu.add(0, 4, 3, Lang.t("غيّر الجو (تجربة)"))
        m.menu.add(0, 5, 4, Lang.t("اختبار الصوت (زي زرار الدريكسيون)"))
        m.menu.add(0, 6, 5, Lang.t("حالة الصوت"))
        m.menu.add(0, 7, 6, Lang.t("حالة الأفاتار / إعادة تجربة الـ3D"))
        if (!voice.recognitionAvailable && !voice.vosk.hasModel) m.menu.add(0, 8, 7, tr("تنزيل موديل الصوت (حوالي 300 ميجا)", "Download English voice model (~40 MB)"))
        if (voice.vosk.hasModel) m.menu.add(0, 9, 8, tr("مصدر المايك: ${voice.vosk.sourceName} (دوس للتغيير)", "Mic source: ${voice.vosk.sourceName} (tap to change)"))
        m.setOnMenuItemClickListener { item ->
            when (item.itemId) {
                1 -> showPanel(ctrlScroll)
                2 -> showPanel(diagScroll)
                3 -> { repo.writesEnabled = !repo.writesEnabled; render() }
                5 -> voice.listen()
                7 -> { Avatar3DView.reset(this); say("${avatar.status}. لو كان مقفول، هيتجرّب تاني المرة الجاية اللي تفتح فيها التطبيق.", 8000, speak = false) }
                6 -> say("${voice.ttsStatus} · ${voice.sttStatus} · ${repo.voiceKeyStatus} · ${repo.lastVoiceKey}", 10000, speak = false)
                8 -> downloadVoiceModel()
                12 -> aiKeyDialog()
                13 -> blindSpotSetup()
                14 -> cameraScan()
                15 -> remoteDialog()
                11 -> openTtsSettings()
                10 -> {
                    Lang.set(this, !Lang.en)
                    voice.applyLanguage()
                    setContentView(buildUi())
                    render()
                }
                9 -> say("مصدر المايك بقى ${voice.vosk.nextSource()}. جرّب «اختبار الصوت» وشوف الشرطات بتتحرك مع صوتك.", 7000, speak = false)
                4 -> {
                    val order = listOf(null, WeatherView.Mode.SUN, WeatherView.Mode.CLOUD, WeatherView.Mode.RAIN, WeatherView.Mode.NIGHT)
                    weatherOverride = order[(order.indexOf(weatherOverride) + 1) % order.size]
                    say(when (weatherOverride) {
                        null -> "الجو رجع تلقائي."; WeatherView.Mode.SUN -> "مشمس."
                        WeatherView.Mode.CLOUD -> "غيوم."; WeatherView.Mode.RAIN -> "مطر."; WeatherView.Mode.NIGHT -> "ليل."
                    }, 2000)
                }
            }
            true
        }
        m.show()
    }

    private fun buildVehicleColumn(): View {
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }

        // battery + range
        val bat = card().apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        val ringBox = FrameLayout(this)
        ring = RingView(this).apply { trackColor = th.line }
        ringBox.addView(ring, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        batteryPct = text(24f, th.text, bold = true).apply { gravity = Gravity.CENTER }
        ringBox.addView(batteryPct, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        bat.addView(ringBox, lp(dp(104), dp(104)))
        val batTexts = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(16), 0, 0, 0) }
        batTexts.addView(text(14f, th.muted, value = "البطارية · المسافة المتبقية"))
        val rangeRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.BOTTOM }
        rangeView = text(42f, th.text, bold = true)
        rangeRow.addView(rangeView)
        rangeRow.addView(text(17f, th.muted, value = " كم"))
        batTexts.addView(rangeRow, lp(WRAP_CONTENT, WRAP_CONTENT).apply { topMargin = dp(6) })
        odoView = text(13f, th.muted)
        batTexts.addView(odoView, lp(WRAP_CONTENT, WRAP_CONTENT).apply { topMargin = dp(6) })
        bat.addView(batTexts)
        col.addView(bat, lp(MATCH_PARENT, WRAP_CONTENT))

        // outside temp + doors
        val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        val out = card()
        out.addView(text(14f, th.muted, value = "الحرارة برّه"))
        outsideView = text(32f, th.text, bold = true)
        out.addView(outsideView, lp(WRAP_CONTENT, WRAP_CONTENT).apply { topMargin = dp(8) })
        row.addView(out, lp(0, WRAP_CONTENT, 1f))
        val doors = card()   // status only — the car locks/unlocks the doors by itself
        doors.addView(text(14f, th.muted, value = "الأبواب"))
        doorsView = text(22f, th.text, bold = true)
        doors.addView(doorsView, lp(WRAP_CONTENT, WRAP_CONTENT).apply { topMargin = dp(10) })
        row.addView(doors, lp(0, WRAP_CONTENT, 1f).apply { marginStart = dp(12) })
        // tires: 2×2 like the car seen from above (front row on top)
        val tires = card()
        tireTitle = text(14f, th.muted, value = tr("الكاوتش · ضغط psi / حرارة", "Tires · psi / temp"))
        tires.addView(tireTitle)
        for (r in 0..1) {
            val tr0 = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
            for (c in 0..1) {
                val i = r * 2 + c
                tireViews[i] = text(20f, th.text, bold = true).apply { gravity = Gravity.CENTER }
                tr0.addView(tireViews[i], lp(0, WRAP_CONTENT, 1f))
            }
            tires.addView(tr0, lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(4) })
        }
        row.addView(tires, lp(0, WRAP_CONTENT, 1.3f).apply { marginStart = dp(12) })
        col.addView(row, lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(12) })

        // windows: 4 draggable windows (up = close, down = open), sent on release
        val wcard = card()
        val head = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        head.addView(text(17f, th.text, bold = true, value = "الإزاز"))
        windowsStatus = text(14f, th.good).apply { setPadding(dp(10), 0, dp(10), 0) }
        head.addView(windowsStatus)
        head.addView(View(this), lp(0, 1, 1f))
        head.addView(text(14f, th.text, value = "الكل ▾").apply {
            background = pill(th.inner, th.line, dpf(14f))
            setPadding(dp(12), dp(6), dp(12), dp(6))
            isClickable = true
            setOnClickListener { windowsDialog() }
        })
        wcard.addView(head)
        val sliders = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        val names = listOf(
            Triple(CarProps.AREA_WIN_FL, "السواق", "قدّام شمال"), Triple(CarProps.AREA_WIN_FR, "الراكب", "قدّام يمين"),
            Triple(CarProps.AREA_WIN_RL, "ورا ش", "ورا شمال"), Triple(CarProps.AREA_WIN_RR, "ورا ي", "ورا يمين"),
        )
        names.forEachIndexed { i, (area, short, full) ->
            val v = WindowSliderView(this, Lang.t(short)).apply {
                closedText = tr("مقفول", "Closed")
                percentSign = tr("٪", "%")
                frameColor = th.line or 0x40000000
                glassColor = th.accent
                textColor = th.text
                mutedColor = th.muted
                slantRight = i % 2 == 1
                onSet = { pos -> control { repo.setWindow(area, full, pos) } }
            }
            windowSliders[area] = v
            sliders.addView(v, lp(0, MATCH_PARENT, 1f).apply { if (i > 0) marginStart = dp(8) })
        }
        wcard.addView(sliders, lp(MATCH_PARENT, 0, 1f).apply { topMargin = dp(10) })
        col.addView(wcard, lp(MATCH_PARENT, 0, 1f).apply { topMargin = dp(12) })
        return col
    }

    private fun buildCenter(): View {
        val box = FrameLayout(this)
        avatar = Avatar3DView(this).apply {
            isClickable = true
            setOnClickListener { greetSheet() }
        }
        box.addView(avatar, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT).apply { topMargin = dp(70) })
        bubble = text(19f, th.text).apply {
            gravity = Gravity.CENTER
            setLineSpacing(0f, 1.25f)
            background = GradientDrawable().apply {
                cornerRadii = floatArrayOf(dpf(22f), dpf(22f), dpf(22f), dpf(22f), dpf(22f), dpf(22f), dpf(6f), dpf(6f))
                setColor(th.card)
                setStroke(dp(1), th.line)
            }
            setPadding(dp(20), dp(14), dp(20), dp(14))
            maxWidth = dp(460)
        }
        box.addView(bubble, FrameLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT, Gravity.TOP or Gravity.CENTER_HORIZONTAL))
        return box
    }

    private fun buildClimateColumn(): View {
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val cl = card()

        val head = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        head.addView(text(19f, th.text, bold = true, value = "التكييف"))
        head.addView(View(this), lp(0, 1, 1f))
        powerChip = text(15f, th.text, bold = true).apply {
            gravity = Gravity.CENTER
            setPadding(dp(18), dp(10), dp(18), dp(10))
            isClickable = true
            setOnClickListener { val f = num("fan")?.toInt() ?: 0; control { repo.setPower(!(f > 0 || on("acOn"))) } }
        }
        head.addView(powerChip)
        cl.addView(head)

        // temperature: + [value] −  (RTL: first child is on the right)
        val tRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        tRow.addView(roundButton("−") { control { tapTemp(-1f) } }, lp(dp(52), dp(52)))
        tempView = text(52f, th.warm, bold = true).apply { gravity = Gravity.CENTER }
        tRow.addView(tempView, lp(0, WRAP_CONTENT, 1f))
        tRow.addView(roundButton("+") { control { tapTemp(+1f) } }, lp(dp(52), dp(52)))
        cl.addView(View(this), lp(1, 0, 1f))   // spread the sections over the card height
        cl.addView(tRow, lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(14) })
        tempBar = TempBarView(this).apply { knobBorder = th.card or 0xFF000000.toInt() }
        cl.addView(tempBar, lp(MATCH_PARENT, dp(24)).apply { topMargin = dp(12) })
        val labels = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; layoutDirection = View.LAYOUT_DIRECTION_LTR }
        labels.addView(text(13f, th.muted, value = "بارد"))
        labels.addView(View(this), lp(0, 1, 1f))
        labels.addView(text(13f, th.muted, value = "سخن"))
        cl.addView(labels, lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(4) })

        // fan
        val fHead = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        fHead.addView(text(14f, th.muted, value = "سرعة المروحة"))
        fHead.addView(View(this), lp(0, 1, 1f))
        fanLabel = text(14f, th.text, bold = true)
        fHead.addView(fanLabel)
        cl.addView(View(this), lp(1, 0, 1f))
        cl.addView(fHead, lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(16) })
        val fRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        fRow.addView(roundButton("−") { control { repo.setFan((num("fan")?.toInt() ?: 1) - 1) } }, lp(dp(44), dp(44)))
        fanBars = FanBarsView(this).apply { max = CarProps.FAN_MAX; onColor = th.accent; offColor = th.line }
        fRow.addView(fanBars, lp(0, dp(40), 1f).apply { marginStart = dp(12); marginEnd = dp(12) })
        fRow.addView(roundButton("+") { control { repo.setFan((num("fan")?.toInt() ?: 0) + 1) } }, lp(dp(44), dp(44)))
        cl.addView(fRow, lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(8) })
        cl.addView(View(this), lp(1, 0, 1f))
        col.addView(cl, lp(MATCH_PARENT, 0, 1f))

        // A/C + recirculation
        val toggles = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        acTile = text(17f, th.text, bold = true, value = "❄  A/C").apply {
            gravity = Gravity.CENTER
            isClickable = true
            setOnClickListener { control { repo.setAc(!on("acOn")) } }
        }
        recircTile = text(17f, th.text, bold = true, value = "⟲  تدوير الهوا").apply {
            gravity = Gravity.CENTER
            isClickable = true
            setOnClickListener { control { repo.setRecirc(!on("recirc")) } }
        }
        toggles.addView(acTile, lp(0, dp(64), 1f))
        toggles.addView(recircTile, lp(0, dp(64), 1f).apply { marginStart = dp(12) })
        col.addView(toggles, lp(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(12) })

        lastCmdView = text(13f, th.muted).apply {
            background = glass(dpf(16f))
            setPadding(dp(14), dp(10), dp(14), dp(10))
            maxLines = 2
        }
        // "Last command" lives in ⚙️ → التحكم والسجل; failures are said in the bubble.
        return col
    }

    // ------------------------------------------------------------------ maintenance overlay

    private fun showPanel(which: View?) {
        overlay.visibility = if (which == null) View.GONE else View.VISIBLE
        diagScroll.visibility = if (which === diagScroll) View.VISIBLE else View.GONE
        ctrlScroll.visibility = if (which === ctrlScroll) View.VISIBLE else View.GONE
        render()
    }

    private fun btn(label: String, onClick: () -> Unit) = Button(this).apply {
        text = label
        isAllCaps = false
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
        setOnClickListener { onClick() }
    }

    private fun row(title: String, vararg views: View): LinearLayout = LinearLayout(this).apply {
        orientation = LinearLayout.HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
        setPadding(0, dp(4), 0, dp(4))
        addView(TextView(this@MainActivity).apply {
            text = title
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
        }, LinearLayout.LayoutParams(dp(170), WRAP_CONTENT))
        views.forEach { addView(it, LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { marginEnd = dp(8) }) }
    }

    private fun buildOverlay(): View {
        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(0xF20B0F14.toInt())
            visibility = View.GONE
            layoutDirection = View.LAYOUT_DIRECTION_LTR
        }
        val head = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(16), dp(10), dp(16), dp(6))
        }
        statusView = TextView(this).apply {
            setTextColor(0xFF4CD964.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
        }
        head.addView(statusView, lp(0, WRAP_CONTENT, 1f))
        head.addView(btn("Controls") { showPanel(ctrlScroll) })
        head.addView(btn("Diagnostics") { showPanel(diagScroll) })
        head.addView(btn("✕ رجوع") { showPanel(null) })
        panel.addView(head, lp(MATCH_PARENT, WRAP_CONTENT))

        val body = FrameLayout(this)
        diagView = TextView(this).apply {
            typeface = Typeface.MONOSPACE
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setTextIsSelectable(true)
            setPadding(dp(12), dp(12), dp(12), dp(12))
        }
        diagScroll = ScrollView(this).apply { visibility = View.GONE; addView(diagView) }
        body.addView(diagScroll, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        ctrlScroll = ScrollView(this).apply { visibility = View.GONE; addView(buildControls()) }
        body.addView(ctrlScroll, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        panel.addView(body, lp(MATCH_PARENT, 0, 1f))
        return panel
    }

    private fun buildControls(): View {
        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(12), dp(16), dp(12))
        }
        enableBtn = btn("🔒 تفعيل التحكم") { repo.writesEnabled = !repo.writesEnabled; render() }
        col.addView(enableBtn)
        fanNowView = TextView(this).apply { setTextColor(0xFFB0BECC.toInt()) }
        tempNowView = TextView(this).apply { setTextColor(0xFFB0BECC.toInt()) }
        col.addView(row("التكييف", btn("تشغيل") { repo.setPower(true) }, btn("إيقاف") { repo.setPower(false) }))
        col.addView(row("الكمبروسر A/C", btn("ON") { repo.setAc(true) }, btn("OFF") { repo.setAc(false) }))
        col.addView(row("المروحة",
            btn("−") { repo.setFan((num("fan")?.toInt() ?: 1) - 1) },
            btn("+") { repo.setFan((num("fan")?.toInt() ?: 0) + 1) },
            fanNowView))
        col.addView(row("الحرارة",
            btn("−") { repo.setTemp((shownC ?: 22f) - 1f) },
            btn("+") { repo.setTemp((shownC ?: 22f) + 1f) },
            btn("22°") { repo.setTemp(22f) },
            tempNowView))
        col.addView(row("تدوير الهوا", btn("ON") { repo.setRecirc(true) }, btn("OFF") { repo.setRecirc(false) }))
        for ((area, name) in listOf(
            CarProps.AREA_WIN_FL to "قدّام شمال", CarProps.AREA_WIN_FR to "قدّام يمين",
            CarProps.AREA_WIN_RL to "ورا شمال", CarProps.AREA_WIN_RR to "ورا يمين",
        )) {
            col.addView(row("إزاز $name", btn("افتح") { repo.setWindow(area, name, 100) }, btn("اقفل") { repo.setWindow(area, name, 0) }))
        }
        col.addView(TextView(this).apply {
            text = "السجل"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            setPadding(0, dp(14), 0, dp(4))
        })
        logView = TextView(this).apply {
            typeface = Typeface.MONOSPACE
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setTextIsSelectable(true)
        }
        col.addView(logView)
        return col
    }
}
