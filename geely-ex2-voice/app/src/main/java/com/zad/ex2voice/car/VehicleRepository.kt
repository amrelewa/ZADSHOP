package com.zad.ex2voice.car

import android.content.Context
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.util.Log
import java.util.Collections
import java.util.concurrent.ConcurrentHashMap

/**
 * Keeps the latest value of every property in [CarProps.READ_SPECS].
 *
 * Updates come from two sources:
 *  - change callbacks registered with the car service (live), and
 *  - a polling pass every [POLL_MS] as a safety net, because vendor properties
 *    don't always fire callbacks.
 *
 * All binder calls run on a background thread; [Listener] is called on the main thread.
 */
class VehicleRepository(private val context: Context) {

    data class Reading(
        val propId: Int,
        val areaId: Int,
        val value: Any?,
        val error: String?,
        val source: String,        // "poll" or "event"
        val timeMs: Long,
    )

    /** Per-property diagnostics: which area worked, the config the car reported, register status. */
    data class Diag(
        val workingAreas: MutableSet<Int> = Collections.newSetFromMap(ConcurrentHashMap()),
        val failedAreas: MutableMap<Int, String> = ConcurrentHashMap(),
        @Volatile var config: CarBridge.PropConfig? = null,
        @Volatile var registerStatus: String = "-",
    )

    fun interface Listener {
        fun onUpdate()
    }

    private val bridge = CarBridge(context.applicationContext)
    private val io = HandlerThread("car-io").apply { start() }
    private val ioHandler = Handler(io.looper)
    private val main = Handler(Looper.getMainLooper())

    /** key -> (areaId -> reading) */
    private val readings = HashMap<String, LinkedHashMap<Int, Reading>>()
    private val diags = HashMap<String, Diag>()
    private val listeners = mutableListOf<Listener>()
    private var configs: Map<Int, CarBridge.PropConfig> = emptyMap()

    @Volatile var status: String = "Connecting…"
        private set
    @Volatile var connected = false
        private set

    /** Status of the steering-wheel voice key registration, and the last press. */
    @Volatile var voiceKeyStatus: String = "-"
        private set
    @Volatile var lastVoiceKey: String = ""
        private set
    /** Called on the main thread when the steering-wheel voice key is pressed. */
    @Volatile var onVoiceKey: ((Boolean) -> Unit)? = null

    fun addListener(l: Listener) { listeners += l }
    fun removeListener(l: Listener) { listeners -= l }

    fun start() {
        bridge.connect { ok, msg ->
            status = msg
            connected = ok
            notifyMain()
            if (ok) ioHandler.post { onConnected() }
        }
    }

    fun stop() {
        keyHandler.removeCallbacksAndMessages(null)
        keyThread.quitSafely()
        ioHandler.removeCallbacksAndMessages(null)
        ioHandler.post { bridge.disconnect() }
        io.quitSafely()
    }

    /** Latest readings for a key, by area. Call from main thread. */
    fun get(key: String): Map<Int, Reading> = synchronized(readings) {
        HashMap(readings[key] ?: emptyMap<Int, Reading>())
    }

    /** First successful value for a key (any area). */
    fun value(key: String): Any? = get(key).values.firstOrNull { it.error == null }?.value

    fun diagnostics(): String {
        val sb = StringBuilder()
        sb.append("status: ").append(status).append('\n')
        sb.append("writes enabled: ").append(writesEnabled).append('\n')
        sb.append(voiceKeyStatus).append("  ").append(lastVoiceKey).append("\n\n")
        for (spec in CarProps.READ_SPECS) {
            val d = synchronized(diags) { diags[spec.key] }
            sb.append(spec.key).append("  ").append(CarProps.hex(spec.id)).append("  ").append(spec.label).append('\n')
            sb.append("   requested areas: ")
                .append(spec.areas?.joinToString(",") { CarProps.hex(it) } ?: "(from config)").append('\n')
            d?.config?.let { c ->
                sb.append("   config areas: ").append(c.areaIds.joinToString(",") { CarProps.hex(it) })
                if (c.min.values.any { it != null }) {
                    sb.append("  min=").append(c.min.values.joinToString("/"))
                        .append(" max=").append(c.max.values.joinToString("/"))
                }
                sb.append('\n')
            } ?: sb.append("   config: (not reported by car)\n")
            for ((area, r) in get(spec.key)) {
                sb.append("   area ").append(CarProps.hex(area)).append(" = ")
                if (r.error == null) sb.append(CarBridge.format(r.value)).append("  [").append(r.source).append(']')
                else sb.append("ERR ").append(r.error.take(110))
                sb.append('\n')
            }
            if (d != null) {
                if (d.workingAreas.isNotEmpty()) sb.append("   working areas: ")
                    .append(d.workingAreas.joinToString(",") { CarProps.hex(it) }).append('\n')
                sb.append("   listener: ").append(d.registerStatus).append('\n')
            }
            sb.append('\n')
        }
        return sb.toString()
    }

    // ------------------------------------------------------------ writes (phase 2)

    /** Off on every start; the user turns it on in the Controls panel. */
    @Volatile var writesEnabled = false

    private val log = java.util.ArrayDeque<String>()

    fun writeLog(): String = synchronized(log) { log.joinToString("\n") }

    private fun logLine(s: String) {
        val ts = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.US).format(java.util.Date())
        synchronized(log) {
            log.addFirst("$ts  $s")
            while (log.size > 60) log.removeLast()
        }
        Log.i(CarBridge.TAG, "WRITE $s")
        notifyMain()
    }

    class Attempt(
        val desc: String, val propId: Int, val area: Int, val value: Any,
        val extraAreas: IntArray = IntArray(0),
    )

    /** Called on the main thread after each command: (label, success). */
    @Volatile var onCommandResult: ((String, Boolean) -> Unit)? = null

    private fun report(label: String, ok: Boolean) {
        main.post { onCommandResult?.invoke(label, ok) }
    }

    // Writes go out immediately on their own thread (never queued behind polling);
    // checking that the car applied them happens in the background.
    private val writer = java.util.concurrent.Executors.newSingleThreadExecutor()
    private val verifier = java.util.concurrent.Executors.newCachedThreadPool()
    /** Remembers which method worked per command, so next time it is sent first. */
    private val cmdPrefs = context.applicationContext.getSharedPreferences("ex2cmd2", Context.MODE_PRIVATE)  // v2: earlier memory had a wrong entry

    /** Optimistic values shown right away; polls can't overwrite them for a short hold. */
    private val holds = java.util.concurrent.ConcurrentHashMap<String, Pair<Any, Long>>()

    private fun optimistic(propId: Int, area: Int, value: Any) {
        val spec = CarProps.READ_SPECS.firstOrNull { it.id == propId } ?: return
        holds["${spec.key}/$area"] = value to (now() + 3500)
        synchronized(readings) {
            readings.getOrPut(spec.key) { LinkedHashMap() }[area] = Reading(propId, area, value, null, "poll", now())
        }
        notifyMain()
    }

    private fun command(
        key: String, label: String, attempts: List<Attempt>, verifyId: Int, verifyArea: Int,
        timeoutMs: Long = 2500, expect: Any? = null, ok: ((Any?) -> Boolean)?,
    ) {
        if (!writesEnabled) { logLine("✋ $label: التحكم مش مفعّل"); report(label, false); return }
        if (expect != null) optimistic(verifyId, verifyArea, expect)
        val remembered = cmdPrefs.getString(key, null)
        val ordered = attempts.sortedBy { if (it.desc == remembered) 0 else 1 }
        writer.execute { logLine("→ $label"); tryAttempt(key, label, ordered, 0, verifyId, verifyArea, timeoutMs, ok) }
    }

    private fun tryAttempt(
        key: String, label: String, attempts: List<Attempt>, i: Int, verifyId: Int, verifyArea: Int,
        timeoutMs: Long, ok: ((Any?) -> Boolean)?,
    ) {
        if (i >= attempts.size) {
            logLine("   ✗ $label: ولا طريقة نفعت")
            report(label, false)
            ioHandler.post { pollAll() }
            return
        }
        val a = attempts[i]
        val r = try { bridge.set(a.propId, a.area, a.value) } catch (t: Throwable) { CarBridge.ReadResult(null, CarBridge.describe(t)) }
        if (!r.ok) {
            logLine("   ✗ ${a.desc}: ${r.error?.take(100)}")
            tryAttempt(key, label, attempts, i + 1, verifyId, verifyArea, timeoutMs, ok)
            return
        }
        for (extra in a.extraAreas) {
            val r2 = try { bridge.set(a.propId, extra, a.value) } catch (t: Throwable) { CarBridge.ReadResult(null, CarBridge.describe(t)) }
            if (!r2.ok) logLine("   ✗ ${a.desc} area ${CarProps.hex(extra)}: ${r2.error?.take(80)}")
        }
        if (ok == null) {
            logLine("   ✓ ${a.desc}  (اتبعت — مفيش قراية للتأكيد)")
            cmdPrefs.edit().putString(key, a.desc).apply()
            report(label, true)
            return
        }
        verifier.execute {
            val deadline = now() + timeoutMs
            var last: Any? = null
            var success = false
            while (now() < deadline) {
                try { Thread.sleep(250) } catch (_: InterruptedException) { break }
                val g = safeGet(verifyId, verifyArea)
                if (g.ok) { last = g.value; if (ok(g.value)) { success = true; break } }
            }
            if (success) {
                logLine("   ✓ ${a.desc}  (= ${CarBridge.format(last)})")
                cmdPrefs.edit().putString(key, a.desc).apply()
                report(label, true)
                ioHandler.post { pollAll() }
            } else {
                logLine("   … ${a.desc}: اتبعت والقيمة ما اتغيّرتش (${CarBridge.format(last)})")
                writer.execute { tryAttempt(key, label, attempts, i + 1, verifyId, verifyArea, timeoutMs, ok) }
            }
        }
    }

    private fun isOn(v: Any?) = v == true || (v as? Number)?.toInt() == 1

    fun setAc(on: Boolean) = command(
        "ac", if (on) "تشغيل الكمبروسر A/C" else "إيقاف الكمبروسر A/C",
        listOf(
            Attempt("HVAC_AC_ON bool", CarProps.HVAC_AC_ON, CarProps.AREA_HVAC_ALL, on),
            Attempt("HVAC_AC_ON int", CarProps.HVAC_AC_ON, CarProps.AREA_HVAC_ALL, if (on) 1 else 0),
        ),
        CarProps.HVAC_AC_ON, CarProps.AREA_HVAC_ALL, expect = on,
    ) { isOn(it) == on }

    fun setRecirc(on: Boolean) = command(
        "recirc", if (on) "تشغيل تدوير الهوا" else "إيقاف تدوير الهوا",
        listOf(
            Attempt("HVAC_RECIRC_ON bool", CarProps.HVAC_RECIRC_ON, CarProps.AREA_HVAC_ALL, on),
            Attempt("HVAC_RECIRC_ON int", CarProps.HVAC_RECIRC_ON, CarProps.AREA_HVAC_ALL, if (on) 1 else 0),
        ),
        CarProps.HVAC_RECIRC_ON, CarProps.AREA_HVAC_ALL, expect = on,
    ) { isOn(it) == on }

    private var lastFanOn = 2

    /** Verified via fan speed (HVAC_POWER_ON never changes when read). Falls back to TBOX request, then fan speed. */
    fun setPower(on: Boolean) {
        val f = (value("fan") as? Number)?.toInt() ?: 0
        if (f > 0) lastFanOn = f
        if (on == (f > 0)) { logLine("• التكييف ${if (on) "شغّال" else "مقفول"} بالفعل"); return }
        // The fan is what the car actually responds to (HVAC_POWER_ON never changes), so try it first.
        // Descriptions must stay constant: they are the key for "remember what worked".
        command(
            if (on) "power_on" else "power_off", if (on) "تشغيل التكييف" else "إيقاف التكييف",
            listOf(
                Attempt("FAN", CarProps.ZONED_FAN_SPEED_SETPOINT, CarProps.AREA_HVAC_ALL, if (on) lastFanOn else 0),
                Attempt("HVAC_POWER_ON int", CarProps.HVAC_POWER_ON, CarProps.AREA_HVAC_ALL, if (on) 1 else 0),
                Attempt("TBOX_AC_POWER_REQ", CarProps.TBOX_AC_POWER_REQ, CarProps.AREA_GLOBAL, if (on) 1 else 0),
                Attempt("HVAC_POWER_ON bool", CarProps.HVAC_POWER_ON, CarProps.AREA_HVAC_ALL, on),
            ),
            CarProps.ZONED_FAN_SPEED_SETPOINT, CarProps.AREA_HVAC_ALL, 1500,
            expect = if (on) lastFanOn else 0,
        ) { val v = (it as? Number)?.toInt() ?: 0; if (on) v > 0 else v == 0 }
    }

    fun setFan(n: Int) {
        val v = n.coerceIn(CarProps.FAN_MIN, CarProps.FAN_MAX)
        command(
            "fan", "المروحة → $v",
            listOf(Attempt("FAN int", CarProps.ZONED_FAN_SPEED_SETPOINT, CarProps.AREA_HVAC_ALL, v)),
            CarProps.ZONED_FAN_SPEED_SETPOINT, CarProps.AREA_HVAC_ALL, expect = v,
        ) { (it as? Number)?.toInt() == v }
    }

    /** Car stores a step index (°C = 17 + raw/2). Tries °C first, then the raw index; area 0x1 then 0x31. */
    fun setTemp(c: Float) {
        val t = (Math.round(c * 2f) / 2f).coerceIn(CarProps.TEMP_C_MIN, CarProps.TEMP_C_MAX)
        val raw = CarProps.tempCToRaw(t)
        val id = CarProps.ZONED_TEMP_SETPOINT
        command(
            "temp", "الحرارة → $t°",
            listOf(
                Attempt("TEMP °C @0x1", id, CarProps.AREA_SEAT_ROW1_LEFT, t),
                Attempt("TEMP °C @0x31", id, CarProps.AREA_TEMP_LEFT, t),
                Attempt("TEMP raw @0x1", id, CarProps.AREA_SEAT_ROW1_LEFT, raw),
                Attempt("TEMP raw @0x31", id, CarProps.AREA_TEMP_LEFT, raw),
            ),
            id, CarProps.AREA_SEAT_ROW1_LEFT, 3000, expect = raw,
        ) { v -> (v as? Number)?.toFloat()?.let { kotlin.math.abs(it - raw) < 0.01f } == true }
    }

    /** Current set temp in °C from the polled step index, or null. */
    fun currentTempC(): Float? {
        val r = get("tempSet")[CarProps.AREA_SEAT_ROW1_LEFT]?.takeIf { it.error == null && it.source == "poll" }
        val raw = (r?.value as? Number)?.toFloat() ?: return null
        return if (raw in 0f..30f) CarProps.tempRawToC(raw) else null
    }

    /** Parked = gear P (4, verified) AND speed ~0. Gate for doors / trunk. */
    fun isParked(): Boolean {
        val gear = (value("gear") as? Number)?.toInt()
        val speed = (value("speed") as? Number)?.toFloat()
        // With the car not "Ready" the speed may not be reported: gear P alone is enough then.
        if (speed != null && kotlin.math.abs(speed) >= 0.3f) return false
        return gear == CarProps.GEAR_PARK
    }

    private val doorAreas = intArrayOf(0x1, 0x4, 0x10, 0x40)

    /** Lock / unlock all doors — parked only. Verified read: per door 1 = locked. */
    fun setDoorsLocked(lock: Boolean): Boolean {
        val label = if (lock) "قفل العربية" else "فتح العربية"
        if (!isParked()) { logLine("✋ $label: العربية مش راكنة (P والسرعة 0)"); report(label, false); return false }
        command(
            if (lock) "lock" else "unlock", label,
            listOf(
                Attempt("DOOR_LOCK int", CarProps.DOOR_LOCK, doorAreas[0], if (lock) 1 else 0, doorAreas.copyOfRange(1, 4)),
                Attempt("DOOR_LOCK bool", CarProps.DOOR_LOCK, doorAreas[0], lock, doorAreas.copyOfRange(1, 4)),
                Attempt("TBOX_ALL_DOOR_LOCK", CarProps.TBOX_ALL_DOOR_LOCK, CarProps.AREA_GLOBAL, if (lock) 1 else 0),
            ),
            CarProps.DOOR_LOCK, doorAreas[0], 4000,
        ) { v -> ((v as? Number)?.toInt() == 1 || v == true) == lock }
        return true
    }

    /** Open the trunk — parked only. No readable trunk state yet, so it is reported as "sent". */
    fun openTrunk(): Boolean {
        val label = "فتح الشنطة"
        if (!isParked()) { logLine("✋ $label: العربية مش راكنة (P والسرعة 0)"); report(label, false); return false }
        command("trunk", label, listOf(Attempt("LOCK_TRUNK", CarProps.LOCK_TRUNK, CarProps.AREA_GLOBAL, 1)),
            CarProps.LOCK_TRUNK, CarProps.AREA_GLOBAL, 0, null, null)
        return true
    }

    /** 0 = closed, 100 = fully open (verified for WINDOW_POS). */
    fun setWindow(area: Int, name: String, pos: Int) {
        val start = (get("windowPos")[area]?.value as? Number)?.toInt()
        // Success as soon as the window is seen moving toward the target (or is already there),
        // so a wrong method is abandoned within ~1.5 s instead of waiting for full travel.
        command(
            "window", "إزاز $name → $pos٪",
            listOf(
                Attempt("WINDOW_POS", CarProps.WINDOW_POS, area, pos),
                Attempt("WINDOW_MOVE", CarProps.WINDOW_MOVE, area, pos),
            ),
            CarProps.WINDOW_POS, area, 1500,
        ) { v ->
            val now = (v as? Number)?.toInt() ?: return@command false
            kotlin.math.abs(now - pos) <= 3 ||
                (start != null && kotlin.math.abs(pos - now) + 2 <= kotlin.math.abs(pos - start))
        }
    }

    private var lastVoiceCtrl: Int? = null
    private var lastVoiceTrigger = 0L

    /** MCU_KEY_CODE_VOICE_CTRL: start listening when it changes to a non-zero value (debounced). */
    private fun handleVoiceCtrl(value: Any?, source: String) {
        val v = when (value) {
            is Number -> value.toInt()
            is Boolean -> if (value) 1 else 0
            else -> return
        }
        val prev = lastVoiceCtrl
        lastVoiceCtrl = v
        val ts = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.US).format(java.util.Date())
        lastVoiceKey = "VOICE_CTRL ${prev ?: "-"}→$v ($source) @ $ts"
        // Verified from logcat: press = 1, release = 3 (idle reads 2). Change events don't reach us
        // reliably, so a fast poller ("fast", 25×/s) also feeds this. Trigger on any 1 that isn't a
        // repeat of the same press; the slow 3-second poll is ignored.
        if (source == "poll" || v != 1) return
        if (source == "fast" && prev == 1) return
        triggerVoice("VOICE_CTRL")
    }

    /** Start listening (debounced: the key property and Flyme's broadcast both arrive per press). */
    fun triggerVoice(source: String) {
        if (now() - lastVoiceTrigger < 900) return
        lastVoiceTrigger = now()
        val ts = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.US).format(java.util.Date())
        lastVoiceKey = "voice key via $source @ $ts"
        main.post { onVoiceKey?.invoke(false) }
        notifyMain()
    }

    /** HW_KEY_INPUT (if the car exposes it): [action, keycode, display]. Voice / search / assist keys start listening. */
    private fun handleHwKey(value: Any?) {
        val arr: List<Int> = when (value) {
            is IntArray -> value.toList()
            is Array<*> -> value.mapNotNull { (it as? Number)?.toInt() }
            else -> emptyList()
        }
        if (arr.size < 2) return
        val ts = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.US).format(java.util.Date())
        lastVoiceKey = "HW_KEY action=${arr[0]} code=${arr[1]} @ $ts"
        if (arr[0] == 0 && arr[1] in setOf(231, 84, 219)) main.post { onVoiceKey?.invoke(false) }
        notifyMain()
    }

    // ----------------------------------------------------------------- io thread

    private val mediaKeys = listOf(
        CarProps.MCU_KEY_CODE_PLAY_NEXT to "next",
        CarProps.MCU_KEY_CODE_PLAY_PREVIOUS to "prev",
        CarProps.MCU_KEY_CODE_PLAY_PAUSE to "playpause",
    )
    private val lastMediaVal = HashMap<Int, Int>()
    private val lastMediaTrigger = HashMap<Int, Long>()

    /** Called on the main thread with "next" / "prev" / "playpause" when a wheel media key is pressed. */
    @Volatile var onMediaKey: ((String) -> Unit)? = null

    /** Same encoding as the voice key (press = 1): trigger on a new press, debounced. */
    private fun handleMediaKey(id: Int, action: String, value: Any?) {
        val v = (value as? Number)?.toInt() ?: return
        val prev = lastMediaVal.put(id, v)
        if (v != 1 || prev == 1) return
        val t = now()
        if (t - (lastMediaTrigger[id] ?: 0L) < 400) return
        lastMediaTrigger[id] = t
        main.post { onMediaKey?.invoke(action) }
    }

    /** Reads the steering-wheel voice button 25×/s — a press lasts only ~70 ms. */
    private val keyThread = HandlerThread("voice-key").apply { start() }
    private val keyHandler = Handler(keyThread.looper)
    private val keyPoll = object : Runnable {
        override fun run() {
            if (connected) {
                val r = safeGet(CarProps.MCU_KEY_CODE_VOICE_CTRL, CarProps.AREA_GLOBAL)
                if (r.ok) handleVoiceCtrl(r.value, "fast")
                for ((id, action) in mediaKeys) {
                    val m = safeGet(id, CarProps.AREA_GLOBAL)
                    if (m.ok) handleMediaKey(id, action, m.value)
                }
            }
            keyHandler.postDelayed(this, 40)
        }
    }

    private fun onConnected() {
        keyHandler.post(keyPoll)
        voiceKeyStatus = try {
            bridge.registerVoiceKey { long ->
                val ts = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.US).format(java.util.Date())
                lastVoiceKey = "VOICE KEY ${if (long) "long" else "short"} @ $ts"
                main.post { onVoiceKey?.invoke(long) }
                notifyMain()
            }
        } catch (t: Throwable) { "voice key: ${CarBridge.describe(t)}" }
        configs = bridge.configs()
        for (spec in CarProps.READ_SPECS) {
            diag(spec.key).config = configs[spec.id]
        }
        pollAll()
        for (spec in CarProps.READ_SPECS) {
            val st = try {
                bridge.register(spec.id, 1f) { id, area, value -> onEvent(id, area, value) }
            } catch (t: Throwable) {
                CarBridge.describe(t)
            }
            diag(spec.key).registerStatus = st
        }
        notifyMain()
        ioHandler.postDelayed(pollTask, POLL_MS)
    }

    private val pollTask = object : Runnable {
        override fun run() {
            if (connected) pollAll()
            ioHandler.postDelayed(this, POLL_MS)
        }
    }

    private fun pollAll() {
        for (spec in CarProps.READ_SPECS) readSpec(spec)
        // Polling also catches a voice-button press if no change event arrives.
        get("voiceKey")[CarProps.AREA_GLOBAL]?.takeIf { it.error == null }?.let { handleVoiceCtrl(it.value, "poll") }
        notifyMain()
    }

    private fun readSpec(spec: PropSpec) {
        val d = diag(spec.key)
        val cfgAreas = configs[spec.id]?.areaIds?.toList() ?: emptyList()
        val requested = spec.areas?.toList() ?: cfgAreas.ifEmpty { listOf(CarProps.AREA_GLOBAL) }

        for (area in requested) {
            val r = safeGet(spec.id, area)
            if (r.ok) {
                d.workingAreas += area
                d.failedAreas.remove(area)
                put(spec.key, Reading(spec.id, area, r.value, null, "poll", now()))
                continue
            }
            d.failedAreas[area] = r.error ?: "?"
            // Requested area failed: try the areas the car itself reports, then global.
            val alternatives = (cfgAreas + CarProps.AREA_GLOBAL).distinct().filter { it !in requested }
            var recovered = false
            for (alt in alternatives) {
                val r2 = safeGet(spec.id, alt)
                if (!r2.ok) d.failedAreas[alt] = r2.error ?: "?"
                if (r2.ok) {
                    d.workingAreas += alt
                    put(spec.key, Reading(spec.id, alt, r2.value, null, "poll", now()))
                    recovered = true
                    break
                }
            }
            if (!recovered) {
                val prev = synchronized(readings) { readings[spec.key]?.get(area) }
                if (prev == null || prev.error != null) put(spec.key, Reading(spec.id, area, null, r.error, "poll", now()))
            }
        }
    }

    private fun safeGet(id: Int, area: Int): CarBridge.ReadResult = try {
        bridge.get(id, area)
    } catch (t: Throwable) {
        CarBridge.ReadResult(null, CarBridge.describe(t))
    }

    private fun onEvent(id: Int, area: Int, value: Any?) {
        val spec = CarProps.READ_SPECS.firstOrNull { it.id == id } ?: return
        if (spec.key == "hwKey") { handleHwKey(value); return }
        if (spec.key == "voiceKey") handleVoiceCtrl(value, "event")
        put(spec.key, Reading(id, area, value, null, "event", now()))
        notifyMain()
    }

    private fun put(key: String, r: Reading) {
        val hold = holds["$key/${r.areaId}"]
        if (hold != null) {
            if (now() > hold.second) holds.remove("$key/${r.areaId}")
            else if (r.source == "poll" && r.value != hold.first) return
        }
        synchronized(readings) {
            readings.getOrPut(key) { LinkedHashMap() }[r.areaId] = r
        }
    }

    private fun diag(key: String): Diag = synchronized(diags) { diags.getOrPut(key) { Diag() } }

    private fun notifyMain() {
        main.post {
            for (l in listeners.toList()) {
                try { l.onUpdate() } catch (t: Throwable) { Log.w(CarBridge.TAG, "listener: $t") }
            }
        }
    }

    private fun now() = System.currentTimeMillis()

    companion object {
        const val POLL_MS = 3000L
    }
}
